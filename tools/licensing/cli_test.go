package main

import (
	"bytes"
	"crypto/ed25519"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/activation"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/crockford"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/keys"
	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/keyslot"
)

func TestCommands(t *testing.T) {
	dir := t.TempDir()
	kd := filepath.Join(dir, "keys")
	rec := filepath.Join(dir, "licenses.jsonl")
	var out bytes.Buffer
	if err := runKeygen([]string{"-keys", kd}, &out); err != nil {
		t.Fatal(err)
	}
	if err := runKeygen([]string{"-keys", kd}, &out); err == nil {
		t.Fatal("keygen overwrote keys")
	}
	s, err := keys.Load(kd)
	if err != nil {
		t.Fatal(err)
	}

	issue := func(device string) string {
		out.Reset()
		qr := filepath.Join(dir, "code.png")
		err := runIssue([]string{"-keys", kd, "-records", rec, "-device", device,
			"-pharmacy", "صيدلية النور", "-support-until", "2027-12-31", "-qr", qr}, &out)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := os.Stat(qr); err != nil {
			t.Fatal("no QR image")
		}
		lines := strings.Split(strings.TrimSpace(out.String()), "\n")
		return lines[4]
	}
	a := issue("7KQ2-M9XA-4TPC-HW3D")
	b := issue("ABCD-EFGH-JKMN-PQRS")
	pa, err := activation.Verify(a, s.SigningPublic())
	if err != nil {
		t.Fatal(err)
	}
	pb, _ := activation.Verify(b, s.SigningPublic())
	// The second device of the same pharmacy keeps its ID.
	if pa.PharmacyID == "" || pa.PharmacyID != pb.PharmacyID {
		t.Fatalf("pharmacy IDs %q and %q", pa.PharmacyID, pb.PharmacyID)
	}

	out.Reset()
	if err := runList([]string{"-records", rec, "-pharmacy", "النور"}, &out); err != nil {
		t.Fatal(err)
	}
	if strings.Count(out.String(), "صيدلية النور") != 2 || !strings.Contains(out.String(), "7KQ2-M9XA-4TPC-HW3D") {
		t.Fatalf("list:\n%s", out.String())
	}

	lib := filepath.Join(dir, "library.db")
	if err := os.WriteFile(lib, []byte("not a database"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := runSignLibrary([]string{"-keys", kd, lib}, &out); err == nil {
		t.Fatal("signed a file that is not a database")
	}
	content := []byte("SQLite format 3\x00 and the rest")
	if err := os.WriteFile(lib, content, 0o644); err != nil {
		t.Fatal(err)
	}
	if err := runSignLibrary([]string{"-keys", kd, lib}, &out); err != nil {
		t.Fatal(err)
	}
	signed, _ := os.ReadFile(filepath.Join(dir, "library.phlib"))
	if string(signed[:4]) != "PHLB" || !bytes.Equal(signed[68:], content) {
		t.Fatal("signed library layout is wrong")
	}
	if !ed25519.Verify(s.SigningPublic(), LibraryMessage(sha256Sum(content)), signed[4:68]) {
		t.Fatal("library signature does not verify")
	}

	// Recovery from a slot code the app shows.
	key := bytes.Repeat([]byte{7}, 32)
	slot, _ := keyslot.SealMaster(s.Master.PublicKey(), key, randReader{})
	out.Reset()
	if err := runRecover([]string{"-keys", kd, "-slot", crockford.Group(crockford.Encode(slot), 4)}, &out); err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(out.String(), RecoveryText(key)) {
		t.Fatalf("recover:\n%s", out.String())
	}
}
