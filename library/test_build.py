"""python -m unittest discover library"""
import contextlib
import io
import os
import sqlite3
import tempfile
import unittest

import build

HERE = os.path.dirname(os.path.abspath(__file__))


class BuildTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)

    def path(self, name):
        return os.path.join(self.dir.name, name)

    def write(self, *lines):
        p = self.path("in.csv")
        with open(p, "w", encoding="utf-8") as f:
            f.write("\n".join([",".join(build.COLUMNS), *lines]))
        return p

    def test_sample_builds_and_checks(self):
        out = self.path("lib.db")
        with contextlib.redirect_stdout(io.StringIO()):
            rc = build.main([os.path.join(HERE, "sample.csv"), "--version", "2026-12",
                             "--source", "made up", "-o", out])
        self.assertEqual(rc, 0)
        self.assertEqual(build.check(out), [])
        db = sqlite3.connect(out)
        self.addCleanup(db.close)
        self.assertEqual(db.execute("SELECT count(*) FROM medicines").fetchone()[0], 6)

    def test_errors_name_the_line(self):
        p = self.write(
            "A,,Name,Sci,1 mg,tablet,,tab,10,3,,100,,,,,",
            "A,,Name2,,1 mg,tablet,,tab,0,,2000000000011,x,,2026-13-01,maybe,,",
        )
        _, errors, _ = build.read_csv(p)
        text = "\n".join(errors)
        for part in ("line 2: pack_size is not a whole number of strips",
                     "line 3: no scientific_name", "line 3: pack_size", "line 3: bad barcode",
                     "line 3: price_iqd", "line 3: priced_on", "line 3: prescription_only",
                     "line 3: id A is already on line 2"):
            self.assertIn(part, text)

    def test_same_barcode_with_a_leading_zero_is_a_duplicate(self):
        p = self.write("A,,N1,S,1,tablet,,tab,1,,036000291452,,,,,,",
                       "B,,N2,S,1,tablet,,tab,1,,0036000291452,,,,,,")
        _, errors, _ = build.read_csv(p)
        self.assertEqual(len(errors), 1)
        self.assertIn("already on line 2", errors[0])


if __name__ == "__main__":
    unittest.main()
