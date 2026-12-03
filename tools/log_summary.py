"""Summarize manually recorded measurements. No vehicle or network access."""
import argparse
import csv
import json
import sys
from decimal import Decimal, InvalidOperation, localcontext

FIELDS = ["run", "phase", "metric", "unit", "value"]


def summarize(path):
    groups = {}
    with open(path, newline="", encoding="utf-8-sig") as file:
        reader = csv.reader(file, strict=True)
        if next(reader, None) != FIELDS:
            raise ValueError("expected header: " + ",".join(FIELDS))
        for row in reader:
            if len(row) != len(FIELDS) or any(not item.strip() for item in row):
                raise ValueError(f"line {reader.line_num}: expected five non-empty values")
            run, phase, metric, unit, value = (item.strip() for item in row)
            try:
                number = Decimal(value.replace(",", "."))
                if not number.is_finite() or not -12 <= number.adjusted() <= 12:
                    raise InvalidOperation
            except InvalidOperation as error:
                raise ValueError(f"line {reader.line_num}: invalid measurement") from error
            groups.setdefault((run, phase, metric, unit), []).append(number)
    if not groups:
        raise ValueError("no measurements")

    report = []
    with localcontext() as context:
        context.prec = 28
        for (run, phase, metric, unit), values in sorted(groups.items()):
            ordered = sorted(values)
            count = len(ordered)
            median = (ordered[(count - 1) // 2] + ordered[count // 2]) / 2
            report.append(dict(run=run, phase=phase, metric=metric, unit=unit,
                               count=count, minimum=str(ordered[0]),
                               median=str(median), maximum=str(ordered[-1])))
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_file")
    args = parser.parse_args()
    try:
        report = summarize(args.csv_file)
    except (OSError, UnicodeError, ValueError, csv.Error) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    print(json.dumps(report, ensure_ascii=True, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
