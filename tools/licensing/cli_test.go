package main

import (
	"bytes"
	"crypto/ed25519"
	"encoding/base64"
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
	os.WriteFile(lib, []byte("library contents"), 0o644)
	if err := runSignLibrary([]string{"-keys", kd, lib}, &out); err != nil {
		t.Fatal(err)
	}
	sigText, _ := os.ReadFile(lib + ".sig")
	sig, _ := base64.StdEncoding.DecodeString(strings.TrimSpace(string(sigText)))
	digest := sha256Sum([]byte("library contents"))
	if !ed25519.Verify(s.SigningPublic(), LibraryMessage(digest), sig) {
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
