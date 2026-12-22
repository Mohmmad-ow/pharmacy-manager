# Build plan

Version 1.0 is built in seven milestones. Each ends with something a pharmacist can try; nothing moves on until the previous milestone runs on a real tablet with a real printer.

```mermaid
flowchart LR
    M0["M0<br/>Foundations"] --> M1["M1<br/>Catalogue & stock"]
    M1 --> M2["M2<br/>Sales counter"]
    M2 --> M3["M3<br/>Suppliers, customers, close"]
    M3 --> M4["M4<br/>Security & backup"]
    M4 --> M5["M5<br/>Library & labels"]
    M5 --> M6["M6<br/>Pilot & 1.0"]
```

## M0 · Foundations

- [ ] Flutter project with the [layer structure](../architecture/overview.md#repository-layout-planned)
- [ ] Drift database with SQLCipher, ULID helper, `Money` and `Quantity` value objects
- [ ] `movements` table and balance views, with tests that sums are always correct
- [ ] Arabic RTL theme, large-text mode, digit style setting (F19)
- [ ] Audit log writer (F17)
- [ ] Docs site published

**Done when:** the empty app runs on a tablet and on Windows, and every table follows the [sync-ready checklist](../architecture/sync-ready.md#checklist-for-every-new-table).

## M1 · Catalogue and stock

- [ ] Medicines, units and batches screens (F06)
- [ ] Receive a purchase with bonus units; real cost per unit
- [ ] Expiry list (F07) and reorder list (F08)

**Done when:** a purchase invoice entered on the tablet shows correct stock and expiry per batch.

## M2 · Sales counter

- [ ] Search by trade name, scientific name, barcode (camera and USB scanner)
- [ ] Sell by box, strip or unit; first-expiring batch first (F03)
- [ ] Alternatives when out of stock (F04)
- [ ] Pricing: official price warning, exchange-rate repricing screen (F05)
- [ ] Receipt rendering and Bluetooth printing (F15)
- [ ] Returns

**Done when:** 50 test sales in a row print correctly and stock matches by hand count.

## M3 · Suppliers, customers and daily close

- [ ] Supplier balances and payments (F09)
- [ ] Customer accounts and WhatsApp reminders (F10)
- [ ] Expenses and daily close (F11)
- [ ] Users and optional roles (F12)

## M4 · Security and backup

- [x] Licensing tool: key generation, `issue`, `list` (F01)
- [x] Activation screen and setup wizard (F01, F02)
- [x] Key slots and recovery through the tool ([Encryption](../security/encryption.md))
- [x] Backup, automatic backup at close, restore with migration (F16)
- [ ] Power-cut test: pull the plug during sales 20 times, data intact every time. The automated kill harness passes; the real plug-pull runs on the target hardware are still to do ([Power-cut test](../security/power-cut-test.md))

## M5 · Library, labels and demo

- [x] Library file format, signing, load from file and from the internet (F13); the internet address and the real data wait for #51
- [x] Differences list for library updates
- [x] Instruction templates and label printing (F14)
- [x] Demo mode with made-up data (F18)
- [x] Support file export (F20)

## M6 · Pilot and 1.0

- [ ] Install in 2–3 pharmacies for four weeks, visit weekly
- [ ] Fix what they hit; adjust screens to how they actually work
- [ ] Release 1.0 with release notes and the user guide in Arabic

## Testing approach

| Level | What |
| --- | --- |
| Unit | Domain rules: pricing, unit conversion, batch picking, balances from movements |
| Database | Migrations from every released schema; restore of every released backup format |
| Device | Real tablet, real printer, power-cut test, low-storage test |
| Pilot | Real pharmacies with their real stock |
