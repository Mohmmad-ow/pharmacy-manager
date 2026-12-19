# Design prototype

A clickable prototype of every Pharmacy Manager 1.0 screen, in Arabic (right to left) and English, with a theme you can change. It is plain HTML, CSS and JavaScript with no build step, and is used to agree on layout and flows before they are built in Flutter. Tracked in issue #1.

## Run it

```bash
python -m http.server 8765 --directory design
# open http://localhost:8765
```

Or open `design/index.html` directly in a browser. Fonts come from Google Fonts; without internet it falls back to system fonts.

## What to try

| Where | What it shows |
| --- | --- |
| Palette button in the top bar | Language, digits (٠١٢٣ / 0123), light, dark or system theme, accent colour (presets or any colour), corner radius, spacing density, text size, and a list for jumping to any screen |
| `EN` / `ع` button | Switches language and direction instantly |
| Sales counter (`F2`) | Search in Arabic or English (letter variants such as ا/أ/إ match), category chips, box/strip/unit, batch picker, alternatives when out of stock, price above the official price warning, discount, cash with change, sale on account with credit limit warning, receipt preview. `Enter` adds the first result; `F9` confirms |
| Activation | Device code with QR; any 16+ character code activates, `0000…` shows the error state; demo mode |
| Setup wizard | New or restore, pharmacy details, PIN keypad with confirmation, backup password and recovery sheet, printer pairing, preferences |
| Sign in | User picker and PIN. The prototype PIN is `1234` |
| Receive stock | Supplier invoice with bonus units, real cost per unit, IQD or USD at a rate, live totals and supplier balance |
| Daily close | Banknote counter, expected cash, difference, expenses, close with automatic backup |
| Labels | Template editor with live label preview, times-of-day icons, large print |
| Others | Expiry, reorder (WhatsApp message), prices and dollar rate, suppliers, customers, library differences, backup and restore, users and roles, audit log, settings |

Settings are saved in the browser's `localStorage`. **Reset prototype** in the theme panel clears them.

## Files

| File | Holds |
| --- | --- |
| `css/tokens.css` | Design tokens: colours, spacing, radius, type, light and dark. Flutter's `ThemeData` should mirror these |
| `css/app.css` | Components and layouts, written with logical properties so one stylesheet serves both directions |
| `js/i18n.js` | Every string as `[English, Arabic]` |
| `js/data.js` | Made-up demo pharmacy: medicines, batches, suppliers, customers, sales |
| `js/core.js` | State, theme, formatting (money, dates, digits), router, modals, drawers, toasts |
| `js/shell.js` | Sidebar, top bar, theme panel, shared UI pieces |
| `js/screens/*.js` | One file per area: onboarding, sales, stock, accounts, admin |

## Design decisions carried into the app

- Arabic and right to left are the default; English is a full second language, not a fallback.
- Money is whole dinars everywhere; dollar amounts only appear on purchase invoices and the rate screen.
- Medicine names and strengths stay in Latin script inside Arabic text, isolated so "500 mg" never flips.
- Receipts and labels are previewed as the paper they print on (58 mm or 80 mm).
- Every destructive action asks first and says what will be recorded in the audit log.
- The counter is usable with a keyboard and barcode scanner alone.
