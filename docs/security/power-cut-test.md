# Power-cut test

Power cuts are common in Iraqi pharmacies. A sale that the app says is done must still be there after the power comes back, and the database must never be left half-written. This page describes how that is tested (issue #29).

## What protects the data

- The database runs in WAL mode with `PRAGMA synchronous = FULL`: a commit returns only after it is on disk.
- A sale is one transaction: the sale, its lines and its stock movements are written together or not at all.
- The integrity check runs on every start (D14).
- Backups are written as `.part` files and renamed only when complete. `keys.json` is written the same way.

## Automated harness

`app/tool/power_cut/` runs the data layer in a separate process, makes one-tablet sales in a loop on an encrypted database, and kills the process at a random moment. After each kill it opens the database again and checks:

- `PRAGMA integrity_check` is `ok` and `PRAGMA foreign_key_check` finds nothing;
- no sale without lines, no sale line without its stock movement, no movement for a missing sale line;
- no receipt number used twice and no gap in the movement sequence;
- every sale the worker saw committed (it logs each receipt number after the commit returns) is in the database.

Run it from `app/`:

```powershell
dart run tool/power_cut/run.dart 20
```

The kill is a hard process kill (`taskkill /F` on Windows), so the app gets no chance to finish anything. It does not drop the operating system's write cache, which a real power cut does. The manual test below covers that.

It is not part of the normal test run or CI: each round starts a Flutter test process, so 20 rounds take several minutes.

### Results

| Date | Machine | Rounds | Result |
| --- | --- | --- | --- |
| 2026-12-21 | Windows 11 dev laptop | 3 | All whole. In one round the kill landed between a commit and its log line: one more sale stored than logged, which is allowed |
| 2026-12-21 | Windows 11 dev laptop | 10 | All whole; 1,113 sales by the end, none lost |

## Manual test on real hardware

Still to do: it needs the target tablet and a Windows PC that can lose power. Keep issue #29 open until it is done.

1. Install a release build, activate it, and load the demo data or a copy of a real pharmacy's data.
2. Start making sales quickly (scanner or keyboard), one after another.
3. Pull the plug (Windows desktop) or hold the power button for a hard power-off (tablet; or let the battery run flat with the charger out) in the middle of a sale. Note the last receipt number shown as done.
4. Power on, open the app and unlock it.
5. Check: the app opens without an integrity error; the last receipt noted in step 3 is in the sales list; today's totals match the receipts; stock of the sold medicine went down once per sale.
6. Repeat 20 times on each device, at different moments (during the scan, while saving, while printing, during the daily close and its backup).

Record each run in the table above. Any failure is a release blocker.
