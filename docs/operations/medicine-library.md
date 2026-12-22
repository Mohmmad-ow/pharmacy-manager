# Medicine library

The app ships with a library of medicines and reference prices so a pharmacy does not start from an empty list. The library is a separate signed file that can be updated over the internet or from a USB stick, and it never overwrites the pharmacy's own changes.

## Library file

One file, `library-<YYYY-MM>.phlib`. The signature is inside it because Android's file picker hands the app a single file.

| Part | Content |
| --- | --- |
| Header | `PHLB`, then a 64-byte Ed25519 signature |
| Body | A plain SQLite file |
| Signed message | `pharmacy-manager/library/v1` and a newline, then the SHA-256 of the body |

Tables in the SQLite file (format 1):

| Table | Columns |
| --- | --- |
| `meta` | `format`, `version` (YYYY-MM), `released`, `items`, `source` |
| `medicines` | Library ID, trade names, scientific name, strength, form, category, base unit, pack size, strip size, prescription only, chronic, keep cold |
| `barcodes` | Code, medicine ID; a medicine can have several |
| `prices` | Reference price and official price, both for a whole pack, and their date |

A library ID never changes and is never reused: it is how the app recognises a medicine in the next version.

The app checks the signature before it reads anything in the file, and again every time it opens the installed library. It refuses a library older than the installed one, and a format it does not know. The installed library is one file beside the database. It is not in backups, because it can always be loaded again.

## Updating

| Route | How |
| --- | --- |
| Internet | Settings → Medicine library → Check the internet. The app reads a small JSON manifest, `{"version": "2027-01", "url": "…"}`, over https, and downloads only a newer version while support is active. The button is hidden until an address is chosen; it is set at build time with `--dart-define=LIBRARY_MANIFEST_URL=…`. |
| File | Staff copy the library file to a USB stick; the owner chooses Settings → Medicine library → Load from file. This works even after support ends. |

## Merge rules

1. Loading a library **does not fill the stock list** (D23). It is a reference list to pick from; updates only touch medicines the pharmacy already has.
2. The app remembers the library value it last gave each field. If the pharmacy's value still equals it, nobody edited it, and the new library value is taken.
3. If the pharmacy edited a value and the library changed it too, it goes to the **differences list**: keep mine, take the library's, or leave it for later. After "keep mine" it is not asked again until the library changes that value once more.
4. An empty value in the library never clears the pharmacy's value.
5. Prices are compared per whole pack, and only when the pharmacy sells the same pack size. Updates never change pack sizes or units, because stock is counted in them.
6. A quick-added medicine whose barcode is in the library is linked to it. Its empty details are filled in; its name and price stay.
7. Medicines removed from the library are never deleted from the pharmacy; they are listed as "no longer in the library".
8. Every accepted change is written to the audit log.

## Adding medicines

The library is the main way medicines get into a pharmacy (D19). It should cover most medicines on the shelf, with names, scientific name, strength, form, pack sizes and barcode. It will not cover everything: new imports, local brands, and non-medicine items such as baby milk and cosmetics. Those need a fast manual route too.

| Route | What the user does |
| --- | --- |
| From the library | Search or scan, pick the medicine, enter the selling price and minimum stock. Everything else comes from the library. |
| Unknown barcode | Scanning a barcode that is in the library opens that medicine, ready for its price. For any other unknown barcode the app offers "Add new medicine" with the barcode filled in. |
| Quick add | Name, price, pack size ("box of how many?", default sold whole) and optional barcode. The medicine is marked incomplete. Optionally, the packs already on the shelf with their expiry (and batch number and cost if known), so it can be sold straight away. Without a cost the pack price is used, so profit is never overstated. |
| Needs details list | Lists incomplete medicines, like the expiry list. Incomplete medicines are sold normally but left out of alternatives until their scientific name, strength and form are filled. |
| Supplier price list | Import a supplier's spreadsheet (F21). |

Pack size is asked even in quick add because stock is counted in base units and movements cannot be edited: changing a medicine from "sold whole" to "box of 20" later would need a conversion of its stock.

A normal barcode (EAN-13 / GTIN) only identifies a product; its first digits name the country that registered it, not the medicine. The 2D code (GS1 DataMatrix) printed on many imported packs also carries the batch number (AI 10) and expiry (AI 17), which fills those fields when receiving stock (D20). Keyboard-wedge scanners may drop the group separator between fields, so the parser relies on the fixed-length fields (01 and 17) and reads the batch last. It also splits a serial or batch from a following expiry (the EU and SFDA order is serial, expiry, batch), and undoes a scanner typing with the Arabic keyboard layout on. Still to check with real packs and a real scanner (#64).

## Where the data comes from (open)

The source of names and prices is still to be decided; see [Decisions](../product/decisions.md#open-questions). Candidates: Ministry of Health published lists, supplier price lists shared with permission, and manual entry. Check usage rights before distributing any list.

## Building a library

`library/build.py` turns a CSV file into the SQLite file and checks it (duplicates, missing strengths, bad barcodes, items that vanished since the last version). The licensing tool then signs it. See [library/README.md](https://github.com/Mohmmad-ow/pharmacy-manager/blob/main/library/README.md).
