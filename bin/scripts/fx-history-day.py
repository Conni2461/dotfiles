#!/usr/bin/env python3

"""Export one day of Firefox browsing history to CSV.

Handles the two things that usually go wrong when reading places.sqlite by
hand: picking the right profile (snap/flatpak/native installs each keep their
own), and copying the -wal sidecar so recent visits aren't missing.

Usage:
    ./fx-history-day.py 2026-08-25
    ./fx-history-day.py 2026-08-25 -o monday.csv
    ./fx-history-day.py 2026-08-25 --db ~/snap/firefox/common/.mozilla/firefox/abc.default/places.sqlite
    ./fx-history-day.py --list-profiles
    ./fx-history-day.py --days 30          # per-day visit counts, to find your date
"""

import argparse
import csv
import shutil
import sqlite3
import sys
import tempfile
from datetime import date, datetime, timedelta
from pathlib import Path

# Where Firefox keeps profiles, depending on how it was installed.
PROFILE_ROOTS = [
    Path.home() / ".mozilla/firefox",  # native (Linux)
]

# moz_historyvisits.visit_type
VISIT_TYPES = {
    1: "link",
    2: "typed",
    3: "bookmark",
    4: "embed",
    5: "redirect_permanent",
    6: "redirect_temporary",
    7: "download",
    8: "framed_link",
    9: "reload",
}


def find_databases():
    """Every places.sqlite we can find, newest mtime first."""
    found = []
    for root in PROFILE_ROOTS:
        if not root.is_dir():
            continue
        for db in root.glob("*/places.sqlite"):
            found.append(db)
    return sorted(found, key=lambda p: p.stat().st_mtime, reverse=True)


def describe(db):
    mtime = datetime.fromtimestamp(db.stat().st_mtime)
    size_mb = db.stat().st_size / 1_000_000
    return f"{mtime:%Y-%m-%d %H:%M}  {size_mb:7.1f} MB  {db}"


def snapshot(db, tmpdir):
    """Copy the db plus its WAL sidecars so we read a complete, unlocked view."""
    target = Path(tmpdir) / "places.sqlite"
    shutil.copy2(db, target)
    for suffix in ("-wal", "-shm"):
        sidecar = db.with_name(db.name + suffix)
        if sidecar.exists():
            shutil.copy2(sidecar, target.with_name(target.name + suffix))
    return target


def connect(db_copy):
    con = sqlite3.connect(db_copy)
    con.row_factory = sqlite3.Row
    return con


def day_counts(con, limit):
    sql = """
        SELECT date(visit_date/1000000, 'unixepoch', 'localtime') AS day,
               COUNT(*) AS visits
        FROM moz_historyvisits
        GROUP BY day
        ORDER BY day DESC
        LIMIT ?
    """
    return con.execute(sql, (limit,)).fetchall()


def visits_for_day(con, day, include_embeds):
    """Visits between local midnight and the next local midnight.

    Bounds are computed as timestamps rather than compared as date strings so
    SQLite can still use the visit_date index.
    """
    start = datetime.combine(day, datetime.min.time())
    end = start + timedelta(days=1)
    lo = int(start.timestamp() * 1_000_000)
    hi = int(end.timestamp() * 1_000_000)

    where = "v.visit_date >= ? AND v.visit_date < ?"
    if not include_embeds:
        where += " AND v.visit_type NOT IN (4, 8)"

    sql = f"""
        SELECT v.visit_date, v.visit_type, p.title, p.url
        FROM moz_historyvisits v
        JOIN moz_places p ON p.id = v.place_id
        WHERE {where}
        ORDER BY v.visit_date
    """
    return con.execute(sql, (lo, hi)).fetchall()


def write_csv(rows, out):
    handle = open(out, "w", newline="", encoding="utf-8") if out else sys.stdout
    try:
        writer = csv.writer(handle)
        writer.writerow(["time", "type", "title", "url"])
        for r in rows:
            stamp = datetime.fromtimestamp(r["visit_date"] / 1_000_000)
            writer.writerow(
                [
                    stamp.strftime("%Y-%m-%d %H:%M:%S"),
                    VISIT_TYPES.get(r["visit_type"], str(r["visit_type"])),
                    r["title"] or "",
                    r["url"],
                ]
            )
    finally:
        if out:
            handle.close()


def main():
    ap = argparse.ArgumentParser(
        description="Export one day of Firefox history to CSV."
    )
    ap.add_argument("day", nargs="?", help="date to export, as YYYY-MM-DD")
    ap.add_argument("-o", "--out", help="output CSV file (default: stdout)")
    ap.add_argument(
        "--db", help="path to places.sqlite (default: most recently used profile)"
    )
    ap.add_argument(
        "--list-profiles", action="store_true", help="show all profiles found and exit"
    )
    ap.add_argument(
        "--days",
        type=int,
        metavar="N",
        help="show visit counts for the last N days with data, then exit",
    )
    ap.add_argument(
        "--embeds",
        action="store_true",
        help="include iframe/embedded visits (noisy; off by default)",
    )
    args = ap.parse_args()

    if args.db:
        db = Path(args.db).expanduser()
        if not db.exists():
            sys.exit(f"No such file: {db}")
    else:
        candidates = find_databases()
        if not candidates:
            sys.exit(
                "Found no places.sqlite. Check about:profiles and pass --db explicitly."
            )
        db = candidates[0]
        if args.list_profiles:
            print("Profiles found (newest first; the top one is used by default):\n")
            for c in candidates:
                print("  " + describe(c))
            return

    if args.list_profiles:
        print(describe(db))
        return

    if not args.days and not args.day:
        ap.error("give a date (YYYY-MM-DD), or --days N to see which dates have data")

    with tempfile.TemporaryDirectory() as tmp:
        con = connect(snapshot(db, tmp))

        if args.days:
            print(f"# {db}\n")
            for row in day_counts(con, args.days):
                print(f"{row['day']}  {row['visits']:>6}")
            return

        try:
            day = date.fromisoformat(args.day)
        except ValueError:
            sys.exit(
                f"Could not read '{args.day}' as a date. Use YYYY-MM-DD, e.g. 2026-08-25."
            )

        rows = visits_for_day(con, day, args.embeds)
        if not rows:
            print(f"No visits on {day} in {db}", file=sys.stderr)
            print(
                "Try --days 30 to see which dates have data, "
                "or --list-profiles if this is the wrong profile.",
                file=sys.stderr,
            )
            sys.exit(1)

        write_csv(rows, args.out)
        if args.out:
            print(f"Wrote {len(rows)} visits from {day} to {args.out}", file=sys.stderr)


if __name__ == "__main__":
    main()
