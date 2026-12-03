import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "tools/log_summary.py"


def run(contents):
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "log.csv"
        path.write_text(contents, encoding="utf-8")
        return subprocess.run([sys.executable, str(SCRIPT), str(path)],
                              text=True, capture_output=True)


class LogSummaryTests(unittest.TestCase):
    def test_grouping_and_median(self):
        result = run("run,phase,metric,unit,value\n"
                     "A,idle,temp,C,82\nA,idle,temp,C,84\nA,idle,temp,F,182\n"
                     "A,cold,temp,C,5\nB,idle,temp,C,83\n")
        self.assertEqual(result.returncode, 0, result.stderr)
        data = {(x["run"], x["phase"], x["unit"]): x for x in json.loads(result.stdout)}
        self.assertEqual(len(data), 4)
        self.assertEqual(data["A", "idle", "C"]["median"], "83")
        self.assertEqual(data["A", "idle", "C"]["count"], 2)

    def test_bom_and_decimal_comma(self):
        result = run('\ufeffrun,phase,metric,unit,value\nA,bench,pressure,bar,"0,20"\n')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout)[0]["median"], "0.20")

    def test_bad_rows_do_not_emit_partial_data(self):
        for row in ("B,idle,temp,C", "B,idle,temp,C,NaN",
                    "B,idle,temp,C,Infinity", "B,idle,temp,C,1e99",
                    "B,idle,temp,,80", 'B,idle,temp,C,"1'):
            with self.subTest(row=row):
                result = run("run,phase,metric,unit,value\nA,idle,temp,C,80\n" + row + "\n")
                self.assertEqual(result.returncode, 2)
                self.assertEqual(result.stdout, "")

    def test_empty_and_wrong_header(self):
        for data in ("", "value,unit\n20,C\n", "run,phase,metric,unit,value\n"):
            with self.subTest(data=data):
                self.assertEqual(run(data).returncode, 2)


if __name__ == "__main__":
    unittest.main()
