# Journal

A running log of what was built, what was decided along the way and what was learned. Newest entries first. The plan itself is in [Build plan](plan.md); this page records what actually happened.

## Where things stand

| Milestone | State | Pull request |
| --- | --- | --- |
| Docs and GitHub setup | Done | Merged to `main` |
| Design prototype | Done | [#54](https://github.com/Mohmmad-ow/pharmacy-manager/pull/54), merged |
| M0 · Foundations | Done | [#55](https://github.com/Mohmmad-ow/pharmacy-manager/pull/55), merged |
| M1 · Catalogue & stock | Done | [#56](https://github.com/Mohmmad-ow/pharmacy-manager/pull/56), merged |
| M2 · Sales counter | Done; camera scanning to try on a real tablet, USB/Bluetooth printers to try (#58, #59) | [#57](https://github.com/Mohmmad-ow/pharmacy-manager/pull/57), merged |
| M3 · Suppliers, customers & close | Done; pack codes to check with real packs and a scanner | [#67](https://github.com/Mohmmad-ow/pharmacy-manager/pull/67), merged |
| M4 · Security & backup | Built; real plug-pull runs left (#29); production keys before release | [#68](https://github.com/Mohmmad-ow/pharmacy-manager/pull/68), merged |
| M5 · Library, labels & demo | Built with a made-up sample; the real medicine list waits for #51 | [#69](https://github.com/Mohmmad-ow/pharmacy-manager/pull/69), merged |

---

## 2026-12-26 · Arabic user guide

Branch `feature/arabic-user-guide`. The guide part of #36.

- **Seven pages** in `docs/guide/`, in Arabic and right-to-left: start page, setup, selling, stock, accounts and daily close, backup and security, and problems. The site publishes them with the other docs.
- **Pictures come from the app itself.** `flutter test tool/guide_pictures.dart` (from `app/`) opens the real screens with made-up data and writes the pictures again. Run it after a screen changes.
- **Checked:** every button and page name quoted in the guide against the app's Arabic texts, every link, and the layout on a phone and a PC.

### Found while writing

- The WhatsApp reminder writes "صيدلية" before the pharmacy's name, so "صيدلية النور" becomes "صيدلية صيدلية النور".
- Expired stock still counts as stock until it is written off, so a medicine with only expired packs can be missing from the reorder list. The guide tells people to write it off promptly.
- Opening stock can be typed only in quick add. For other medicines the guide describes receiving it from a supplier named "رصيد افتتاحي".

### Still to do

- Have a pharmacist read the guide.
- Release notes, the release checklist and the `v1.0.0` tag (#36).

## 2026-12-26 · The Arabic font travels with the app

Same branch. The font part of #7.

- **IBM Plex Sans Arabic** in three weights (regular, semi-bold, bold; 0.7 MB) from the Google Fonts repository, under the SIL Open Font License. It has Latin letters too, so English uses it as well. The license is on the app's list of licenses.
- **Before:** the theme named this font without including it, so each device showed its own.
- **Receipts and labels** set their own text style and had no font at all; they now use the same one.
- **Checked:** `test/ui/font_test.dart`, every Arabic letter and digit present in the files, and pictures of the main screens in Arabic and English.

### Still to do

- Look at a receipt and a label from a real 203 dpi printer (#52). The Arabic zero is a small dot in this font.

## 2026-12-26 · Search on 20,000 medicines

Branch `feature/search-speed-and-font`. The last part of #14.

- **The problem:** every key typed worked out the stock of every medicine, and `units` had no index on its medicine. A first search took 4.4 s with 2,000 medicines and did not finish in a minute with 20,000.
- **Now:** names and codes are kept in memory (`MedicineIndex`), read again only after a medicine or barcode changes, and stock is worked out only for the medicines found. The counter shows the best 100 matches, with names that start with the search first.
- **Schema 5:** five indexes, on `units`, `medicine_barcodes`, `sales` and `sale_lines`. The migration only adds them.
- **Measured on the development PC** (encrypted file, 20,000 medicines, 120,000 movements, middle of five runs): 18 to 91 ms at the counter, 8 ms for a barcode, 270 to 493 ms for broad searches on the stock page, about 540 ms for the whole stock list.
- **Checked:** `test/data/search_speed_test.dart` runs with the other tests, with a wide bound for slow build servers.

### Still to do

- Measure on a real tablet, which is slower than the PC.

## 2026-12-23 · Common items, change calculator and order templates

Branch `feature/quick-sell-and-orders`, on top of the UI work.

- **Common items at the counter:** up to 12 medicines, one tap each: a grid on a PC, a row above the cart on phones and tablets. Ranked by the number of sales in the last 90 days. Everyday medicines (a fixed list of scientific names in `quick_sale.dart`) fill the free places, so a new pharmacy with a filled database starts with useful buttons. Only what can be sold today is offered.
- **Change calculator:** under a cash payment, type the amount received or tap a likely note; the change shows in green, a missing amount in red. It is not stored and does not block the sale. The message after the sale repeats the change.
- **Reorder list:** the closest to running out comes first, by the share of its minimum that is left. "Customize" opens a supplier's list to add, remove or change items.
- **Order templates:** made from the reorder list. Medicines are ticked from a list, those running out first, and anything else can be typed. A template can be sent as it is or changed for one order without saving.
- **Schema 4:** `order_templates` and `order_template_lines`; the migration only adds tables.
- **Checked:** `test/data/orders_test.dart`, `test/ui/quick_sell_orders_test.dart` on PC and phone sizes, the migration from schema 1, and pictures in Arabic. Not tried on a real device.

## 2026-12-23 · Easier to use, screen by screen

Branch `feature/ui-polish`, on top of the phone counter. Every screen was pictured on a PC and a phone, before and after, and the rough edges were ranked and fixed.

- **Work is kept:** the cart and a half-typed invoice survive a look at another page. They used to be lost.
- **Phones:** a bottom bar opens Sell, Stock, Sales and Today with one tap; "More" opens the full menu. When receiving, the total and "Save invoice" stay in view and the fields line up in two columns. The stock list has one add button that offers both ways to add.
- **Today:** shows expired and expiring batches, medicines to reorder and whether the day is closed. Each row and number opens its page.
- **Selling:** removing a line or clearing the cart can be undone, the quantity can be typed, and on Windows F2 goes to the search box and F9 completes the sale.
- **Lists:** sales are grouped by day; amounts are larger; filters start at the reading edge; the add buttons on a PC no longer cover the list.
- **Reading:** darker greys and status colours on white, buttons that keep the app's font, and switches that no longer look disabled when off. Receipt, batch and phone numbers keep their order inside Arabic text.
- **Checked:** new widget tests (`test/ui/ux_test.dart`) and pictures in Arabic, English and dark mode. Not tried on a real device or in the running Windows app.
- **Left for later:** section titles in Settings, and the price of a full box in the search results.

## 2026-12-22 · The counter on a phone

Branch `feature/M2-phone-counter`. The keyboard used to open with the screen and leave no room for the cart.

- **Keyboard:** on a phone it opens only when the search box is tapped, and stays closed after a sale. Tablets and PCs still keep the search box ready for a scanner. So does a phone with a Bluetooth scanner, once the box has been tapped.
- **Room for the cart:** when there is little height, the discount and payment method scroll under the cart lines, and only the total and "Complete sale" stay in place. This covers small phones with the keyboard closed too.
- **Fixed in passing:** the cart heading and price line overflowed with large text on narrow screens, and cart text touched the card's edge in Arabic.
- **Checked:** widget tests for a phone, a small phone and a phone on its side, with the text at 150% in Arabic, and a full sale on the Android emulator. Not tried with a real phone or a Bluetooth scanner.

## 2026-12-22 · Camera scanning on Android

Branch `feature/M2-camera-scan`. Covers the camera part of #14.

- **Where:** a camera button in the code fields of the counter, receiving, the stock list, quick add, the medicine form and the library search, and on the activation page, which reads the QR code and activates in one step. It shows on Android only; Windows PCs use USB or Bluetooth scanners.
- **How:** `flutter_zxing` 4.2, on the device only (D24). A scan gives the same text a USB scanner would type, so it goes through the same code as before.
- **2D codes at the counter:** the counter now also understands a pack's GS1 DataMatrix (product only); before, only receiving did. This helps USB scanners too.
- **Permissions:** camera only, asked for on the first scan. The camera plugin also asks for the microphone and storage; the manifest removes both. Tablets without a camera can still install the app.
- **Fixed in passing:** the strength was shown as "mg 500" in Arabic in the cart, receipts, returns, repricing and the expiry list; the unit menu on the receiving screen was too narrow.
- **Checked:** barcodes, a DataMatrix and a QR code drawn and read back by the real engine in tests. On the Android emulator, the live camera read a sample EAN-13 from a virtual wall: unknown code, link to a medicine, then a second scan added a second box. Refusing the camera shows what to do.

### Still to do

- Try it on a real tablet with real packs: small and shiny DataMatrix codes, poor light, and the light button.
- Search speed on 20,000 items (the last part of #14).

## 2026-12-22 · Printing: per-device printer and the Windows print queue

Branch `feature/M2-printing`. Covers #60 and the code of #58.

- **Printer per device (#60):** the choice moved from the settings table to `printer.json`. An existing choice moves on the first start; restoring an older backup drops the printer it carries.
- **Windows print queue (#58):** Settings lists the printers installed in Windows, which covers USB, paired Bluetooth and shared ones. Clear messages for a printer that is off, out of paper or no longer installed.
- **Checked:** raw bytes sent through the real Windows queue to a file came out unchanged ("Microsoft Print to PDF", a v4 driver). No receipt printer was available, so #58 stays open until a USB and a Bluetooth printer have been tried.

### Learned

- Newer "v4" printer drivers swallow `RAW` data without an error. They need the data type `XPS_PASS` ([Microsoft's guidance](https://learn.microsoft.com/en-us/windows/win32/printdocs/sending-data-directly-to-an-xps-printer)).

## 2026-12-22 · M5 built: medicine library, labels, support file

Branch `feature/M5-library-labels`. Covers #30–#34 and #65.

- **Library file (#30):** `library/build.py` makes and checks it, `license sign-library` signs it, the app verifies it before reading anything. One signed `.phlib` file instead of a file plus `.sig`, because Android's picker hands over a single file. The internet check is built, but hidden until there is an address to check.
- **Updates (#31):** the app remembers the last library value of every field, so it can tell an edited value from an untouched one. Untouched values follow the library; edited ones wait in the differences list. Medicines the library drops are listed, never deleted. Schema 3.
- **Adding from the library (#65):** search or scan, then only price and minimum stock. Quick add is still one tap away and is used directly when no library is loaded.
- **The library does not fill the stock list (D23).** The earlier rule "new medicines in the library are added" would have put thousands of unsold medicines in every search.
- **Labels (#32):** dose, times of day with pictures, food, days and note; a default per medicine, named templates, printed from a sale, a medicine or Settings.
- **Demo (#33):** starts over every time it is opened, and everything it prints is marked as a demo.
- **Support file (#34):** versions, sizes, counts and errors, shown in full before it is saved. Errors are logged by kind and place in the code only; their messages can hold customer names, so they are left out.
- **Checked:** 185 app tests, the Go and Python tests, and the real chain once by hand: sample CSV → build → sign with the dev key → load in the app's code → add all six medicines.

### Still to do

- The real list of medicines and prices (#51), and where updates are hosted.
- Not tried on a real device: choosing a `.phlib` file on Android and Windows, sharing the support file, and a label on a real thermal printer (#52).

## 2026-12-21 · M4 built: activation, key slots, backup and restore

Branch `feature/M4-security-backup`. Covers #24–#29.

- **Licensing tool in Go (#24)**
    - Chose Go over Dart for the tool: one static binary for staff machines, and the standard library has Ed25519 and X25519.
    - `keygen`, `issue` (with QR), `list`, `sign-library` and `recover`. Keys and the issue records stay in `~/.pharmacy-manager/`, never in the repo or CI.
    - The app and the tool share test vectors (`app/test/fixtures/licensing_vectors.json`), so activation codes and master slots match byte for byte.
    - Activation codes were about 400 characters at first; one-letter CBOR keys and binary IDs brought them to about 290.
- **Activation (#25):** device code and QR, paste the code, clear errors (another device, bad signature, not a code), Arabic/English switch, and "Try the demo".
- **Key slots and recovery (#27):** three slots in `keys.json` (D21, D22). Forgotten PIN: recovery request code → `license recover` → recovery key → new PIN and backup password → `PRAGMA rekey`.
- **Setup (#26):** new pharmacy or restore; pharmacy name, owner PIN, backup password written on paper, and the notice that a recovery key exists. A database from before M4 (the dev `dev-data.key`) keeps its data and gets a PIN.
- **Setup, second part (#26):** language, digits and theme on the first setup page; logo (shrunk to 384 px, stored as PNG in the settings table, printed on receipts); a recovery sheet to print, as an HTML file with a blank line for the password, never the password itself; and a printer test as the last step, which can be skipped. The name, logo and recovery sheet are also in Settings.
- **Backup and restore (#28):** password and master slots in the header; restore into a temporary database, migrate, swap, keep the old one aside; "Save a copy" (Save as / share); the 7-day reminder on Today; lock and restore from Settings; demo banner.
- **Power cut (#29):** a harness that kills the data layer during sales and checks the database after each kill; 10 rounds and 1,113 sales, nothing lost or broken. See [Power-cut test](../security/power-cut-test.md). The real plug-pull runs on the target hardware are still to do; #29 stays open.
- **Checked:**
    - 169 tests pass, including the gate widget test (activation, a code for another device, setup checks).
    - The start-up path ran on a copy of the real dev data: activation, then "protect your data" kept all 20 medicines; unlock with the new PIN, a backup, and `license recover --backup` on that backup all worked.
    - The Windows debug app showed the activation screen with the device code and QR. Typing the code into the real window could not be done from here (Flutter text fields do not take background input); worth one manual run.

### Learned

- Work started inside a widget test's fake clock (file reads, Argon2id, closing the database) never finishes on its own; run it with `runAsync`.
- Two screens asking for the device identity at once wrote `device.json` twice and failed on Windows; the vault now shares one read.
- The install ID is part of the device code, so a copied data folder with a different `device.json` needs its own activation code. That is intended.

### Still to do before release

- Replace the dev public keys in `app/lib/security/public_keys.dart` with production keys made on the owner's machine.
- Real plug-pull runs (#29), and one manual pass through activation and setup in the Windows and Android builds.
- Print the logo and test page on a real thermal printer (#52).
- ~~Scanning the activation code with the camera~~: done on 2026-12-22 on Android.

---

## 2026-12-21 · M3 finished: backup at close, pack-code layouts

- **Backup after closing the day (#22, part of #28)**
    - Closing the day now saves a backup file, `pharmacy-<YYYY-MM-DD>-<HHmm>.phbk`, in a `backups` folder next to the database. The last 14 are kept.
    - Settings has a Backups card with the latest backup and a "Back up now" button. The close message says whether the backup was saved.
    - A failed backup never undoes the close; the message says it failed.
    - The body is a `VACUUM INTO` snapshot. Under SQLCipher the snapshot is written encrypted with the same data key, so the database never touches the disk unencrypted. The file is checked with a SHA-256 checksum. See the format note in [Backup and transfer](../operations/backup-transfer.md).
    - Checked in the Windows debug build on the demo database: the file was written and the card showed it.
    - Left for #28 in M4: key slots in the header (with #27), copying off the device, the weekly reminder, and restore.
- **Pack codes (#64)**
    - The parser now also handles the EU FMD / Saudi SFDA order (serial, expiry, batch) when the scanner drops the separator, separators sent as `^]` or `␝`, and a leading FNC1.
    - It undoes a scanner typing with the Arabic (101) keyboard layout on, which turns letters into Arabic characters, and reads Arabic-Indic digits.
    - Tests use GS1's example GTIN and the published layouts. They are not scans of real packs yet: **check with a real scanner and real packs when possible**, especially the Arabic-layout mapping.
    - Known limit: a batch running straight into a serial with no separator stays one value.
- **Fixed in passing:** returning from editing a medicine or receiving stock from its detail screen threw "setState() callback argument returned a Future" (also on the expiry list). Found in the running app's log; a test now covers it.
- **Tests:** 151.

## 2026-12-20 · M2 merged, M3 built

### M2 · Sales counter ([#57](https://github.com/Mohmmad-ow/pharmacy-manager/pull/57), merged)

- Sell screen with search, keyboard-wedge barcodes, box/strip/unit lines, first-expiring batch first, alternatives when out of stock, discount, cash/account/card and the official-price warning.
- Receipts rendered as an image and sent as ESC/POS raster to a network printer; sales history, reprint and partial returns to cash or account.
- Dollar-rate repricing screen.
- Printer connections and quick medicine entry were decided as D17–D20 ([#66](https://github.com/Mohmmad-ow/pharmacy-manager/pull/66)).

### M3 · Suppliers, customers and daily close

Branch `feature/M3-suppliers-customers-close`. Covers #20–#23 and #62–#64. Schema version 2.

- **Suppliers (#20) and customers (#21)**
    - An Accounts screen with a tab for each: balance, last payment, search, and the total owed.
    - A statement per supplier or customer with a running balance: invoices, sales on account, returns and payments.
    - Payments in cash or by transfer go in a new `payments` table, each with one money movement.
    - Customers can have a credit limit. The counter asks before a sale on account would go over it.
    - A one-tap WhatsApp reminder with an Arabic message. Iraqi phone numbers are accepted as people write them (0770…, +964…, Arabic-Indic digits).
- **Expenses and daily close (#22)**
    - Expenses by kind, paid from the drawer or not.
    - Each day's totals are computed from that day's sales, return movements, payments and expenses:
        - sales by payment type
        - refunds, priced the way the return priced them
        - expected cash
        - cost of goods and profit
    - The close stores the counted cash and freezes the totals as JSON in `day_closes`, one per day and device.
    - An `afterClose` hook runs the automatic backup (added 2026-12-21).
- **Users and roles (#23)**
    - Off by default. Switching roles on asks for the owner's name and PIN.
    - The owner keeps the user ID `owner`, so older records stay theirs.
    - PINs are Argon2id hashes stored in PHC format with their own parameters.
    - Clerks can't change prices, open the rate screen, manage users or see profit.
    - A lock screen asks who is working at start-up and when switching user.
- **Quick add and barcodes (#62–#64)**
    - Quick add takes a name, pack price, pack size and an optional barcode. The medicine is marked `incomplete` until it has a scientific name, strength and form.
    - Quick add can also take the packs on hand, with their expiry, and the batch number and cost if known. They go in as one batch with an `adjust` movement, so the medicine sells at once. When the cost is unknown the pack price is used, so profit is never overstated.
    - A "Needs details" filter and a count on the new Today screen.
    - Incomplete medicines are never offered as alternatives.
    - An unknown barcode, at the counter or when receiving, offers to add a new medicine or to link the code to an existing one. Extra codes go in `medicine_barcodes`.
    - EAN-13 and GTIN-14 forms of the same code match.
    - The receive screen has a scan field. A GS1 DataMatrix fills the medicine, batch and expiry, also when the scanner drops the group separator.
- **Today screen:** today's sales, expected cash, profit (owner only), whether the day is closed, the needs-details count and what customers owe.
- **Tests:** 129, including a schema 1 → 2 migration test on an encrypted file.

### Learned

- **Refunds are not stored as amounts.** Cash refunds create only stock movements, so the close works them out again from each sale line's price and its share of the discount. The result matches what `returnLines` gave back.
- **Unlocking the owner.** Switching roles on in Settings must not lock the owner out right away. Only start-up and "switch user" show the lock screen.

---

## 2026-12-20 · M1, demo data and issue clean-up

### M1 · Catalogue and stock ([#56](https://github.com/Mohmmad-ow/pharmacy-manager/pull/56))

Branch `feature/M1-catalogue-stock`, built on top of the M0 branch. Covers issues #10–#13.

- **Medicines (#10)**
    - Add, edit and soft-delete medicines with up to three sale units (box, strip, unit), a category, a minimum stock level and flags (prescription, chronic, keep cold).
    - Search matches Arabic letter variants (أ/إ/آ/ا, ة/ه, ى/ي) and ignores harakat and tatweel, so "اموكسيل" finds "أموكسيل".
    - Filters for low, out of stock and expiring within 90 days, plus a category filter.
    - The detail screen has tabs for overview, batches (including finished ones) and units.
    - Price changes are written to the audit log.
- **Receiving stock (#11)**
    - One screen for a supplier invoice: supplier (new suppliers can be added on the spot), invoice number, date, and IQD or USD with the day's rate.
    - Each line has a quantity, bonus units, a unit cost, a batch number and an expiry date. The screen shows the real cost per unit after bonus units, plus the line and invoice totals.
    - Saving runs in one transaction: the invoice and its lines, then each batch is found or created (a top-up averages the cost), then purchase, bonus and supplier-balance movements.
- **Expiry list (#12)**
    - Windows for 30, 60 and 90 days, plus already expired, with the cost at risk.
    - Expired batches can be written off (an `expire` movement plus an audit entry). The list can be shared.
- **Reorder list (#13)**
    - Low and out-of-stock items, grouped by the supplier they last came from.
    - The suggested quantity fills up to twice the minimum, in whole boxes. Quantities can be edited.
    - Builds an Arabic or English message ready for WhatsApp.
- **App start-up**
    - The app now opens the encrypted database when it starts. For now the key is a dev-only file `dev-data.key` in the app's data folder, until key slots arrive with #27.
    - Every action is recorded as user `owner` until users and PINs arrive with #23.
- **Shell:** a sidebar with every planned section. Screens from later milestones show a placeholder.
- **Strings:** 148 Arabic/English strings.
- **Tests:** 56 tests at the time of the PR. They include an end-to-end test that adds a medicine, receives an invoice (2 boxes + 1 bonus at 4,800 IQD → 72 tablets at 133 IQD each) and checks the stock, expiry and low-stock badge.

### Demo data

- `app/lib/data/dev/demo_seed.dart` fills an empty database with 20 common medicines, 3 suppliers and 5 invoices.
- The data covers every state the M1 screens show: low and out of stock, expiring in 30, 60 and 90 days, already expired, bonus units and a USD invoice.
- Dates are counted from today, so the lists stay meaningful whenever it is run.
- It runs only in a debug build started with the seed flag, and it does nothing if the database already has data:

```powershell
flutter run -d windows --dart-define=SEED_DEMO=true
```

### GitHub

- Closed #2–#6, #8–#13 as built. M0 and M1 are still in review, so their code is not on `main` yet.
- #7 (theme) stays open. Still to do there: ~~bundling an Arabic font~~ (done on 2026-12-26), a setting to switch between Arabic-Indic and Western digits, and digits on receipts and labels.
- Auto-fix is on for #55 and #56: CI failures, merge conflicts and review comments are picked up and fixed.

### Learned

- **Drift in widget tests.** Close the database only after the widget tree is unmounted, and do it inside `tester.runAsync`. Closing it under the test's fake clock never finishes and the test hangs.
- **Finding text in tests.** Names drawn as rich text need `find.textContaining(..., findRichText: true)`.
- **Dialogs with text fields.** A dialog that owns a `TextEditingController` must be its own `StatefulWidget`. Otherwise the controller is used after it is disposed, which showed up as a huge layout overflow.
- **Navigation.** `NavigationDrawer` labels overflowed with the test font, so the shell uses a plain `ListTile` sidebar instead. It stays open at 900 px and wider and becomes a drawer below that.
- **Base units are free text.** The pharmacist types them, so they should be Arabic (حبة، كبسولة، قنينة). The first demo data used English codes, and they showed up untranslated.

### Noticed, not fixed yet

- Counts don't use Arabic plural forms ("٣ علبة" should be "٣ علب").
- Expired stock counts in a medicine's total until it is written off, so the nearest expiry can read "expired 15 days ago" even when a newer batch is in stock.

---

## 2026-12-19 · Docs, GitHub, design and M0

### Docs

- Wrote the docs site: product decisions, features by version, architecture and data model, sync-ready rules, security, operations, the build plan and the cloud plan.
- Published to GitHub Pages with Zensical.

### GitHub setup

- Created the **Pharmacy Manager** project board.
- Created 11 milestones: M0–M6, v1.x, v2.0 · Several devices, Cloud edition and Design.
- Created issues #2–#53, one per task in the build plan, plus open questions: product name, pricing, medicine-name source, printers, Gudea.

### Design prototype ([#54](https://github.com/Mohmmad-ow/pharmacy-manager/pull/54), merged)

- An interactive HTML prototype in `design/`, in Arabic (RTL) and English.
- The theme can be changed: light/dark, accent colour, corner radius, density and large text.
- It covers every main screen and is the visual reference for the Flutter app. Its tokens (`design/css/tokens.css`) became the app's theme.

### M0 · Foundations ([#55](https://github.com/Mohmmad-ow/pharmacy-manager/pull/55))

- **App and layers:** a Flutter app in `app/` for Android and Windows, in three layers. `domain` is pure Dart rules, `data` is Drift + SQLCipher, and `ui` holds the screens.
- **Value types:** ULIDs as IDs; money in whole dinars (`Iqd`) or US cents, never floats; stock counted in base units with box/strip conversion.
- **Database:**
    - Every table has the sync-ready columns.
    - Stock and balances only change through the append-only `movements` table, read through balance views.
    - The audit log can only be added to, never edited.
- **Encryption and safety:** the database is encrypted with SQLCipher. Opening it refuses a wrong key, and it uses WAL, `synchronous = FULL` and an integrity check on every open.
- **Look and language:** Arabic RTL by default, with English, Arabic-Indic digits, light/dark and large text.
- **CI:** checks that generated code is up to date, then runs format, analyze and tests, then builds Windows and Android.

### Learned

- **Material is a separate package.** In Flutter 3.50, Material lives in `material_ui`. Take the localisation delegates from there: the copies in `flutter_localizations` are deprecated and don't cover Cupertino in Arabic.
- **SQLCipher setup.** With `sqlite3` 3.x, `sqlcipher_flutter_libs` is obsolete. SQLCipher is chosen with `hooks.user_defines.sqlite3.source: sqlcipher` in `pubspec.yaml`, and a test checks that `PRAGMA cipher_version` is present.
- **Windows builds need Developer Mode.** Plugins use symlinks.
- **Line endings.** `app/.gitattributes` forces LF so the generated-code check gives the same result on Windows and in CI.
