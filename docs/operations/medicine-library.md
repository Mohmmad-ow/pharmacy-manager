# Medicine library

The app ships with a library of medicines and reference prices so a pharmacy does not start from an empty list. The library is a separate signed file that can be updated over the internet or from a USB stick, and it never overwrites the pharmacy's own changes.

## Library file

| Part | Content |
| --- | --- |
| Format | A small SQLite file, `library-<YYYY-MM>.db` |
| Tables | `medicines` (library ID, trade names, scientific name, strength, form, barcode, default units), `prices` (reference price, official price if known, date) |
| Metadata | Library version, date, number of items, source notes |
| Signature | Ed25519 signature over the file hash, made with the licensing tool |

The app only loads a library whose signature matches the built-in public key.

## Updating

| Route | How |
| --- | --- |
| Internet | When online, the app checks a small JSON manifest (latest version, file URL, hash). Downloads only if newer and support is active. |
| File | Staff copy the library file to a USB stick; the owner chooses Settings → Library → Load from file. |

## Merge rules

1. New medicines in the library are added.
2. For existing medicines, library values replace the pharmacy's values **only** if the pharmacy never edited them (`price_source = 'library'`).
3. If the pharmacy edited a value, the update shows it in a **differences list**: keep mine, take the library's, or decide later.
4. Medicines removed from the library are never deleted from the pharmacy; they are marked "not in library".
5. Every accepted change is written to the audit log.

## Where the data comes from (open)

The source of names and prices is still to be decided; see [Decisions](../product/decisions.md#open-questions). Candidates: Ministry of Health published lists, supplier price lists shared with permission, and manual entry. Check usage rights before distributing any list.

## Building a library

Scripts in `library/` turn the source spreadsheets into the library SQLite file, check it (duplicates, missing strengths, bad barcodes), and then call the licensing tool to sign it.
