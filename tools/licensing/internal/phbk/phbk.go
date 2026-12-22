// Package phbk reads the header of an app backup file
// (docs/operations/backup-transfer.md) to find its master key slot.
package phbk

import (
	"encoding/base64"
	"encoding/binary"
	"encoding/json"
	"errors"
	"io"
	"os"
)

// Slot is one key slot as the app writes it.
type Slot struct {
	Kind string `json:"kind"`
	Data string `json:"data"`
}

// Header holds the fields the tool needs.
type Header struct {
	Format     int    `json:"format"`
	PharmacyID string `json:"pharmacy_id"`
	DeviceID   string `json:"device_id"`
	CreatedAt  int64  `json:"created_at"`
	KeySlots   []Slot `json:"key_slots"`
}

// ReadHeader reads the header of a .phbk file.
func ReadHeader(path string) (*Header, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	start := make([]byte, 8)
	if _, err := io.ReadFull(f, start); err != nil || string(start[:4]) != "PHBK" {
		return nil, errors.New("not a backup file")
	}
	n := binary.BigEndian.Uint32(start[4:])
	if n > 1<<20 {
		return nil, errors.New("header too large")
	}
	b := make([]byte, n)
	if _, err := io.ReadFull(f, b); err != nil {
		return nil, err
	}
	var h Header
	if err := json.Unmarshal(b, &h); err != nil {
		return nil, err
	}
	return &h, nil
}

// MasterSlot returns the master slot bytes, if the backup has one.
func (h *Header) MasterSlot() ([]byte, error) {
	for _, s := range h.KeySlots {
		if s.Kind == "master" {
			return base64.StdEncoding.DecodeString(s.Data)
		}
	}
	return nil, errors.New("this backup has no master key slot (made before key slots existed)")
}
