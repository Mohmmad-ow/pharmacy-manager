# Features by version

Each feature has an ID used in issues, commits and the [build plan](../build/plan.md). A feature moves to a later version rather than being dropped silently.

## Version 1.0 (offline edition)

| ID | Feature | Details |
| --- | --- | --- |
| F01 | Activation lock | Device code, signed activation code, works offline. [Licensing](../security/licensing.md) |
| F02 | Setup wizard | Pharmacy name and logo, owner PIN, backup password, recovery sheet, printer test |
| F03 | Sales counter | Search by trade name, scientific name or barcode; sell by box, strip or unit; cash or on account; returns |
| F04 | Alternatives | When an item is out of stock, show items with the same scientific name, strength and form |
| F05 | Pricing | Cost in USD or IQD, selling price, optional official price; exchange-rate change suggests new prices; warning when selling above the official price |
| F06 | Stock in by batch | Supplier invoice with batch, expiry, quantity and bonus units; real cost per unit after bonus |
| F07 | Expiry list | Items expiring within 30, 60 and 90 days, with their supplier |
| F08 | Reorder list | Items below their minimum, the closest to running out first, grouped by supplier; order templates with medicines or typed items; send by WhatsApp or print |
| F09 | Supplier balances | Purchases, payments, balance owed per مذخر |
| F10 | Customer accounts | Balances, payments, one-tap WhatsApp reminder |
| F11 | Daily close | Sales, expected cash, expenses, profit; triggers the daily backup |
| F12 | Users and roles | Single-user by default; optional owner and clerk roles with PINs |
| F13 | Medicine library | Built-in signed library; updates by internet or file; pharmacy edits always win |
| F14 | Instruction labels | Templates, per-medicine default instructions, icons for times of day |
| F15 | Receipts | Arabic receipts rendered as images for 58 mm and 80 mm thermal printers |
| F16 | Backup and restore | One encrypted file; automatic at daily close; manual any time |
| F17 | Audit log | Price changes, deleted or returned sales, restores, role and user changes |
| F18 | Demo mode | Made-up pharmacy data; no activation needed; starts over every time and marks its prints, so it cannot be used for real sales |
| F19 | Accessibility | Large-text mode; Arabic-Indic or Western digits |
| F20 | Support file | Exports errors, versions and sizes, never customer or patient data |
| F25 | Quick add | Add a medicine with name, price, pack size and barcode; a "needs details" list for the rest; unknown barcodes offer to add |
| F26 | 2D codes when receiving | Scanning a pack's GS1 DataMatrix fills batch number and expiry on the invoice line |
| F27 | Printer connections | Network, USB and Bluetooth printers on Windows and Android, found by discovery; printer choice stored per device |

## Version 1.x (after first pharmacies use it)

| ID | Feature |
| --- | --- |
| F21 | Import a supplier's Excel price list into stock and prices |
| F22 | Refill reminders for chronic-medicine customers |
| F23 | Sticker label printer support (in addition to receipt printers) |
| F24 | Reading the Ministry's Gudea price sticker, if its format allows |

## Version 2.0 (several devices, no server)

| ID | Feature |
| --- | --- |
| F30 | Pair two devices in the same pharmacy |
| F31 | Swap movements and record changes over local Wi-Fi |
| F32 | Conflict view for records edited on two devices |

## Cloud edition (separate track)

See [Cloud edition plan](../cloud/plan.md).

## Never

- Processing card or wallet payments; the app only records them.
- Suggesting doses, interactions or diagnoses; it only prints what the pharmacist writes.
- Reporting to the Ministry of Health on the pharmacy's behalf.
