# Decisions

This page records product decisions and their status. When a decision changes, update its row and add a line to the change log at the bottom; do not delete old decisions.

## Product decisions

| # | Decision | Status | Decided |
| --- | --- | --- | --- |
| D1 | **Fully offline is the main edition.** After installation and activation the app needs nothing else. Internet is optional and only used to pull medicine-library updates. | Decided | 2026-12-19 |
| D2 | **Locked until activated.** A fresh install does nothing until Mohammed or his staff enter a valid activation code. See [Licensing](../security/licensing.md). | Decided | 2026-12-19 |
| D3 | **One-file backup and restore.** A single backup file restores everything onto a new device or a wiped one. See [Backup and transfer](../operations/backup-transfer.md). | Decided | 2026-12-19 |
| D4 | **Easy transfer between devices** using the same backup file. | Decided | 2026-12-19 |
| D5 | **Roles are optional.** Single-user mode by default; owner and clerk roles can be switched on. | Decided | 2026-12-19 |
| D6 | **Printed usage instructions** from templates, written by the pharmacist. See [Printing](../operations/printing.md). | Decided | 2026-12-19 |
| D7 | **Built-in medicine library**, updatable over the internet or by file. See [Medicine library](../operations/medicine-library.md). | Decided | 2026-12-19 |
| D8 | **Several devices later, with no server.** Devices swap data directly under rules engineered later. | Decided | 2026-12-19 |
| D9 | **Light encryption with two keys.** Either the pharmacy's own secret or Mohammed's master key opens the data. See [Encryption](../security/encryption.md). | Decided | 2026-12-19 |
| D10 | **Audit log** of price changes, deleted sales, restores and role changes. | Decided | 2026-12-19 |
| D11 | **Demo mode** with made-up data for showing the app before activation. | Decided | 2026-12-19 |
| D12 | **Library update mechanism ships in version 1; pricing of updates is undecided.** | Mechanism decided, price open | 2026-12-19 |
| D13 | **One Flutter codebase** for Android and Windows. | Decided | 2026-12-19 |
| D14 | **Power-cut safety.** Every sale is committed the moment it is confirmed; the database is checked on every start. | Decided | 2026-12-19 |
| D15 | **Large-text mode and a choice of Arabic-Indic or Western digits.** | Decided | 2026-12-19 |
| D16 | **Plan for a cloud edition** without building it yet; the offline app follows the [sync-ready rules](../architecture/sync-ready.md). | Decided | 2026-12-19 |
| D17 | **Printers connect every common way: network, USB and Bluetooth.** One receipt image and one ESC/POS byte stream; only the connection differs. On Windows, USB, paired Bluetooth and shared printers all go through the Windows print queue as raw data. On Android, Bluetooth and USB each get their own connection. The system print dialog is the last resort. Which connection is built first follows the printer survey (#52). See [Printing](../operations/printing.md#connections). | Decided | 2026-12-20 |
| D18 | **The printer choice belongs to the device, not the pharmacy.** It is stored in the device's own settings file, so it is never copied to another device by backup, transfer or sync. | Decided | 2026-12-20 |
| D19 | **Adding a medicine should take seconds.** In order: pick it from the medicine library (search or barcode), then fill only price and stock rules; if it is not in the library, a quick add asks for name, price, pack size and barcode, and the medicine goes on a "needs details" list until it is complete. A barcode, once linked, is never asked for again. See [Medicine library](../operations/medicine-library.md#adding-medicines). | Decided | 2026-12-20 |
| D20 | **Read the 2D code (GS1 DataMatrix) on packs when receiving stock** to fill the batch number and expiry. A barcode on its own carries no medicine details; only the library or the pharmacy's own records can turn it into a medicine. | Decided | 2026-12-20 |
| D21 | **Three key slots, kept in a file beside the database.** The data key is wrapped three times: with the owner's PIN (on the device only), with the backup password (on the device and in every backup), and with the master public key (on the device and in every backup). A PIN is short enough to guess offline, so it never travels in a backup file. The slots live in `keys.json` next to the database, because the database cannot be read until a slot has been opened. The owner PIN that unlocks the data is 6 to 8 digits. See [Encryption](../security/encryption.md). | Decided | 2026-12-21 |
| D22 | **The master slot is an X25519 sealed box built from standard parts:** a fresh X25519 key pair per slot, HKDF-SHA256 over the shared secret, and AES-256-GCM. The same construction is written in Go (licensing tool) and Dart (app), and a shared test vector keeps them matching. | Decided | 2026-12-21 |
| D23 | **The medicine library is a list to pick from, not a starting stock list.** Loading a library adds nothing by itself; medicines are picked from it (D19), and updates only touch medicines the pharmacy has. Thousands of medicines it never sells would bury the ones it does. | Decided | 2026-12-22 |
| D24 | **Camera scanning reads codes on the device only.** Android uses `flutter_zxing`, which needs no Google service and no internet; Google's ML Kit reads damaged codes better but collects usage data. Windows PCs use USB or Bluetooth scanners. | Decided | 2026-12-22 |

## Open questions

| Question | Who answers | Notes |
| --- | --- | --- |
| Product name and Arabic name | Mohammed | Needed before the first public release |
| License price and support or update price | Mohammed, after pharmacist interviews | See D12 |
| Source of medicine names and reference prices | Mohammed | Ministry lists, supplier price lists or own entry; check usage rights |
| Does Gudea require anything from the pharmacy, such as scanning stickers? | Pharmacists | Decides whether sticker scanning is needed |
| Which receipt and label printers are common in local pharmacies? | Pharmacists | Decides which printers to test first |

## Change log

| Date | Change |
| --- | --- |
| 2026-12-19 | First set of decisions D1 to D16 recorded from the product workshop. |
| 2026-12-20 | D17 to D20: printer connections, device-local printer setting, fast medicine entry, 2D codes at receiving. |
| 2026-12-21 | D21 and D22: three key slots in a file beside the database; how the master slot is built. |
| 2026-12-22 | D23: the library is a reference list. |
| 2026-12-22 | D24: camera scanning on the device only. |
