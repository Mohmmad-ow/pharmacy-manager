# Versions and releases

The app uses semantic versioning: `MAJOR.MINOR.PATCH`. Three other version numbers travel with each release and must be written in its notes.

| Number | Meaning | Example |
| --- | --- | --- |
| App version | Semantic version of the app | `1.2.0` |
| Schema version | Drift database schema; increases with every migration | `7` |
| Backup format | Version of the `.phbk` file layout | `1` |
| Library format | Version of the medicine library file layout | `1` |

## Version rules

- **MAJOR**: a new edition capability or a change that needs every pharmacy to reactivate or migrate by hand (version 2.0 adds several devices).
- **MINOR**: new features, new schema migrations that run automatically.
- **PATCH**: fixes only, no schema change.
- A release can always restore backups made by any earlier release.

## Planned releases

| Version | Contents | Milestone |
| --- | --- | --- |
| 0.1 | Foundations, catalogue and stock | M0–M1 |
| 0.2 | Sales counter and receipts | M2 |
| 0.3 | Suppliers, customers, daily close | M3 |
| 0.4 | Activation, encryption, backup | M4 |
| 0.5 | Library, labels, demo mode | M5 |
| 1.0 | Pilot fixes, Arabic user guide | M6 |
| 1.x | Excel price-list import, refill reminders, sticker printers | |
| 2.0 | Several devices, no server | |
| Cloud | Separate track; see [Cloud edition plan](../cloud/plan.md) | |

## Release checklist

- [ ] Version, schema, backup and library format numbers updated
- [ ] Migration tested from every earlier schema
- [ ] Restore tested from a backup of the previous release
- [ ] Release build signed with production keys (Android keystore, Windows code signing when available)
- [ ] Release notes in Arabic and English
- [ ] Tag `v<version>` on `main`

## Release notes template

```markdown
## 1.0.0 — YYYY-MM-DD
Schema 6 · Backup format 1 · Library format 1

### New
- …

### Fixed
- …

### Upgrade notes
- …
```
