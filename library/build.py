#!/usr/bin/env python3
"""Builds and checks a medicine library file from a CSV (issue #30).

    python library/build.py items.csv --version 2027-01 --source "..." -o library-2027-01.db
    python library/build.py --check library-2027-01.db

Export the spreadsheet as "CSV UTF-8". Sign the result with the licensing
tool: `license sign-library library-2027-01.db`. Standard library only.
"""

import argparse
import csv
import datetime
import os
import re
import sqlite3
import sys

FORMAT = 1
COLUMNS = [
    "id", "trade_name_ar", "trade_name_en", "scientific_name", "strength",
    "form", "category", "base_unit", "pack_size", "strip_size", "barcodes",
    "price_iqd", "official_price_iqd", "priced_on", "prescription_only",
    "chronic", "keep_cold",
]

SCHEMA = """
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE medicines (
  id TEXT PRIMARY KEY,
  trade_name_ar TEXT NOT NULL,
  trade_name_en TEXT NOT NULL,
  scientific_name TEXT NOT NULL,
  strength TEXT NOT NULL,
  form TEXT NOT NULL,
  category TEXT,
  base_unit TEXT NOT NULL,
  pack_size INTEGER NOT NULL,
  strip_size INTEGER,
  prescription_only INTEGER NOT NULL DEFAULT 0,
  chronic INTEGER NOT NULL DEFAULT 0,
  keep_cold INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE barcodes (
  code TEXT PRIMARY KEY,
  medicine_id TEXT NOT NULL REFERENCES medicines(id)
);
-- Prices are for one whole pack.
CREATE TABLE prices (
  medicine_id TEXT PRIMARY KEY REFERENCES medicines(id),
  price_iqd INTEGER,
  official_price_iqd INTEGER,
  priced_on TEXT
);
"""


def gtin_ok(code):
    """EAN-8, UPC-A, EAN-13 or GTIN-14 with a correct check digit."""
    if not re.fullmatch(r"\d{8}|\d{12,14}", code):
        return False
    digits = [int(c) for c in code]
    total = sum(d * (3 if i % 2 == 0 else 1)
                for i, d in enumerate(reversed(digits[:-1])))
    return (10 - total % 10) % 10 == digits[-1]


def bare(code):
    """A GTIN without leading zeros, as the app compares codes."""
    return code.lstrip("0")


def read_csv(path):
    """Returns (rows, errors, warnings)."""
    errors, warnings, rows = [], [], []
    with open(path, encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        missing = [c for c in COLUMNS if c not in (reader.fieldnames or [])]
        if missing:
            return [], ["missing columns: " + ", ".join(missing)], []
        for line, raw in enumerate(reader, start=2):
            r = {c: (raw[c] or "").strip() for c in COLUMNS}
            if not any(r.values()):
                continue

            def bad(msg):
                errors.append(f"line {line}: {msg}")

            def number(col, least, default=None):
                v = r[col].replace(",", "")
                if not v:
                    return default
                if not re.fullmatch(r"[0-9]+", v) or int(v) < least:
                    bad(f"{col} is not a whole number of at least {least}: {r[col]!r}")
                    return default
                return int(v)

            def flag(col):
                v = r[col].lower()
                if v not in ("", "0", "1", "no", "yes"):
                    bad(f"{col} must be yes or no: {r[col]!r}")
                return int(v in ("1", "yes"))

            if not r["id"]:
                bad("no id")
            if not (r["trade_name_ar"] or r["trade_name_en"]):
                bad("no trade name")
            for c in ("scientific_name", "form", "base_unit"):
                if not r[c]:
                    bad(f"no {c}")
            if not r["strength"]:
                warnings.append(f"line {line}: no strength")
            if r["priced_on"]:
                try:
                    datetime.date.fromisoformat(r["priced_on"])
                except ValueError:
                    bad(f"priced_on is not YYYY-MM-DD: {r['priced_on']!r}")
            r["pack_size"] = number("pack_size", 1)
            if r["pack_size"] is None:
                bad("no pack_size")
            r["strip_size"] = number("strip_size", 1)
            if r["strip_size"] and r["pack_size"] and r["pack_size"] % r["strip_size"]:
                bad("pack_size is not a whole number of strips")
            r["price_iqd"] = number("price_iqd", 0)
            r["official_price_iqd"] = number("official_price_iqd", 0)
            for c in ("prescription_only", "chronic", "keep_cold"):
                r[c] = flag(c)
            r["barcodes"] = [b.strip() for b in r["barcodes"].split(";") if b.strip()]
            for b in r["barcodes"]:
                if not gtin_ok(b):
                    bad(f"bad barcode {b}")
            r["line"] = line
            rows.append(r)

    ids, codes, products = {}, {}, {}
    for r in rows:
        if r["id"] in ids:
            errors.append(f"line {r['line']}: id {r['id']} is already on line {ids[r['id']]}")
        ids.setdefault(r["id"], r["line"])
        for b in r["barcodes"]:
            if bare(b) in codes:
                errors.append(f"line {r['line']}: barcode {b} is already on line {codes[bare(b)]}")
            codes.setdefault(bare(b), r["line"])
        product = tuple(r[c].lower() for c in ("trade_name_en", "trade_name_ar", "strength", "form")) + (r["pack_size"],)
        if product in products:
            warnings.append(f"line {r['line']}: looks like line {products[product]}")
        products.setdefault(product, r["line"])
    if not rows:
        errors.append("no medicines")
    return rows, errors, warnings


def build(rows, out, version, source, released):
    if os.path.exists(out):
        raise SystemExit(f"{out} already exists; choose another name or remove it first")
    db = sqlite3.connect(out)
    try:
        with db:
            db.executescript(SCHEMA)
            db.executemany("INSERT INTO meta VALUES (?, ?)", [
                ("format", str(FORMAT)), ("version", version),
                ("released", released), ("items", str(len(rows))),
                ("source", source),
            ])
            for r in rows:
                db.execute(
                    "INSERT INTO medicines VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)",
                    [r["id"], r["trade_name_ar"], r["trade_name_en"], r["scientific_name"],
                     r["strength"], r["form"], r["category"] or None, r["base_unit"],
                     r["pack_size"], r["strip_size"], r["prescription_only"], r["chronic"],
                     r["keep_cold"]])
                db.executemany("INSERT INTO barcodes VALUES (?, ?)",
                               [(b, r["id"]) for b in r["barcodes"]])
                db.execute("INSERT INTO prices VALUES (?,?,?,?)",
                           [r["id"], r["price_iqd"], r["official_price_iqd"], r["priced_on"] or None])
        db.execute("VACUUM")
    finally:
        db.close()


def check(path):
    """Problems in a built library file."""
    if not os.path.isfile(path):
        return [f"{path} not found"]
    db = sqlite3.connect(path)
    try:
        problems = [r[0] for r in db.execute("PRAGMA integrity_check") if r[0] != "ok"]
        problems += [f"broken reference in {r[0]}" for r in db.execute("PRAGMA foreign_key_check")]
        meta = dict(db.execute("SELECT key, value FROM meta"))
        if meta.get("format") != str(FORMAT):
            problems.append(f"format is {meta.get('format')}, not {FORMAT}")
        if not re.fullmatch(r"\d{4}-\d{2}", meta.get("version", "")):
            problems.append("version is not YYYY-MM")
        n = db.execute("SELECT count(*) FROM medicines").fetchone()[0]
        if str(n) != meta.get("items"):
            problems.append(f"{n} medicines, but the metadata says {meta.get('items')}")
        return problems
    except sqlite3.DatabaseError as e:
        return [str(e)]
    finally:
        db.close()


def removed_ids(old, new):
    """IDs in the previous library that the new one lacks."""
    def ids(path):
        db = sqlite3.connect(path)
        try:
            return {r[0] for r in db.execute("SELECT id FROM medicines")}
        finally:
            db.close()
    return sorted(ids(old) - ids(new))


def main(argv=None):
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("csv", nargs="?")
    p.add_argument("--version", help="YYYY-MM")
    p.add_argument("--source", help="where the names and prices come from")
    p.add_argument("--released", default=datetime.date.today().isoformat())
    p.add_argument("--previous", help="the last library, to list items that went missing")
    p.add_argument("-o", "--out")
    p.add_argument("--check", metavar="FILE", help="only check a built file")
    a = p.parse_args(argv)
    if a.check:
        problems = check(a.check)
        print("\n".join(problems) or "OK")
        return 1 if problems else 0
    if not (a.csv and a.version and a.source):
        p.error("a CSV file, --version and --source are required")
    if not re.fullmatch(r"\d{4}-(0[1-9]|1[0-2])", a.version):
        p.error("--version must be YYYY-MM")
    rows, errors, warnings = read_csv(a.csv)
    for w in warnings:
        print("warning:", w, file=sys.stderr)
    for e in errors:
        print("error:", e, file=sys.stderr)
    if errors:
        print(f"{len(errors)} errors; nothing written.", file=sys.stderr)
        return 1
    out = a.out or f"library-{a.version}.db"
    build(rows, out, a.version, a.source, a.released)
    problems = check(out)
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1
    if a.previous:
        for i in removed_ids(a.previous, out):
            print("removed since the previous library:", i)
    print(f"{out}: {len(rows)} medicines. Next: license sign-library {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
