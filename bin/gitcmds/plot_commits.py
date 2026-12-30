#!/usr/bin/env python3

"""Plot commits (or lines changed) over time for a git repo.

Shows the last 18 months, or weeks if the whole history fits into 18 of them.

Usage: plot_commits.py [--lines] [REPO_PATH]
"""

import argparse
import subprocess
from collections import Counter
from collections.abc import Callable
from datetime import date, timedelta

import matplotlib
import numpy as np

matplotlib.use("TkAgg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patheffects import withStroke  # noqa: E402

MAX_BARS = 18
MIN_SLOTS = 8


def week_start(d: date) -> date:
    return d - timedelta(days=d.weekday())


def month_start(d: date) -> date:
    return d.replace(day=1)


def periods(first: date, last: date, start_of: Callable[[date], date]) -> list[date]:
    """Start dates of every week or month from first to last, oldest first."""
    days = (last - first).days + 1
    return sorted({start_of(first + timedelta(days=i)) for i in range(days)})


def git_log(repo: str, *args: str) -> str:
    return subprocess.run(
        ["git", "-C", repo, "log", *args],
        capture_output=True, text=True, check=True,
    ).stdout


def commit_counts(repo: str) -> Counter[date]:
    """Commits per day over the whole history."""
    days = git_log(repo, "--format=%as").split()
    return Counter(map(date.fromisoformat, days))


def line_counts(repo: str, since: date) -> tuple[Counter[date], Counter[date]]:
    """Added and deleted lines per day. Binary files and merges are skipped."""
    added: Counter[date] = Counter()
    deleted: Counter[date] = Counter()
    day = since
    # Without a time, git fills in the current time of day.
    log = git_log(repo, f"--since={since}T00:00:00", "--numstat", "--format=@%as")
    for line in log.splitlines():
        if line.startswith("@"):
            day = date.fromisoformat(line[1:])
        elif line:
            a, d, _ = line.split("\t", 2)
            if a != "-":
                added[day] += int(a)
                deleted[day] += int(d)
    return added, deleted


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("repo", nargs="?", default=".")
    parser.add_argument("--lines", action="store_true",
                        help="plot lines added/deleted instead of commits")
    args = parser.parse_args()

    commits = commit_counts(args.repo)
    first, today = min(commits), date.today()
    unit, start_of, label_format = "week", week_start, "WK%V"
    starts = periods(first, today, start_of)
    if len(starts) > MAX_BARS:
        unit, start_of, label_format = "month", month_start, "%Y-%m"
        starts = periods(first, today, start_of)[-MAX_BARS:]
    labels = [s.strftime(label_format) for s in starts]

    def per_period(per_day: Counter[date]) -> list[int]:
        totals: Counter[date] = Counter()
        for day, n in per_day.items():
            totals[start_of(day)] += n
        return [totals[s] for s in starts]

    fig, ax = plt.subplots(figsize=(12, 5))
    if args.lines:
        added, deleted = map(per_period, line_counts(args.repo, starts[0]))
        values = [a + d for a, d in zip(added, deleted)]
        ax.bar(labels, added, color="#2a9d5c", width=0.8, label="Added")
        bars = ax.bar(labels, deleted, bottom=added, color="#c94a4a",
                      width=0.8, label="Deleted")
        title, ylabel = "Lines changed", "Lines"
    else:
        values = per_period(commits)
        bars = ax.bar(labels, values, color="#2a78d6", width=0.8, label="Commits")
        title, ylabel = "Commits", "Commits"
    # Label the bar tops with the total, outlined to stay readable on the trend line.
    ax.bar_label(bars, labels=values, fontsize=8, color="#52514e", padding=2,
                 path_effects=[withStroke(linewidth=3, foreground="white")])

    # A trend needs at least two points.
    if len(values) > 1:
        x = np.arange(len(values))
        slope, intercept = np.polyfit(x, values, 1)
        ax.plot(labels, slope * x + intercept, color="#d6612a", linewidth=2,
                linestyle="--", label="Trend")
    # Above the plot, so it never covers a bar.
    ax.legend(frameon=False, loc="lower right", bbox_to_anchor=(1, 1), ncols=3)

    # Keep bars slim when there are only a few, and leave room for their labels.
    ax.set_xlim(-0.6, max(len(starts), MIN_SLOTS) - 0.4)
    ax.set_ylim(top=max(ax.get_ylim()[1], max(values) * 1.08))

    plural = "s" if len(starts) > 1 else ""
    ax.set_title(f"{title} per {unit} (last {len(starts)} {unit}{plural})", loc="left")
    ax.set_ylabel(ylabel)
    ax.spines[["top", "right"]].set_visible(False)
    ax.grid(axis="y", color="#e5e4e0", linewidth=0.8)
    ax.set_axisbelow(True)
    if unit == "month":
        plt.setp(ax.get_xticklabels(), rotation=45, ha="right")
    fig.tight_layout()
    plt.show()


if __name__ == "__main__":
    main()
