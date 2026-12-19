# Cloud edition plan

The cloud edition keeps the offline app exactly as it is and adds a server that each pharmacy's devices sync to when internet is available. The pharmacy still sells with no connection; the cloud adds off-site backup, several branches, and an owner view from anywhere.

This is a plan only. Nothing here is built until the offline edition is in use.

## What the cloud edition adds

| Capability | Who wants it |
| --- | --- |
| Automatic off-site backup | Every pharmacy; no more lost USB sticks |
| Several branches seeing one stock and price list | Owners with two or more pharmacies |
| Owner dashboard on the phone (sales, stock, debts) | Owners who are not at the counter |
| Central price-list updates pushed to all branches | Chains and groups |
| Easier support: Mohammed sees logs and versions remotely | Mohammed |

## What stays the same

- Selling, printing and stock work with no internet, exactly as in the offline edition.
- The data model, IDs and [sync-ready rules](../architecture/sync-ready.md) do not change.
- The pharmacy keeps a full local copy; the server is a participant, not the master.

## Architecture

```mermaid
flowchart LR
    subgraph Pharmacy["Pharmacy (works offline)"]
        T1["Tablet<br/>SQLite + movements"]
        T2["Counter PC<br/>SQLite + movements"]
    end
    subgraph Cloud["Cloud"]
        API["Go sync API<br/>chi · JWT"]
        PG[("PostgreSQL<br/>per-pharmacy rows")]
        OBJ[("Object storage<br/>backup files")]
        WEB["Owner dashboard"]
    end
    T1 <-->|"sync when online"| API
    T2 <-->|"sync when online"| API
    API --> PG
    API --> OBJ
    WEB --> API
```

| Part | Choice | Notes |
| --- | --- | --- |
| Sync API | Go (chi), reusing the existing JWT/JWKS auth service pattern | One endpoint pair: push changes, pull changes |
| Database | PostgreSQL, same tables and column names as the device | `pharmacy_id` on every row becomes the tenant key with row-level security |
| Backups | Encrypted `.phbk` files in object storage | Server never needs the data key to store them |
| Dashboard | Web app, read-only at first | Uses the same API |

## Sync protocol (summary)

1. The device sends its last known server cursor and its unsent changes: movements after its last pushed `device_seq`, and records with `version` higher than last pushed.
2. The server stores movements as they are (append-only) and merges records by "latest change wins", logging the loser.
3. The server returns everything newer than the device's cursor from other devices of the same pharmacy, and a new cursor.
4. The device applies them the same way. A failed sync changes nothing and is retried later.

This is the same exchange as the [device-to-device sync](../architecture/sync-ready.md#how-syncing-will-work-later), so version 2 and the cloud edition share one sync engine.

## Encryption in the cloud edition

Two options, to decide later:

| Option | Server can read data? | Enables |
| --- | --- | --- |
| A. Server stores encrypted backups only, syncs nothing readable | No | Off-site backup only |
| B. Server stores data readable to the service, protected by TLS, database encryption and access control | Yes | Dashboard, multi-branch, central prices |

Option B is needed for the dashboard and branches. Pharmacies would choose it explicitly, and the sales agreement would say so.

## Steps

### Phase 0 · Prepare inside the offline app (during version 1)

- [ ] Follow every [sync-ready rule](../architecture/sync-ready.md) from the first table
- [ ] Keep all database access behind repository interfaces
- [ ] Put `pharmacy_id` on every row and `device_seq` on movements
- [ ] Keep a `sync_state` table (empty in the offline edition) for cursors
- [ ] Keep the activation payload's `edition` field so a device can be upgraded to `cloud` with a new code

### Phase 1 · Sync engine (shared with version 2)

- [ ] Change-set format: movements plus record changes, versioned
- [ ] Apply logic with tests for duplicates, reordering and conflicts
- [ ] Device-to-device transport over local Wi-Fi (version 2)

### Phase 2 · Server

- [ ] Go API: auth (device tokens issued at activation), push, pull
- [ ] PostgreSQL schema generated from the same table definitions; row-level security on `pharmacy_id`
- [ ] Backup upload and download to object storage
- [ ] Load test with simulated pharmacies syncing after a day offline

### Phase 3 · Cloud adapter in the app

- [ ] Sync adapter behind the repository interfaces; sync status indicator
- [ ] Retry with backoff; sync only on Wi-Fi option; data-usage counter
- [ ] Upgrade path: an offline pharmacy enters a `cloud` activation code, the device uploads its full history once

### Phase 4 · Owner dashboard

- [ ] Read-only web dashboard: today's sales, stock alerts, supplier and customer balances
- [ ] Branch comparison for owners with several pharmacies

### Phase 5 · Pilot

- [ ] One owner with two branches for four weeks
- [ ] Measure sync failures, data usage and conflicts

## Branching

Cloud work happens on a long-running `cloud/main` branch. Shared code (sync engine, repository interfaces, schema) is merged to `main` first and pulled into `cloud/main`, so the offline edition never carries cloud-only code.

## Costs to plan for

Server hosting, PostgreSQL, object storage and domain, priced per pharmacy per month; decided together with the [yearly plan](../product/decisions.md) pricing.
