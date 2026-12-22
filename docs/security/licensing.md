# Licensing and activation

A fresh install is locked until it receives an activation code signed with Mohammed's private key. The app checks the signature offline with a public key built into it, so activation needs a phone call or a WhatsApp message, not an internet connection on the pharmacy's device.

## Flow

```mermaid
sequenceDiagram
    participant P as Pharmacy device
    participant S as Mohammed or staff
    participant T as Licensing tool
    P->>P: First launch: create install ID, read device fingerprint
    P->>S: Shows device code (read aloud, WhatsApp, or QR)
    S->>T: Device code + pharmacy name + edition + device limit
    T->>T: Sign with Ed25519 private key
    T->>S: Activation code
    S->>P: Enters or scans activation code
    P->>P: Verify signature with built-in public key
    P->>P: Unlock, start setup wizard
```

## Device code

- **Install ID:** 16 random bytes created on first launch and stored in the app's private storage.
- **Fingerprint:** a hash of stable device properties (Android ID, or the Windows machine GUID).
- **Device code:** the first 10 bytes of `SHA-256(install_id ‖ fingerprint)`, shown as Crockford Base32 in groups (`7KQ2-M9XA-4TPC-HW3D`). Easy to read over the phone, no confusing characters.

## Activation code

The licensing tool signs this payload:

| Field | Example | Purpose |
| --- | --- | --- |
| `v` | `1` | Payload format version |
| `device` | `7KQ2M9XA4TPCHW3D` | Binds the code to one device |
| `pharmacy_id` | ULID | Same across all devices of one pharmacy |
| `pharmacy_name` | `صيدلية النور` | Shown in the app and on receipts |
| `edition` | `offline` | `offline`, `multi`, `cloud` |
| `max_devices` | `1` | For editions with several devices |
| `support_until` | `2027-12-31` | Library updates and support end date; the app keeps working after it |
| `issued_at` | `2026-12-20` | |

Encoding: CBOR payload + 64-byte Ed25519 signature, Base32 encoded and also offered as a QR code. If it is too long to read aloud, staff send it on WhatsApp or show the QR.

**As built:** the payload uses one-letter keys (`v`, `d` device bytes, `p` pharmacy ULID bytes, `n` name, `e` edition, `m` max devices, `s` support until, `i` issued, dates as `YYYYMMDD` numbers). A code is about 290 characters in groups of 5, so it goes by WhatsApp, not by phone. The app checks it offline against the signing public key built into it, and says plainly when a code was made for another device.

## Rules

- The app never stops working when `support_until` passes; only library updates stop.
- A copied activation code fails on another device because its device code differs.
- Reinstalling on the same device after a wipe creates a new install ID, so it needs a new code. The licensing tool keeps a record per pharmacy so staff can reissue quickly.
- **Demo mode** runs without activation, with made-up data, and makes no backups. It cannot stand in for a real pharmacy: its data starts over every time it is opened, and everything it prints is marked as a demo.

## Licensing tool

A small command-line tool in `tools/licensing/` (Go), later with a simple web page for staff:

```bash
license keygen                       # once; refuses to overwrite existing keys
license issue --device 7KQ2-M9XA-4TPC-HW3D --pharmacy "صيدلية النور" --edition offline --support-until 2027-12-31 --qr code.png
license list --pharmacy <pharmacy name or id>
license sign-library library-2027-01.db   # writes library-2027-01.phlib
license recover --slot <recovery request>  # or --backup file.phbk
```

Built in M4 (`tools/licensing/`, see its README). Keys live in `~/.pharmacy-manager/` and records in `~/.pharmacy-manager/licenses.jsonl`, which reuses the pharmacy ID when the same pharmacy gets another device. CI runs `gofmt`, `go vet` and the tests.

It also holds the **master key** used for data recovery. See [Encryption](encryption.md).

## Honest limits

No offline lock is uncrackable. Someone who patches the app binary can skip the check. The goal is to stop casual copying and reselling, which is what matters for a local product sold with support.

## Protecting the private keys

- The signing key and the master key live only on Mohammed's machine, with one offline copy (an encrypted USB stick kept somewhere safe).
- Never in the repository, never in CI, never sent to staff. Staff use the tool on Mohammed's machine or through a small internal service that holds the key.
- If a key leaks, release an app update with a new public key and reissue codes.
