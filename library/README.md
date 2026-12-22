# Medicine library scripts

Turn a spreadsheet of medicines into the library file the app loads. Python 3 only, nothing to install. The format is in [Medicine library](../docs/operations/medicine-library.md).

```bash
python library/build.py library/sample.csv --version 2027-01 --source "made-up sample" -o library-2027-01.db
python library/build.py --check library-2027-01.db
license sign-library library-2027-01.db     # writes library-2027-01.phlib
```

`sample.csv` holds made-up medicines for tests and shows the columns. **Never commit a real list here** until its usage rights are clear (#51).

Pass the last released file as `--previous` so mistakes such as items that vanished are reported.

Tests: `python -m unittest discover library`.
