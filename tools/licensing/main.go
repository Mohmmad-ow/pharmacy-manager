// Command license issues activation codes, signs library files and opens the
// master key slot for recovery. See docs/security/licensing.md.
package main

import (
	"bytes"
	"crypto/ed25519"
	"crypto/sha256"
	"encoding/hex"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
	"text/tabwriter"
	"time"

	"github.com/oklog/ulid/v2"
	qrcode "github.com/skip2/go-qrcode"

	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/activation"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/crockford"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/keys"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/keyslot"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/phbk"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/records"
)

const usage = `license: activation codes, library signing and data recovery

Commands:
  keygen        create the signing and master keys (once)
  issue         sign an activation code for one device
  list          show issued codes
  sign-library  sign a medicine library file
  recover       open the master key slot and print a recovery key

Run "license <command> -h" for the options of a command.
Keys default to %s.
`

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintf(os.Stderr, usage, keys.DefaultDir())
		os.Exit(2)
	}
	var err error
	args := os.Args[2:]
	switch os.Args[1] {
	case "keygen":
		err = runKeygen(args, os.Stdout)
	case "issue":
		err = runIssue(args, os.Stdout)
	case "list":
		err = runList(args, os.Stdout)
	case "sign-library":
		err = runSignLibrary(args, os.Stdout)
	case "recover":
		err = runRecover(args, os.Stdout)
	case "-h", "--help", "help":
		fmt.Printf(usage, keys.DefaultDir())
		return
	default:
		err = fmt.Errorf("unknown command %q", os.Args[1])
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, "error:", err)
		os.Exit(1)
	}
}

func runKeygen(args []string, out io.Writer) error {
	fs := flag.NewFlagSet("keygen", flag.ContinueOnError)
	dir := fs.String("keys", keys.DefaultDir(), "folder for the new keys (never inside the repository)")
	if err := fs.Parse(args); err != nil {
		return err
	}
	s, err := keys.Generate(*dir)
	if err != nil {
		return err
	}
	fmt.Fprintf(out, "Keys written to %s\n\n", *dir)
	fmt.Fprintf(out, "Public keys for app/lib/security/public_keys.dart:\n")
	fmt.Fprintf(out, "  signing: %s\n", hex.EncodeToString(s.SigningPublic()))
	fmt.Fprintf(out, "  master:  %s\n\n", hex.EncodeToString(s.MasterPublic()))
	fmt.Fprintln(out, "Keep an offline copy of signing.key and master.key. Never commit them.")
	return nil
}

func runIssue(args []string, out io.Writer) error {
	fs := flag.NewFlagSet("issue", flag.ContinueOnError)
	dir := fs.String("keys", keys.DefaultDir(), "key folder")
	recPath := fs.String("records", records.DefaultPath(), "records file")
	device := fs.String("device", "", "device code shown by the app (required)")
	name := fs.String("pharmacy", "", "pharmacy name (required)")
	pid := fs.String("pharmacy-id", "", "pharmacy ID; default: the earlier ID for this name, or a new one")
	edition := fs.String("edition", "offline", "offline, multi or cloud")
	maxDev := fs.Int("max-devices", 1, "devices allowed for this pharmacy")
	support := fs.String("support-until", "", "support end date YYYY-MM-DD (default: one year from today)")
	note := fs.String("note", "", "note kept in the records")
	qr := fs.String("qr", "", "also write the code as a QR image to this PNG file")
	if err := fs.Parse(args); err != nil {
		return err
	}
	if *device == "" || strings.TrimSpace(*name) == "" {
		return fmt.Errorf("--device and --pharmacy are required")
	}
	today := time.Now().UTC()
	if *support == "" {
		*support = today.AddDate(1, 0, 0).Format("2006-01-02")
	}
	if _, err := time.Parse("2006-01-02", *support); err != nil {
		return fmt.Errorf("--support-until must be YYYY-MM-DD")
	}
	s, err := keys.Load(*dir)
	if err != nil {
		return err
	}
	if *pid == "" {
		*pid = records.FindPharmacy(*recPath, strings.TrimSpace(*name))
	}
	if *pid == "" {
		*pid = ulid.Make().String()
	}
	p := activation.Payload{
		V: 1, Device: *device, PharmacyID: *pid, PharmacyName: strings.TrimSpace(*name),
		Edition: *edition, MaxDevices: *maxDev, SupportUntil: *support,
		IssuedAt: today.Format("2006-01-02"),
	}
	code, err := activation.Issue(p, s.Signing)
	if err != nil {
		return err
	}
	text := activation.Text(code)
	dev, _ := activation.NormalizeDevice(*device)
	if err := records.Append(*recPath, records.Record{
		IssuedAt: p.IssuedAt, PharmacyID: p.PharmacyID, PharmacyName: p.PharmacyName,
		Device: dev, Edition: p.Edition, MaxDevices: p.MaxDevices,
		SupportUntil: p.SupportUntil, Note: *note, Code: text,
	}); err != nil {
		return fmt.Errorf("code made but not recorded: %w", err)
	}
	if *qr != "" {
		if err := qrcode.WriteFile(text, qrcode.Medium, 512, *qr); err != nil {
			return err
		}
	}
	fmt.Fprintf(out, "Pharmacy:  %s (%s)\nDevice:    %s\nEdition:   %s, %d device(s), support until %s\n\n%s\n",
		p.PharmacyName, p.PharmacyID, crockford.Group(dev, 4), p.Edition, p.MaxDevices, p.SupportUntil, text)
	if *qr != "" {
		fmt.Fprintf(out, "\nQR code: %s\n", *qr)
	}
	return nil
}

func runList(args []string, out io.Writer) error {
	fs := flag.NewFlagSet("list", flag.ContinueOnError)
	recPath := fs.String("records", records.DefaultPath(), "records file")
	filter := fs.String("pharmacy", "", "pharmacy ID, or part of its name")
	full := fs.Bool("codes", false, "also print each code")
	if err := fs.Parse(args); err != nil {
		return err
	}
	all, err := records.List(*recPath, *filter)
	if err != nil {
		return err
	}
	if len(all) == 0 {
		fmt.Fprintln(out, "No codes issued yet.")
		return nil
	}
	tw := tabwriter.NewWriter(out, 0, 2, 2, ' ', 0)
	fmt.Fprintln(tw, "ISSUED\tPHARMACY\tID\tDEVICE\tEDITION\tSUPPORT UNTIL\tNOTE")
	for _, r := range all {
		fmt.Fprintf(tw, "%s\t%s\t%s\t%s\t%s\t%s\t%s\n", r.IssuedAt, r.PharmacyName, r.PharmacyID,
			crockford.Group(r.Device, 4), r.Edition, r.SupportUntil, r.Note)
		if *full {
			fmt.Fprintf(tw, "\t%s\n", r.Code)
		}
	}
	return tw.Flush()
}

// LibraryMessage is what sign-library signs: a fixed prefix and the file's
// SHA-256.
func LibraryMessage(digest []byte) []byte {
	return append([]byte("pharmacy-manager/library/v1\n"), digest...)
}

// SignLibrary returns the signed library file: "PHLB", the 64-byte
// signature, then the SQLite file. One file, because Android's file picker
// hands the app a single copied file.
func SignLibrary(key ed25519.PrivateKey, db []byte) []byte {
	digest := sha256.Sum256(db)
	out := append([]byte("PHLB"), ed25519.Sign(key, LibraryMessage(digest[:]))...)
	return append(out, db...)
}

func runSignLibrary(args []string, out io.Writer) error {
	fs := flag.NewFlagSet("sign-library", flag.ContinueOnError)
	dir := fs.String("keys", keys.DefaultDir(), "key folder")
	if err := fs.Parse(args); err != nil {
		return err
	}
	if fs.NArg() != 1 {
		return fmt.Errorf("usage: license sign-library <file>")
	}
	s, err := keys.Load(*dir)
	if err != nil {
		return err
	}
	path := fs.Arg(0)
	db, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	if !bytes.HasPrefix(db, []byte("SQLite format 3\x00")) {
		return fmt.Errorf("%s is not a library database (build it with library/build.py)", path)
	}
	signed := strings.TrimSuffix(path, filepath.Ext(path)) + ".phlib"
	if err := os.WriteFile(signed, SignLibrary(s.Signing, db), 0o644); err != nil {
		return err
	}
	fmt.Fprintf(out, "Signed library: %s\n", signed)
	return nil
}

func runRecover(args []string, out io.Writer) error {
	fs := flag.NewFlagSet("recover", flag.ContinueOnError)
	dir := fs.String("keys", keys.DefaultDir(), "key folder")
	backup := fs.String("backup", "", "a .phbk backup file")
	slotText := fs.String("slot", "", "the recovery request code shown by the app")
	if err := fs.Parse(args); err != nil {
		return err
	}
	var slot []byte
	var err error
	switch {
	case *backup != "" && *slotText != "":
		return fmt.Errorf("give --backup or --slot, not both")
	case *backup != "":
		h, err := phbk.ReadHeader(*backup)
		if err != nil {
			return err
		}
		if slot, err = h.MasterSlot(); err != nil {
			return err
		}
		fmt.Fprintf(out, "Backup of pharmacy %s, made %s\n", h.PharmacyID,
			time.UnixMilli(h.CreatedAt).Format("2006-01-02 15:04"))
	case *slotText != "":
		if slot, err = crockford.Decode(*slotText); err != nil {
			return err
		}
	default:
		return fmt.Errorf("give --backup <file> or --slot <code>")
	}
	s, err := keys.Load(*dir)
	if err != nil {
		return err
	}
	key, err := keyslot.OpenMaster(s.Master, slot)
	if err != nil {
		return err
	}
	fmt.Fprintf(out, "\nRecovery key (enter it in the app, then set a new PIN):\n\n%s\n\n", RecoveryText(key))
	fmt.Fprintln(out, "This key opens the pharmacy's data. Send it only to the owner. The app replaces it after use.")
	return nil
}

// RecoveryText writes a data key as groups of four.
func RecoveryText(key []byte) string { return crockford.Group(crockford.Encode(key), 4) }
