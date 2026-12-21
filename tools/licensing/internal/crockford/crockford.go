// Package crockford encodes bytes as Crockford Base32: digits and upper-case
// letters without I, L, O and U, so codes can be read aloud over the phone.
package crockford

import (
	"errors"
	"strings"
)

const alphabet = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

// Encode returns the Base32 text of b, with no padding.
func Encode(b []byte) string {
	var sb strings.Builder
	var buf uint64
	bits := 0
	for _, c := range b {
		buf = buf<<8 | uint64(c)
		bits += 8
		for bits >= 5 {
			bits -= 5
			sb.WriteByte(alphabet[(buf>>uint(bits))&31])
		}
	}
	if bits > 0 {
		sb.WriteByte(alphabet[(buf<<uint(5-bits))&31])
	}
	return sb.String()
}

// Decode reads Base32 text. Dashes and spaces are ignored, letters may be
// lower case, and the look-alikes O, I and L are read as 0, 1 and 1.
func Decode(s string) ([]byte, error) {
	var out []byte
	var buf uint64
	bits := 0
	for _, r := range strings.ToUpper(s) {
		switch r {
		case '-', ' ', '\t', '\n', '\r':
			continue
		case 'O':
			r = '0'
		case 'I', 'L':
			r = '1'
		}
		v := strings.IndexRune(alphabet, r)
		if v < 0 {
			return nil, errors.New("not a valid code: unexpected character " + string(r))
		}
		buf = buf<<5 | uint64(v)
		bits += 5
		if bits >= 8 {
			bits -= 8
			out = append(out, byte(buf>>uint(bits)))
		}
	}
	return out, nil
}

// Group splits text into dash-separated groups of n characters.
func Group(s string, n int) string {
	var parts []string
	for len(s) > n {
		parts = append(parts, s[:n])
		s = s[n:]
	}
	if s != "" {
		parts = append(parts, s)
	}
	return strings.Join(parts, "-")
}
