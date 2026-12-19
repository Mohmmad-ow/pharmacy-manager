# Printing

The app prints two things: sale receipts and medicine instruction labels. Both are rendered as images inside the app and sent to the printer as raster graphics, because Arabic letter shaping in thermal printers' built-in fonts is unreliable.

## Printers

| Type | Width | Use |
| --- | --- | --- |
| Thermal receipt printer | 58 mm (384 dots) or 80 mm (576 dots) | Receipts and instruction slips |
| Sticker label printer (version 1.x) | Common label sizes | Instruction stickers on boxes |

Connection: Bluetooth on Android, USB or network on Windows. Printing always happens **after** a sale is saved, so a jammed printer never loses a sale.

## Receipt

Pharmacy name and logo, receipt number, date and time (Baghdad), clerk, lines (medicine, unit, quantity, price), total, discount, payment method, balance for sales on account, and a footer note set by the owner.

## Instruction labels

The pharmacist fills a template; the app never suggests doses.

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
