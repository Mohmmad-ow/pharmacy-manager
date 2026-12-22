# Printing

The app prints two things: sale receipts and medicine instruction labels. Both are rendered as images inside the app and sent to the printer as raster graphics, because Arabic letter shaping in thermal printers' built-in fonts is unreliable.

## Printers

| Type | Width | Use |
| --- | --- | --- |
| Thermal receipt printer | 58 mm (384 dots) or 80 mm (576 dots) | Receipts and instruction slips |
| Sticker label printer (version 1.x) | Common label sizes | Instruction stickers on boxes |

Printing always happens **after** a sale is saved, so a jammed printer never loses a sale.

## Connections

The receipt is drawn once and turned into one ESC/POS byte stream (`GS v 0` raster). Only the way those bytes reach the printer changes (D17).

| Connection | Windows | Android | Status |
| --- | --- | --- | --- |
| Network (Wi-Fi or cable), port 9100 | Raw TCP socket | Raw TCP socket | Done in M2 |
| USB | Windows print queue, bytes sent untouched | USB host; Android asks once per printer | Windows: done, to try on real printers (#58). Android: planned (#61) |
| Bluetooth | Paired printers appear in the Windows print queue, so the same path covers them | Bluetooth Classic (SPP); needs the Bluetooth permission on Android 12+ | Windows: done, to try on real printers (#58). Android: planned (#59) |
| Anything else (A4 printers) | System print dialog, no cut | System print dialog | Last resort |

Notes:

- **Discovery, not typing.** Setup lists installed Windows printers, paired Bluetooth devices and attached USB printers, then offers a test page.
- **Small buffers.** Cheap 58 mm Bluetooth printers drop data if it arrives too fast; send in small chunks with short pauses, and reconnect if the printer went to sleep.
- **Per device.** The printer choice lives in `printer.json` beside the database, never in the database itself (D18). A choice saved by an older version is moved there on the first start, and restoring an old backup drops the printer it carries.
- **Windows drivers.** Most drivers take the data type `RAW`. XPS-based ones (all "v4" drivers) run `RAW` through their own converter and print nothing, so the app asks the driver and uses `XPS_PASS` for those.
- **Accepted is not printed.** Windows queues a job even when the printer is off. The app does not send to a printer that Windows reports as off, out of paper or open, and it watches the job for up to 6 seconds. A job in trouble is taken out of the queue, so old receipts do not all come out later.
- **Labels later.** Sticker printers (F23) reuse the same connections with a different command language (TSPL or ZPL).

## Receipt

Pharmacy name and logo, receipt number, date and time (Baghdad), clerk, lines (medicine, unit, quantity, price), total, discount, payment method, balance for sales on account, and a footer note set by the owner.

## Instruction labels

The pharmacist fills a template; the app never suggests doses. The built-in quick templates only set how often and when, never how much.

Open it from a sale (also when reprinting its receipt), from a medicine, or on its own from Settings. A label can be saved as the default for its medicine, or as a named template. The patient name is printed but never stored.

| Field | Example |
| --- | --- |
| Patient name | (optional) |
| Medicine | Amoxicillin 500 mg |
| Dose | حبة واحدة |
| Times of day | Morning, noon, night (shown as icons) |
| Food | قبل الأكل / بعد الأكل / مع الأكل |
| Duration | 7 أيام |
| Note | Free text |

```text
┌──────────────────────────────┐
│        صيدلية النور          │
│  أحمد علي                    │
│  Amoxicillin 500 mg          │
│  حبة واحدة                   │
│   ☀︎ صباحاً   ☼ ظهراً   ☾ ليلاً  │
│   ✔        ✘         ✔      │
│  بعد الأكل · لمدة 7 أيام      │
└──────────────────────────────┘
```

- **Icons for times of day** help patients who don't read well.
- **Default instructions per medicine** are saved once and filled in with one tap; the pharmacist can change them for each sale.
- **Quick templates** for common patterns (once a day, twice a day after food, three times a day).
- Large Arabic text; a font that prints clearly at 203 dpi.
