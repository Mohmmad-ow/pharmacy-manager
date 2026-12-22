// Package records keeps one line of JSON per issued code, so staff can find a
// pharmacy and reissue quickly after a reinstall.
package records

import (
	"bufio"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
)

// Record is one issued activation code.
type Record struct {
	IssuedAt     string `json:"issued_at"`
	PharmacyID   string `json:"pharmacy_id"`
	PharmacyName string `json:"pharmacy_name"`
	Device       string `json:"device"`
	Edition      string `json:"edition"`
	MaxDevices   int    `json:"max_devices"`
	SupportUntil string `json:"support_until"`
	Note         string `json:"note,omitempty"`
	Code         string `json:"code"`
}

// DefaultPath is ~/.pharmacy-manager/licenses.jsonl.
func DefaultPath() string {
	home, err := os.UserHomeDir()
	if err != nil {
		return "licenses.jsonl"
	}
	return filepath.Join(home, ".pharmacy-manager", "licenses.jsonl")
}

// Append adds a record to the file.
func Append(path string, r Record) error {
	if err := os.MkdirAll(filepath.Dir(path), 0o700); err != nil {
		return err
	}
	f, err := os.OpenFile(path, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o600)
	if err != nil {
		return err
	}
	defer f.Close()
	b, err := json.Marshal(r)
	if err != nil {
		return err
	}
	_, err = f.Write(append(b, '\n'))
	return err
}

// List returns the records whose pharmacy ID or name contains filter
// (any record when filter is empty), oldest first.
func List(path, filter string) ([]Record, error) {
	f, err := os.Open(path)
	if os.IsNotExist(err) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	defer f.Close()
	var out []Record
	sc := bufio.NewScanner(f)
	sc.Buffer(make([]byte, 64*1024), 1<<20)
	low := strings.ToLower(filter)
	for sc.Scan() {
		var r Record
		if err := json.Unmarshal(sc.Bytes(), &r); err != nil {
			continue
		}
		if low == "" || r.PharmacyID == filter ||
			strings.Contains(strings.ToLower(r.PharmacyName), low) {
			out = append(out, r)
		}
	}
	return out, sc.Err()
}

// FindPharmacy returns the ID of an earlier record with exactly this name.
func FindPharmacy(path, name string) string {
	all, _ := List(path, "")
	for i := len(all) - 1; i >= 0; i-- {
		if all[i].PharmacyName == name {
			return all[i].PharmacyID
		}
	}
	return ""
}
