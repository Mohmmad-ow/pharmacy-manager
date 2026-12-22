// Package keys creates and loads the signing key (Ed25519) and the master
// key (X25519). Private keys live only on the owner's machine; the folder is
// never inside the repository.
package keys

import (
	"crypto/ecdh"
	"crypto/ed25519"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

// Set is a loaded key folder.
type Set struct {
	Signing ed25519.PrivateKey
	Master  *ecdh.PrivateKey
}

const (
	signingFile = "signing.key"
	masterFile  = "master.key"
)

// DefaultDir is ~/.pharmacy-manager/dev-keys.
func DefaultDir() string {
	home, err := os.UserHomeDir()
	if err != nil {
		return "dev-keys"
	}
	return filepath.Join(home, ".pharmacy-manager", "dev-keys")
}

// Generate writes a new key pair set into dir. It refuses to overwrite.
func Generate(dir string) (*Set, error) {
	for _, f := range []string{signingFile, masterFile} {
		if _, err := os.Stat(filepath.Join(dir, f)); err == nil {
			return nil, fmt.Errorf("%s already exists in %s; keys are never overwritten", f, dir)
		}
	}
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return nil, err
	}
	seed := make([]byte, ed25519.SeedSize)
	if _, err := rand.Read(seed); err != nil {
		return nil, err
	}
	master, err := ecdh.X25519().GenerateKey(rand.Reader)
	if err != nil {
		return nil, err
	}
	s := &Set{Signing: ed25519.NewKeyFromSeed(seed), Master: master}
	if err := write(filepath.Join(dir, signingFile), seed); err != nil {
		return nil, err
	}
	if err := write(filepath.Join(dir, masterFile), master.Bytes()); err != nil {
		return nil, err
	}
	pub := fmt.Sprintf("signing %s\nmaster %s\n", hex.EncodeToString(s.SigningPublic()), hex.EncodeToString(s.MasterPublic()))
	if err := os.WriteFile(filepath.Join(dir, "public.txt"), []byte(pub), 0o644); err != nil {
		return nil, err
	}
	return s, nil
}

func write(path string, b []byte) error {
	return os.WriteFile(path, []byte(hex.EncodeToString(b)+"\n"), 0o600)
}

func read(path string) ([]byte, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	return hex.DecodeString(strings.TrimSpace(string(b)))
}

// Load reads a key folder made by Generate.
func Load(dir string) (*Set, error) {
	seed, err := read(filepath.Join(dir, signingFile))
	if err != nil {
		return nil, fmt.Errorf("signing key: %w (run `license keygen` first)", err)
	}
	if len(seed) != ed25519.SeedSize {
		return nil, errors.New("signing key has the wrong length")
	}
	mb, err := read(filepath.Join(dir, masterFile))
	if err != nil {
		return nil, fmt.Errorf("master key: %w", err)
	}
	master, err := ecdh.X25519().NewPrivateKey(mb)
	if err != nil {
		return nil, err
	}
	return &Set{Signing: ed25519.NewKeyFromSeed(seed), Master: master}, nil
}

// SigningPublic is the public key the app checks activation codes with.
func (s *Set) SigningPublic() ed25519.PublicKey {
	return s.Signing.Public().(ed25519.PublicKey)
}

// MasterPublic is the public key the app seals the master slot with.
func (s *Set) MasterPublic() []byte { return s.Master.PublicKey().Bytes() }
