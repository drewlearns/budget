#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <month> <year> [input_csv] [output_csv]" >&2
  echo "  <month> can be 1-12 or a month name like 'Oct' or 'October'." >&2
  exit 1
fi

MONTH_INPUT="$1"
YEAR="$2"
INPUT="seed.csv"
# Normalize month to 2-digit for default output name inside Python
OUTPUT="$1$2.csv"
export PYTHONIOENCODING=UTF-8

python3 - <<'PY' "$MONTH_INPUT" "$YEAR" "$INPUT" "$OUTPUT"
import sys, csv, math, re
from datetime import datetime, timedelta, date
import calendar
from typing import Optional, List, Dict

try:
    import pandas as pd
except Exception:
    pd = None

def norm_month(mstr: str) -> int:
    s = str(mstr).strip()
    # numeric
    if re.fullmatch(r"\d{1,2}", s):
        m = int(s)
        if 1 <= m <= 12:
            return m
    # month name
    try:
        dt = datetime.strptime(s[:3].title(), "%b")
        return dt.month
    except Exception:
        pass
    try:
        dt = datetime.strptime(s.title(), "%B")
        return dt.month
    except Exception:
        pass
    raise SystemExit(f"Unrecognized month: {mstr!r}")

def last_day(year: int, month: int) -> int:
    return calendar.monthrange(year, month)[1]

def clamp_day(year: int, month: int, day: int) -> date:
    day = max(1, int(day))
    return date(year, month, min(day, last_day(year, month)))

def parse_money(s: Optional[str]) -> Optional[str]:
    if s is None:
        return None
    ss = str(s).strip()
    if ss == "" or ss.lower() == "nan":
        return None
    return ss

def parse_possible_date(s: Optional[str]) -> Optional[date]:
    if s is None:
        return None
    ss = str(s).strip()
    if ss == "" or ss.lower() == "nan":
        return None
    # If it's just an integer day-of-month, return None here (handled elsewhere)
    if re.fullmatch(r"\d{1,2}", ss):
        return None
    # try several formats
    fmts = ["%m/%d/%Y", "%m/%d/%y", "%Y-%m-%d", "%-m/%-d/%Y", "%-m/%-d/%y"]
    for f in fmts:
        try:
            return datetime.strptime(ss, f).date()
        except Exception:
            pass
    # try flexible parsing by splitting
    try:
        parts = re.split(r"[/-]", ss)
        if len(parts) == 3:
            m, d, y = parts
            m = int(m)
            d = int(d)
            y = int(y)
            if y < 100:
                y += 2000
            return date(y, m, d)
    except Exception:
        pass
    return None

def parse_day_of_month(s: Optional[str]) -> Optional[int]:
    if s is None:
        return None
    ss = str(s).strip()
    if ss == "" or ss.lower() == "nan":
        return None
    if re.fullmatch(r"\d{1,2}", ss):
        return int(ss)
    return None

def occurrences_biweekly(anchor: date, year: int, month: int) -> List[date]:
    # advance to first occurrence on/after first of month
    first = date(year, month, 1)
    while anchor < first:
        anchor += timedelta(days=14)
    # back up one period to include if anchor fell just after first
    while anchor - timedelta(days=14) >= first:
        anchor -= timedelta(days=14)
    res = []
    cur = anchor
    end = date(year, month, last_day(year, month))
    while cur <= end:
        if cur.month == month and cur.year == year:
            res.append(cur)
        cur += timedelta(days=14)
    return res

def occurrences_every_n_months(anchor: date, n: int, year: int, month: int) -> List[date]:
    # find k such that anchor + k*n months falls into target month/year
    # do a small search around the expected k
    res = []
    # simple month diff
    def add_months(dt: date, months: int) -> date:
        y = dt.year + (dt.month - 1 + months) // 12
        m = (dt.month - 1 + months) % 12 + 1
        d = min(dt.day, calendar.monthrange(y, m)[1])
        return date(y, m, d)
    target = (year, month)
    # search k in a reasonable window
    for k in range(-24, 48):
        cand = add_months(anchor, k * n)
        if (cand.year, cand.month) == target:
            res.append(cand)
    # Ensure uniqueness & sort
    res = sorted({d: None for d in res}.keys())
    return res

args = sys.argv[1:]
if len(args) < 3:
    raise SystemExit("Internal: expected month, year, input, [output]")

month_arg, year_arg, input_csv, output_csv = args[0], args[1], args[2], (args[3] if len(args) >=4 and args[3] else "")

year = int(year_arg)
month = norm_month(month_arg)

if not output_csv:
    output_csv = f"ledger_{year}-{month:02d}.csv"

# Read CSV
# We'll preserve original strings as much as possible.
rows = []
with open(input_csv, "r", encoding="utf-8") as f:
    reader = csv.DictReader(f)
    # Normalize fieldnames
    fieldnames = [h.strip() for h in reader.fieldnames]
    # Required headers
    expected = ["BILLER","FREQUENCY","DUE_DATE","PAYMENT_AMOUNT","NOTES","PAYOFF_AMOUNT","PAY_90_PERCENT_OFF"]
    missing_headers = [h for h in expected if h not in fieldnames]
    if missing_headers:
        # try case-insensitive matching
        mapping = {}
        for need in expected:
            for have in fieldnames:
                if have.strip().lower() == need.lower():
                    mapping[need] = have
                    break
        if len(mapping) != len(expected):
            raise SystemExit(f"Input CSV is missing required headers: {missing_headers}. Found headers: {fieldnames}")
        fieldnames = expected  # We'll remap per-row using mapping
    else:
        mapping = {h:h for h in expected}

    for r in reader:
        row = {k: r.get(mapping.get(k,k), "").strip() for k in expected}
        rows.append(row)

def is_blank(s: Optional[str]) -> bool:
    return s is None or str(s).strip() == ""

events: List[Dict[str,str]] = []

for r in rows:
    biller = r["BILLER"]
    freq = (r["FREQUENCY"] or "").strip().lower()
    due_raw = r["DUE_DATE"]
    amt = parse_money(r["PAYMENT_AMOUNT"])
    notes = r["NOTES"]
    payoff = r["PAYOFF_AMOUNT"]
    pay90 = r["PAY_90_PERCENT_OFF"]

    # Default amount if missing
    if amt is None:
        amt = "-1000"

    # Decide schedule logic
    scheduled_dates: List[date] = []

    parsed_date = parse_possible_date(due_raw)
    dom = parse_day_of_month(due_raw)

    if "biweekly" in freq:
        anchor = parsed_date
        if not anchor:
            # If no full date, default to 1st of target month
            anchor = date(year, month, 1)
        scheduled_dates = occurrences_biweekly(anchor, year, month)

    elif "every 3 months" in freq:
        anchor = parsed_date
        if not anchor:
            anchor = date(year, month, 1)  # default if missing
        scheduled_dates = occurrences_every_n_months(anchor, 3, year, month)

    elif "annually" in freq:
        if parsed_date:
            # include only if same month
            if parsed_date.year == year and parsed_date.month == month:
                scheduled_dates = [parsed_date]
        else:
            # schedule in the requested month using dom or 1st
            day = dom if dom else 1
            scheduled_dates = [clamp_day(year, month, day)]

    elif "one-time" in freq:
        if parsed_date:
            if parsed_date.year == year and parsed_date.month == month:
                scheduled_dates = [parsed_date]
        else:
            # If only day-of-month or missing, place it in the requested month
            day = dom if dom else 1
            scheduled_dates = [clamp_day(year, month, day)]

    else:
        # Default: treat as monthly
        day = dom if dom else (parsed_date.day if parsed_date else 1)
        scheduled_dates = [clamp_day(year, month, day)]

    # Build output rows
    for d in scheduled_dates:
        events.append({
            "BILLER": biller,
            "FREQUENCY": r["FREQUENCY"],
            "DUE_DATE": d.isoformat(),
            "PAYMENT_AMOUNT": amt,
            "NOTES": notes,
            "PAYOFF_AMOUNT": payoff,
            "PAY_90_PERCENT_OFF": pay90,
        })

# Sort by due date then by biller
events.sort(key=lambda e: (e["DUE_DATE"], e["BILLER"] or ""))

# Write CSV
out_fields = ["BILLER","FREQUENCY","DUE_DATE","PAYMENT_AMOUNT","NOTES","PAYOFF_AMOUNT","PAY_90_PERCENT_OFF"]
with open(output_csv, "w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(f, fieldnames=out_fields)
    writer.writeheader()
    for e in events:
        writer.writerow(e)

print(output_csv)
PY

# After Python finishes, it will print the output path. Capture it for friendly output.
