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
- The header's `key_slots` list holds the backup password slot and the master slot. The owner PIN slot is never in a backup.
- The pharmacy name and logo are rows in the settings table, so they are in every backup. The printer settings still are too, which goes against D18 (the printer belongs to the device); moving them to the device is #60. Language, digits and theme belong to the device (`prefs.json`) and are not.

### Restore as built (M4)

- From the first screen after activation ("Restore from a backup"), from the unlock screen, or from Settings → Security (which locks the app first).
- The app checks the checksum and the schema version (a backup from a newer app is refused), opens the snapshot with the backup password or a recovery key, copies it to `restore.tmp.db`, runs the migrations, records the restore in the audit log, and only then swaps it in. The previous database is kept as `pharmacy.db.before-restore` until the next restore.
- The owner chooses a PIN for this device during the restore. With a recovery key, a new backup password too.

### Copies off the device as built (M4)

- "Save a copy" in Settings → Backups: Save as on Windows (USB stick, another drive), the share sheet on Android (WhatsApp, Files, SD card).
- Today shows a reminder to the owner when backups exist but no copy left the device in the last 7 days.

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
