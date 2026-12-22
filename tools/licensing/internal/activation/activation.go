// Package activation issues and checks activation codes
// (docs/security/licensing.md): a CBOR payload followed by its 64-byte
// Ed25519 signature, written as grouped Crockford Base32.
package activation

import (
	"crypto/ed25519"
	"errors"
	"fmt"
	"time"

	"github.com/oklog/ulid/v2"

	"github.com/Mohmmad-ow/pharmacy-manager/tools/licensing/internal/crockford"
	"github.com/fxamacker/cbor/v2"
)

// Payload is what the code says.
type Payload struct {
	V            int    `json:"v"`
	Device       string `json:"device"`
	PharmacyID   string `json:"pharmacy_id"`
	PharmacyName string `json:"pharmacy_name"`
	Edition      string `json:"edition"`
	MaxDevices   int    `json:"max_devices"`
	SupportUntil string `json:"support_until"`
	IssuedAt     string `json:"issued_at"`
}

// wire is the signed CBOR form, kept short so codes stay short: one-letter
// keys, the device code and pharmacy ULID as bytes, dates as YYYYMMDD.
type wire struct {
	V            int    `cbor:"v"`
	Device       []byte `cbor:"d"`
	PharmacyID   []byte `cbor:"p"`
	PharmacyName string `cbor:"n"`
	Edition      string `cbor:"e"`
	MaxDevices   int    `cbor:"m"`
	SupportUntil int    `cbor:"s"`
	IssuedAt     int    `cbor:"i"`
}

// Editions the app knows.
var Editions = map[string]bool{"offline": true, "multi": true, "cloud": true}

var encMode = func() cbor.EncMode {
	m, err := cbor.CoreDetEncOptions().EncMode()
	if err != nil {
		panic(err)
	}
	return m
}()

// Issue signs p and returns the raw code bytes.
func Issue(p Payload, key ed25519.PrivateKey) ([]byte, error) {
	if p.V == 0 {
		p.V = 1
	}
	dev, err := NormalizeDevice(p.Device)
	if err != nil {
		return nil, err
	}
	p.Device = dev
	if !Editions[p.Edition] {
		return nil, fmt.Errorf("unknown edition %q", p.Edition)
	}
	if p.MaxDevices < 1 {
		return nil, errors.New("max devices must be at least 1")
	}
	w, err := toWire(p)
	if err != nil {
		return nil, err
	}
	body, err := encMode.Marshal(w)
	if err != nil {
		return nil, err
	}
	return append(body, ed25519.Sign(key, body)...), nil
}

// Text writes code bytes as groups of five, for reading or sending.
func Text(code []byte) string {
	return crockford.Group(crockford.Encode(code), 5)
}

// Verify checks a code against the public key and returns its payload.
func Verify(text string, pub ed25519.PublicKey) (Payload, error) {
	var p Payload
	raw, err := crockford.Decode(text)
	if err != nil {
		return p, err
	}
	if len(raw) <= ed25519.SignatureSize {
		return p, errors.New("code is too short")
	}
	body, sig := raw[:len(raw)-ed25519.SignatureSize], raw[len(raw)-ed25519.SignatureSize:]
	if !ed25519.Verify(pub, body, sig) {
		return p, errors.New("signature does not match")
	}
	var w wire
	if err := cbor.Unmarshal(body, &w); err != nil {
		return p, err
	}
	return fromWire(w)
}

func toWire(p Payload) (wire, error) {
	dev, _ := crockford.Decode(p.Device)
	id, err := ulid.ParseStrict(p.PharmacyID)
	if err != nil {
		return wire{}, fmt.Errorf("pharmacy ID: %w", err)
	}
	su, err := dateInt(p.SupportUntil)
	if err != nil {
		return wire{}, fmt.Errorf("support until: %w", err)
	}
	ia, err := dateInt(p.IssuedAt)
	if err != nil {
		return wire{}, fmt.Errorf("issued at: %w", err)
	}
	return wire{p.V, dev, id[:], p.PharmacyName, p.Edition, p.MaxDevices, su, ia}, nil
}

func fromWire(w wire) (Payload, error) {
	if len(w.PharmacyID) != 16 {
		return Payload{}, errors.New("bad pharmacy ID")
	}
	var id ulid.ULID
	copy(id[:], w.PharmacyID)
	return Payload{
		V: w.V, Device: crockford.Encode(w.Device), PharmacyID: id.String(),
		PharmacyName: w.PharmacyName, Edition: w.Edition, MaxDevices: w.MaxDevices,
		SupportUntil: intDate(w.SupportUntil), IssuedAt: intDate(w.IssuedAt),
	}, nil
}

func dateInt(s string) (int, error) {
	t, err := time.Parse("2006-01-02", s)
	if err != nil {
		return 0, err
	}
	return t.Year()*10000 + int(t.Month())*100 + t.Day(), nil
}

func intDate(n int) string {
	return fmt.Sprintf("%04d-%02d-%02d", n/10000, n/100%100, n%100)
}

// NormalizeDevice checks a device code (16 Base32 characters, 10 bytes) and
// returns it without dashes, in upper case.
func NormalizeDevice(s string) (string, error) {
	raw, err := crockford.Decode(s)
	if err != nil {
		return "", err
	}
	if len(raw) != 10 {
		return "", fmt.Errorf("a device code has 16 characters, got %d bytes", len(raw))
	}
	return crockford.Encode(raw), nil
}
