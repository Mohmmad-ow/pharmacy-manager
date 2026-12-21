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

## Adding medicines

The library is the main way medicines get into a pharmacy (D19). It should cover most medicines on the shelf, with names, scientific name, strength, form, pack sizes and barcode. It will not cover everything: new imports, local brands, and non-medicine items such as baby milk and cosmetics. Those need a fast manual route too.

| Route | What the user does |
| --- | --- |
| From the library | Search or scan, pick the medicine, enter the selling price and minimum stock. Everything else comes from the library. |
| Unknown barcode | Scanning a barcode the app does not know (at the counter or when receiving) offers "Add new medicine" with the barcode filled in. |
| Quick add | Name, price, pack size ("box of how many?", default sold whole) and optional barcode. The medicine is marked incomplete. Optionally, the packs already on the shelf with their expiry (and batch number and cost if known), so it can be sold straight away. Without a cost the pack price is used, so profit is never overstated. |
| Needs details list | Lists incomplete medicines, like the expiry list. Incomplete medicines are sold normally but left out of alternatives until their scientific name, strength and form are filled. |
| Supplier price list | Import a supplier's spreadsheet (F21). |

Pack size is asked even in quick add because stock is counted in base units and movements cannot be edited: changing a medicine from "sold whole" to "box of 20" later would need a conversion of its stock.

A normal barcode (EAN-13 / GTIN) only identifies a product; its first digits name the country that registered it, not the medicine. The 2D code (GS1 DataMatrix) printed on many imported packs also carries the batch number (AI 10) and expiry (AI 17), which fills those fields when receiving stock (D20). Keyboard-wedge scanners may drop the group separator between fields, so the parser relies on the fixed-length fields (01 and 17) and reads the batch last. It also splits a serial or batch from a following expiry (the EU and SFDA order is serial, expiry, batch), and undoes a scanner typing with the Arabic keyboard layout on. Still to check with real packs and a real scanner (#64).

## Where the data comes from (open)

The source of names and prices is still to be decided; see [Decisions](../product/decisions.md#open-questions). Candidates: Ministry of Health published lists, supplier price lists shared with permission, and manual entry. Check usage rights before distributing any list.

## Building a library

Scripts in `library/` turn the source spreadsheets into the library SQLite file, check it (duplicates, missing strengths, bad barcodes), and then call the licensing tool to sign it.
