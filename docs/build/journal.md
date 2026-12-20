# Journal

A running log of what was built, what was decided along the way and what was learned. Newest entries first. The plan itself is in [Build plan](plan.md); this page records what actually happened.

## Where things stand

| Milestone | State | Pull request |
| --- | --- | --- |
| Docs and GitHub setup | Done | Merged to `main` |
| Design prototype | Done | [#54](https://github.com/Mohmmad-ow/pharmacy-manager/pull/54), merged |
| M0 · Foundations | Built, in review | [#55](https://github.com/Mohmmad-ow/pharmacy-manager/pull/55) |
| M1 · Catalogue & stock | Built, in review | [#56](https://github.com/Mohmmad-ow/pharmacy-manager/pull/56), stacked on #55 |
| M2 · Sales counter | Next | – |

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
- #7 (theme) stays open. Still to do there: bundling an Arabic font, a setting to switch between Arabic-Indic and Western digits, and digits on receipts and labels.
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
