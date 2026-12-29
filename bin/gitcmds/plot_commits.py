#!/usr/bin/env python3

"""Plot commits (or lines changed) per month for the last 18 months of a git repo.

Usage: plot_commits.py [--lines] [REPO_PATH]
"""

import argparse
import subprocess
from collections import Counter
from datetime import date

import matplotlib
import numpy as np

matplotlib.use("TkAgg")
import matplotlib.pyplot as plt  # noqa: E402

MONTHS = 18


def month_keys(today: date, n: int) -> list[str]:
    """The last n months as 'YYYY-MM', oldest first, including the current one."""
    keys = []
    y, m = today.year, today.month
    for _ in range(n):
        keys.append(f"{y:04d}-{m:02d}")
        y, m = (y - 1, 12) if m == 1 else (y, m - 1)
    return keys[::-1]


def git_log(repo: str, since: str, *args: str) -> str:
    return subprocess.run(
        ["git", "-C", repo, "log", f"--since={since}-01",
         "--date=format:%Y-%m", *args],
        capture_output=True, text=True, check=True,
    ).stdout


def commit_counts(repo: str, since: str) -> Counter[str]:
    return Counter(git_log(repo, since, "--format=%ad").split())


def line_counts(repo: str, since: str) -> tuple[Counter[str], Counter[str]]:
    """Added and deleted lines per month. Binary files and merges are skipped."""
    added: Counter[str] = Counter()
    deleted: Counter[str] = Counter()
    month = ""
    for line in git_log(repo, since, "--numstat", "--format=@%ad").splitlines():
        if line.startswith("@"):
            month = line[1:]
        elif line:
            a, d, _ = line.split("\t", 2)
            if a != "-":
                added[month] += int(a)
                deleted[month] += int(d)
    return added, deleted


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("repo", nargs="?", default=".")
    parser.add_argument("--lines", action="store_true",
                        help="plot lines added/deleted instead of commits")
    args = parser.parse_args()
    months = month_keys(date.today(), MONTHS)

    fig, ax = plt.subplots(figsize=(12, 5))
    if args.lines:
        added, deleted = line_counts(args.repo, months[0])
        add_vals = [added.get(m, 0) for m in months]
        del_vals = [deleted.get(m, 0) for m in months]
        values = [a + d for a, d in zip(add_vals, del_vals)]
        ax.bar(months, add_vals, color="#2a9d5c", width=0.8, label="Added")
        bars = ax.bar(months, del_vals, bottom=add_vals, color="#c94a4a",
                      width=0.8, label="Deleted")
        title, ylabel = "Lines changed per month", "Lines"
    else:
        counts = commit_counts(args.repo, months[0])
        values = [counts.get(m, 0) for m in months]
        bars = ax.bar(months, values, color="#2a78d6", width=0.8)
        title, ylabel = "Commits per month", "Commits"
    # Label the bar tops with the per-month total.
    ax.bar_label(bars, labels=values, fontsize=8, color="#52514e", padding=2)

    x = np.arange(len(values))
    slope, intercept = np.polyfit(x, values, 1)
    ax.plot(months, slope * x + intercept, color="#d6612a", linewidth=2,
            linestyle="--", label="Trend")
    ax.legend(frameon=False)

    ax.set_title(f"{title} (last {MONTHS} months)", loc="left")
    ax.set_ylabel(ylabel)
    ax.spines[["top", "right"]].set_visible(False)
    ax.grid(axis="y", color="#e5e4e0", linewidth=0.8)
    ax.set_axisbelow(True)
    plt.setp(ax.get_xticklabels(), rotation=45, ha="right")
    fig.tight_layout()
    plt.show()


if __name__ == "__main__":
    main()
