# Sync-ready rules

The offline edition never syncs, but it is built as if it might. Following these rules in version 1 is what makes the [several-device version](../product/features.md#version-20-several-devices-no-server) and the [cloud edition](../cloud/plan.md) an addition rather than a rewrite.

## The rules

1. **IDs are made on the device.** ULIDs, never auto-increment. Two devices can create records at the same time without clashing.
2. **Every row knows its pharmacy and device.** `pharmacy_id` and `device_id` on every table.
3. **Stock and money only change by adding movements.** No `UPDATE stock SET qty = …`. Movements from two devices merge by simply adding them together.
4. **Each device numbers its movements.** `device_seq` increases by one. A peer or a server asks "give me everything from device X after number N".
5. **Editable records merge by "latest change wins".** Medicines, prices, customers and suppliers carry `version` and `updated_at`; the higher version wins, ties go to the later timestamp, and the losing value goes to the audit log.
6. **Nothing is hard-deleted.** `deleted_at` lets a deletion travel to other devices.
7. **Screens never call SQLite.** Everything goes through repository interfaces, so a sync adapter can be slotted in.
8. **Receipt numbers are per device.** `receipt_no` includes a short device prefix so two counters never print the same number.
9. **Times are UTC in storage**, shown in Baghdad time (UTC+3) on screen and on paper.

## How syncing will work later

```mermaid
sequenceDiagram
    participant A as Device A
    participant B as Device B
    A->>B: My latest seq per device: {A: 120, B: 88}
    B->>A: Movements and record changes you are missing
    A->>A: Apply: add movements, merge records by version
    A->>B: Movements and record changes B is missing
    B->>B: Apply the same way
```

The same exchange works with a server in the middle: the server is just another participant that never sells anything. See [Cloud edition plan](../cloud/plan.md).

## Checklist for every new table

- [ ] `id` is a ULID string
- [ ] `pharmacy_id`, `device_id`, `created_at`, `updated_at`
- [ ] `version` if the record can be edited
- [ ] `deleted_at` instead of real deletes
- [ ] Quantities and money as integers
- [ ] If it changes stock or money, it writes `movements` instead of a total
