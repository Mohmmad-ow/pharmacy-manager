# Encryption and master key

The database and backup files are encrypted with one random **data key**. That key is stored twice on the device, and either copy opens it: one copy is locked with the pharmacy's own secret, the other with Mohammed's master public key. The pharmacy never needs to share their password, and Mohammed can still open their data for recovery or support.

This is deliberately light encryption for a local app: standard tools, no hardware security, nothing the pharmacist has to manage beyond their own PIN.

## How the two copies work

```mermaid
flowchart LR
    DK["Data key<br/>32 random bytes"] --> DB["Encrypted database<br/>SQLCipher"]
    DK --> BK["Encrypted backups"]
    OWNER["Owner secret<br/>PIN or password"] -->|Argon2id| KEK["Owner key"]
    KEK -->|AES-256-GCM| SLOT1["Key slot 1<br/>owner copy"]
    MPUB["Master public key<br/>built into the app"] -->|X25519 sealed box| SLOT2["Key slot 2<br/>master copy"]
    SLOT1 -.unlocks.-> DK
    SLOT2 -.unlocks with master private key.-> DK
```

| Piece | Where it lives | Who can use it |
| --- | --- | --- |
| Data key | Only in memory while the app runs | The app |
| Owner PIN slot | `keys.json` beside the database, **never in backups** | Anyone with the owner's PIN, on this device |
| Backup password slot | `keys.json` and the backup header | Anyone with the backup password |
| Master slot | `keys.json` and the backup header | Only someone holding the master private key |
| Master private key | Mohammed's licensing tool | Mohammed |

### As built (M4, decisions D21 and D22)

- There are three slots, not two: the owner PIN (6–8 digits) stays on the device, and a separate backup password (8+ characters, written on paper at setup) opens backups on any device. A short PIN alone would be too weak for a file that leaves the device.
- `keys.json` sits next to the database, not in a table inside it: the slots must be readable before the database can be opened. It is written to a temporary file and renamed.
- Password slots: Argon2id (parameters stored in the slot, standard `m = 32 MiB, t = 2`), then AES-256-GCM with the slot kind as associated data.
- Master slot (93 bytes): version byte `1`, an ephemeral X25519 public key (32), a nonce (12), and the AES-256-GCM sealed data key with its tag. The AES key comes from HKDF-SHA256 over the shared secret, with salt = ephemeral key ‖ master public key and info `pharmacy-manager/master-slot/v1`. The first 33 bytes are the associated data. The Go tool and the app share test vectors, so both sides are checked byte for byte.
- SQLCipher is given the raw 32-byte key, so it does no key stretching of its own.
- The dev public keys are in `app/lib/security/public_keys.dart`. **Production keys must replace them before release.**

## Everyday use

1. At setup the app creates the data key, encrypts the new database with it, and writes both key slots.
2. On each start the owner (or the single user) enters their PIN; the app opens slot 1 and the database.
3. Changing the PIN only rewrites slot 1. The data and slot 2 are untouched.

## Recovery and support

| Situation | What happens |
| --- | --- |
| Owner forgets PIN | The unlock screen shows a "recovery request" code (the master slot). The owner sends it on WhatsApp; `license recover --slot <code>` prints a recovery key. The owner types it in, sets a new PIN and backup password, and the app re-keys the database (`PRAGMA rekey`) so the key that was sent no longer opens anything |
| Device broken, backup exists | Restore on a new device with the backup password, or with a recovery key from `license recover --backup <file>` if the password is lost |
| Support needs to inspect data | Only with the owner's permission, through the licensing tool |

## Rules

- **Tell pharmacies up front.** The setup screen and the sales agreement say that Mohammed holds a recovery key and can open the data for recovery and support.
- **Clerks never see the data key**; they log in with their own PIN, which only unlocks the app session, not the key slots.
- **The master private key is the crown jewel.** Anyone who has it can open every pharmacy's data. Store it as described in [Licensing](licensing.md#protecting-the-private-keys).
- Argon2id parameters are tuned for low-end tablets (target about 0.5 seconds); the exact values are fixed in code and recorded in the release notes.

## What this does not protect against

- Someone who knows the owner's PIN.
- Someone who has the master private key.
- A modified app built by an attacker. The goal is to protect data on a lost or stolen device and in stray backup files, not to resist a determined expert.
