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
