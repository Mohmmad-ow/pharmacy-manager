# Architecture overview

The app is one Flutter codebase for Android and Windows, with all data in a local encrypted SQLite database. Business logic never talks to SQLite directly; it goes through repository interfaces, so a sync engine or a cloud backend can be added later without touching screens or rules.

## Layers

```mermaid
flowchart TB
    UI["UI layer<br/>Flutter screens, RTL Arabic"] --> APP["Application layer<br/>use cases: sell, receive stock, close day"]
    APP --> DOM["Domain layer<br/>entities, pricing rules, stock rules"]
    APP --> REPO["Repository interfaces"]
    REPO --> LOCAL["Local adapter<br/>Drift + SQLCipher"]
    REPO -.later.-> PEER["Peer sync adapter<br/>version 2"]
    REPO -.later.-> CLOUD["Cloud sync adapter<br/>cloud edition"]
    APP --> SVC["Services<br/>printing, backup, licensing, library"]
```

| Layer | Responsibility | Must not |
| --- | --- | --- |
| UI | Screens, input, RTL layout, large-text mode | Contain business rules or SQL |
| Application | One class per use case (`SellItems`, `ReceivePurchase`, `CloseDay`, `RestoreBackup`) | Know which database or sync method is used |
| Domain | Entities, value objects (`Money`, `Quantity`), pricing and stock rules | Import Flutter or database packages |
| Repositories | Interfaces for reading and writing each aggregate | Leak SQLite types to callers |
| Adapters | SQLite today; peer and cloud sync later | Be called from UI directly |
| Services | Printing, backup, licensing, library updates | Hold state that is not in the database |

## Technology choices

| Concern | Choice | Why |
| --- | --- | --- |
| UI and app | Flutter (stable channel) | One codebase for Android tablets and Windows PCs |
| Database | SQLite through Drift, encrypted with SQLCipher | Typed queries, migrations, works fully offline |
| IDs | ULID strings | Unique across devices without coordination; sortable by time |
| Signatures | Ed25519 | Small keys and signatures for activation codes and library files |
| Key wrapping | X25519 sealed box for the master copy; Argon2id + AES-GCM for the owner copy | See [Encryption](../security/encryption.md) |
| Printing | Render receipt and label to an image, send as ESC/POS raster | Arabic shaping is unreliable in printer fonts |
| Camera scanning | `flutter_zxing` (zxing-cpp) on Android | Reads barcodes, GS1 DataMatrix and QR on the device, with no Google service (D24) |
| Cloud backend (later) | Go API with PostgreSQL | Matches the existing Go stack; see [Cloud plan](../cloud/plan.md) |

Package names and versions are pinned in `pubspec.yaml` once the app code starts; this page records the decisions, not the versions.

## Repository layout (planned)

```text
pharmacy-manager/
├── app/                  # Flutter app
│   ├── lib/
│   │   ├── ui/           # screens and widgets
│   │   ├── application/  # use cases
│   │   ├── domain/       # entities and rules, pure Dart
│   │   ├── data/         # repositories, Drift tables, migrations
│   │   └── services/     # printing, backup, licensing, library
│   └── test/
├── tools/
│   └── licensing/        # activation-code and library-signing tool (Go)
├── library/              # medicine library sources and build scripts
├── docs/                 # this documentation (Zensical)
└── zensical.toml
```

## Key flows

### A sale

1. The clerk searches and adds lines; each line picks a unit (box, strip, unit).
2. Stock is taken from the batch that expires first, unless the pharmacist picks another.
3. On confirm, one transaction writes the `sales` row, its `sale_lines`, and one `movements` row per batch touched, then commits.
4. The receipt is rendered and printed after the commit, so a printer failure never loses a sale.

### Receiving stock

1. A purchase is entered with supplier, currency and the exchange rate used.
2. Each line creates or tops up a batch and writes a stock movement; bonus units are added to quantity but not to cost.
3. The supplier's balance grows by the invoice total through a money movement.

### Daily close

1. Totals are computed from the day's movements.
2. The owner enters counted cash; the difference is recorded.
3. A backup file is written automatically. See [Backup and transfer](../operations/backup-transfer.md).
