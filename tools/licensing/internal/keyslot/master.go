// Package keyslot builds and opens the master key slot (decision D22): a
// fresh X25519 key pair per slot, HKDF-SHA256 over the shared secret, and
// AES-256-GCM. The app (Dart) uses the same construction.
//
// Layout: version (1) | ephemeral public key (32) | nonce (12) | sealed key
// (32 + 16-byte tag). The first 33 bytes are the associated data.
package keyslot

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/ecdh"
	"crypto/hkdf"
	"crypto/sha256"
	"errors"
	"io"
)

const (
	version = 1
	info    = "pharmacy-manager/master-slot/v1"
	// SlotSize is the length of a sealed master slot.
	SlotSize = 1 + 32 + 12 + 32 + 16
)

func deriveKey(shared, ephPub, masterPub []byte) ([]byte, error) {
	salt := append(append([]byte{}, ephPub...), masterPub...)
	return hkdf.Key(sha256.New, shared, salt, info, 32)
}

// SealMaster wraps a 32-byte data key for the master public key. rnd gives the
// ephemeral key and the nonce (crypto/rand in use; fixed in test vectors).
func SealMaster(masterPub *ecdh.PublicKey, dataKey []byte, rnd io.Reader) ([]byte, error) {
	if len(dataKey) != 32 {
		return nil, errors.New("data key must be 32 bytes")
	}
	seed := make([]byte, 32)
	if _, err := io.ReadFull(rnd, seed); err != nil {
		return nil, err
	}
	eph, err := ecdh.X25519().NewPrivateKey(seed)
	if err != nil {
		return nil, err
	}
	shared, err := eph.ECDH(masterPub)
	if err != nil {
		return nil, err
	}
	ephPub := eph.PublicKey().Bytes()
	k, err := deriveKey(shared, ephPub, masterPub.Bytes())
	if err != nil {
		return nil, err
	}
	nonce := make([]byte, 12)
	if _, err := io.ReadFull(rnd, nonce); err != nil {
		return nil, err
	}
	gcm, err := newGCM(k)
	if err != nil {
		return nil, err
	}
	head := append([]byte{version}, ephPub...)
	out := append(append([]byte{}, head...), nonce...)
	return gcm.Seal(out, nonce, dataKey, head), nil
}

// OpenMaster unwraps the data key with the master private key.
func OpenMaster(master *ecdh.PrivateKey, slot []byte) ([]byte, error) {
	if len(slot) != SlotSize || slot[0] != version {
		return nil, errors.New("not a master key slot")
	}
	head, nonce, sealed := slot[:33], slot[33:45], slot[45:]
	ephPub, err := ecdh.X25519().NewPublicKey(head[1:])
	if err != nil {
		return nil, err
	}
	shared, err := master.ECDH(ephPub)
	if err != nil {
		return nil, err
	}
	k, err := deriveKey(shared, head[1:], master.PublicKey().Bytes())
	if err != nil {
		return nil, err
	}
	gcm, err := newGCM(k)
	if err != nil {
		return nil, err
	}
	key, err := gcm.Open(nil, nonce, sealed, head)
	if err != nil {
		return nil, errors.New("this slot was not made for this master key, or it is damaged")
	}
	return key, nil
}

func newGCM(k []byte) (cipher.AEAD, error) {
	block, err := aes.NewCipher(k)
	if err != nil {
		return nil, err
	}
	return cipher.NewGCM(block)
}
