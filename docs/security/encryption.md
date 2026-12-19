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
| Key slot 1 (owner copy) | `key_slots` table and the backup header | Anyone with the owner's PIN or password |
| Key slot 2 (master copy) | `key_slots` table and the backup header | Only someone holding the master private key |
| Master private key | Mohammed's licensing tool | Mohammed |

## Everyday use

1. At setup the app creates the data key, encrypts the new database with it, and writes both key slots.
2. On each start the owner (or the single user) enters their PIN; the app opens slot 1 and the database.
3. Changing the PIN only rewrites slot 1. The data and slot 2 are untouched.

## Recovery and support

| Situation | What happens |
| --- | --- |
| Owner forgets PIN | Mohammed's tool opens slot 2 from a backup or the device export, then the owner sets a new PIN |
| Device broken, backup exists | Restore on a new device with the backup password, or with Mohammed's tool if the password is lost |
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
