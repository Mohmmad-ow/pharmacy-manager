# Backup and transfer

One encrypted file holds everything: the database, settings, templates and the pharmacy logo. The same file is used to restore after a wipe and to move to a new device.

## The backup file

| Part | Content |
| --- | --- |
| Header | Format version, app version, schema version, pharmacy ID, created time, both [key slots](../security/encryption.md) |
| Body | The SQLite database snapshot and attached files, compressed, then encrypted with the data key (AES-256-GCM) |
| Checksum | SHA-256 of the body, checked before any restore |

File name: `pharmacy-<YYYY-MM-DD>-<HHmm>.phbk`.

### As built (format version 1)

- Layout: `PHBK`, a 4-byte header length, the header as JSON, the body, then the SHA-256 of the body.
- The body is a `VACUUM INTO` snapshot of the database. SQLCipher writes it encrypted with the same data key (AES-256 with an HMAC on every page), so it is not compressed and has no second encryption layer. The snapshot never reaches the disk unencrypted.
- A file is written as `.part` and renamed only when complete. Two backups in the same minute get `-2`, `-3`.
- The header's `key_slots` list is empty until the key slots are built (#27). Until then a backup opens only with the device's own data key.
- Settings files, templates and the logo are not in the file yet; they join when restore is built (#28).

## When backups happen

- **Automatically at each daily close.** The app keeps the last 14 on the device.
- **Manually** from Settings → Backup, any time.
- **Copies off the device:** the owner can save to a USB stick or SD card, or share the file to themselves on WhatsApp. A backup on the same device does not survive a broken device, so the app reminds the owner weekly if no copy has left the device.

## Restore on the same or a new device

1. Install the app and activate it (a new device needs a new activation code; see [Licensing](../security/licensing.md)).
2. On the first screen choose **Restore from backup** instead of a new setup.
3. Pick the file and enter the owner's PIN or backup password.
4. The app checks the checksum and schema version, restores into a new database, and only then replaces the old one. If anything fails, the old data stays.
5. Older backups are migrated to the current schema on restore.

## Moving to a new device

Backup on device A → copy the file → restore on device B → activate B. Device A should then be deactivated by staff in the licensing record, so the pharmacy stays within its device limit.

## Later: direct transfer

Version 2 adds pairing two devices on the same Wi-Fi to send the backup directly, using the same file format.
