# Pharmacy Manager

Pharmacy Manager is an offline-first point-of-sale and stock app for independent pharmacies in Iraq. It runs on a cheap Android tablet or a Windows PC, keeps working through power and internet cuts, and needs nothing after installation and activation.

!!! info "Working name"
    "Pharmacy Manager" is a working name. The product name, logo and Arabic name are still to be chosen.

## What it does

- Sells by box, strip or unit, in cash or on a customer's account, and prints Arabic receipts.
- Tracks stock by batch, so every box has a supplier, a batch number, an expiry date and a real cost.
- Follows price changes when the dollar rate or the official price moves.
- Keeps balances with suppliers (مذاخر) and with customers who buy on account.
- Prints usage instructions for each medicine from simple templates.
- Backs up to a single file that restores everything on a new or wiped device.

## Editions

| Edition | Status | Where the data lives |
| --- | --- | --- |
| **Offline** | Version 1, the main edition | Only on the pharmacy's device |
| **Offline, several devices** | Planned | On each device, swapped directly over local Wi-Fi with no server |
| **Cloud** | Planned, see [Cloud edition plan](cloud/plan.md) | On the devices and on a central server |

The offline edition is designed from day one so the other two can be added without migrating or rewriting data. The rules that make this possible are in [Sync-ready rules](architecture/sync-ready.md).

## How these docs are organised

| Section | Read it for |
| --- | --- |
| [دليل المستخدم](guide/index.md) | The user guide for pharmacy staff, in Arabic |
| [Product](product/decisions.md) | What has been decided and which features ship in which version |
| [Architecture](architecture/overview.md) | Layers, the data model and the rules every table follows |
| [Security](security/licensing.md) | Activation lock, encryption and the master key; [power-cut test](security/power-cut-test.md) |
| [Operations](operations/backup-transfer.md) | Backup, device transfer, the medicine library and printing |
| [Building](build/setup.md) | Setting up a development machine, the build plan, release versions and the [journal](build/journal.md) of what has been built |
| [Cloud edition plan](cloud/plan.md) | The steps to a cloud-backed edition |

## Working on the docs

```bash
pip install zensical
zensical serve   # live preview at http://localhost:8000
zensical build   # static site in site/
```

Pushing to `main` publishes the site to GitHub Pages through `.github/workflows/docs.yml`.
