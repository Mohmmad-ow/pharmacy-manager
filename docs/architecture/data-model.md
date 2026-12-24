# Data model

All data lives in one encrypted SQLite database. Stock and money are never stored as editable totals: every change is a row in `movements`, and quantities and balances are sums of those rows. This keeps an exact history, makes the audit log cheap, and lets several devices or a server merge data later without conflicts.

## Conventions

Every table follows these rules. They are what makes the [sync-ready rules](sync-ready.md) and the [cloud edition](../cloud/plan.md) possible.

| Rule | Detail |
| --- | --- |
| Primary keys | `id TEXT` holding a ULID, generated on the device. Never auto-increment integers. |
| Ownership | Every row has `pharmacy_id TEXT`, even though the offline edition holds one pharmacy. |
| Origin | Every row has `device_id TEXT` for the device that created it. |
| Timestamps | `created_at` and `updated_at` as UTC milliseconds (`INTEGER`). |
| Deletes | Soft delete with `deleted_at INTEGER NULL`. Rows are never removed, so a deletion can travel to other devices. |
| Versions | Editable records carry `version INTEGER` (a counter raised on each edit) for "latest change wins" merging. |
| Money | Whole Iraqi dinars as `INTEGER` (`*_iqd`). US dollars as cents (`*_usd_cents`). No floating point. |
| Exchange rate | `iqd_per_usd_x100 INTEGER` (1,310.50 IQD per USD is stored as 131050). |
| Quantities | Always in the medicine's **base unit** (for example tablets) as `INTEGER`. Units convert at the edge. |

## Entity diagram

```mermaid
erDiagram
    MEDICINES ||--o{ UNITS : "sold in"
    MEDICINES ||--o{ BATCHES : "stocked as"
    SUPPLIERS ||--o{ PURCHASES : issues
    PURCHASES ||--o{ PURCHASE_LINES : contains
    PURCHASE_LINES ||--|| BATCHES : creates
    CUSTOMERS ||--o{ SALES : "buys on"
    SALES ||--o{ SALE_LINES : contains
    SALE_LINES }o--|| BATCHES : "takes from"
    USERS ||--o{ SALES : records
    BATCHES ||--o{ MOVEMENTS : "stock changes"
    SUPPLIERS ||--o{ MOVEMENTS : "money changes"
    CUSTOMERS ||--o{ MOVEMENTS : "money changes"
    MEDICINES ||--o{ INSTRUCTION_TEMPLATES : "default label"
```

## Tables

### medicines

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT | ULID |
| library_ref | TEXT NULL | ID in the medicine library, if it came from there |
| trade_name_ar, trade_name_en | TEXT | Names as printed and searched |
| scientific_name | TEXT | Used to find alternatives |
| strength, form | TEXT | For example `500 mg`, `tablet` |
| barcode | TEXT NULL | GTIN when present; more codes in `medicine_barcodes` |
| base_unit | TEXT | For example `tablet`, `ml` |
| min_stock_base | INTEGER | Reorder threshold in base units |
| price_iqd | INTEGER | Pharmacy's selling price per base unit |
| official_price_iqd | INTEGER NULL | Ministry price per base unit, if known |
| price_source | TEXT | `library`, `manual` or `rule` |
| library_base | TEXT NULL | Library values last accepted or turned down, as JSON; tells an untouched value from an edited one |
| library_removed | INTEGER | 1 when the latest library no longer has this medicine |
| incomplete | BOOLEAN | Set by quick add until scientific name, strength and form are filled (D19) |
| version, deleted_at, timestamps | | See conventions |

### units

| Column | Type | Notes |
| --- | --- | --- |
| id, medicine_id | TEXT | |
| name | TEXT | `box`, `strip`, `unit` |
| base_per_unit | INTEGER | 1 box = 30 tablets is stored as 30 |
| price_iqd | INTEGER NULL | Override; otherwise `base_per_unit × medicine.price_iqd` |
| is_default_sale | INTEGER | 1 for the unit offered first at the counter |

### batches

| Column | Type | Notes |
| --- | --- | --- |
| id, medicine_id | TEXT | |
| batch_no | TEXT | From the box |
| expiry_date | TEXT | ISO date `YYYY-MM-DD` |
| cost_per_base_iqd | INTEGER | After bonus units |
| supplier_id | TEXT | Where it came from |
| purchase_line_id | TEXT | |

Quantity on hand is **not** a column; it is `SUM(qty_base)` of the batch's movements, cached in a view.

### suppliers and customers

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT | |
| name, phone | TEXT | |
| kind | TEXT | Suppliers only: `wholesaler` (مذخر), `company`, `other` |
| note | TEXT NULL | |

Balance is the sum of the party's money movements.

### purchases and purchase_lines

| Column | Type | Notes |
| --- | --- | --- |
| purchases.id, supplier_id | TEXT | |
| invoice_no, invoice_date | TEXT | |
| currency | TEXT | `IQD` or `USD` |
| iqd_per_usd_x100 | INTEGER | Rate used for this invoice |
| total_iqd | INTEGER | |
| purchase_lines.medicine_id, unit_id | TEXT | |
| qty, bonus_qty | INTEGER | In the chosen unit |
| unit_cost | INTEGER | In the invoice currency (IQD or USD cents) |

### sales and sale_lines

| Column | Type | Notes |
| --- | --- | --- |
| sales.id, user_id, customer_id | TEXT | `customer_id` only for sales on account |
| receipt_no | TEXT | Per-device sequence, printed on the receipt |
| payment | TEXT | `cash`, `account`, `card` (recorded only) |
| total_iqd, discount_iqd | INTEGER | |
| status | TEXT | `completed`, `returned`, `voided` |
| sale_lines.batch_id, unit_id | TEXT | |
| qty, unit_price_iqd | INTEGER | |

### movements

The single source of truth for stock and money.

| Column | Type | Notes |
| --- | --- | --- |
| id | TEXT | ULID |
| device_id | TEXT | |
| device_seq | INTEGER | Increases by one per movement on each device; used for syncing |
| kind | TEXT | `sale`, `return`, `purchase`, `bonus`, `adjust`, `expire`, `supplier_payment`, `customer_payment`, `sale_on_account` |
| batch_id | TEXT NULL | Set for stock movements |
| party_type, party_id | TEXT NULL | `supplier` or `customer` for money movements |
| qty_base | INTEGER | Signed: negative leaves stock |
| amount_iqd | INTEGER | Signed: positive increases what the party owes or is owed |
| ref_type, ref_id | TEXT | The sale, purchase or payment that caused it |
| user_id | TEXT | |
| created_at | INTEGER | |

Movements are never updated or deleted. A mistake is corrected by a new movement of kind `adjust`.

### Other tables

| Table | Holds |
| --- | --- |
| users | Name, PIN hash (Argon2id), role (`owner` or `clerk`), active flag |
| expenses | Rent, salaries, generator and other daily costs; `from_cash` when paid from the drawer |
| medicine_barcodes | More barcodes linked to a medicine (D19) |
| payments | Money paid to a supplier or received from a customer, cash or transfer; each has one money movement |
| day_closes | One per day and device: expected and counted cash, the day's totals frozen as JSON |
| price_rules | Current exchange rate and margin per item group, used to suggest prices |
| instruction_templates | Label text, times of day, food timing, duration; optional `medicine_id` default |
| order_templates, order_template_lines | Orders the pharmacy writes again and again (F08); a line holds a `medicine_id` or typed text, a quantity and a unit |
| audit_log | Who did what and when: price changes, voided sales, restores, role changes |
| settings | Pharmacy name and logo; device choices (printer, language, digits, theme) are in files beside the database |
| license | The installed activation code and its decoded fields |
| key_slots | The two wrapped copies of the data key. See [Encryption](../security/encryption.md) |
| sync_state | Sync cursors per peer or server; empty in the offline edition, kept for [later sync](sync-ready.md) |

## Migrations

Drift migrations are numbered and never edited after release. Each release note in [Versions and releases](../build/versions.md) lists its schema version.
