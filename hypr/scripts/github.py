#!/usr/bin/python3
"""Cache your GitHub activity for the dashboard: the contribution calendar and the lines your commits
added and removed over the last two weeks. It asks gh, so it never sees the token."""
import datetime
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "hyprdots/github.json"
DAYS = 14
REPOSITORIES = 6

CALENDAR = """
query {
  viewer {
    login
    id
    contributionsCollection {
      totalCommitContributions
      contributionCalendar { totalContributions weeks { contributionDays { contributionCount date } } }
      commitContributionsByRepository(maxRepositories: %d) { repository { name owner { login } } }
    }
  }
}
""" % REPOSITORIES

HISTORY = """
  r%d: repository(owner: "%s", name: "%s") {
    defaultBranchRef { target { ... on Commit {
      history(first: 100, since: $since, author: { id: $id }) { nodes { committedDate additions deletions } }
    } } }
  }
"""


def graphql(query, **variables):
    command = ["gh", "api", "graphql", "-f", f"query={query}"]
    for name, value in variables.items():
        command += ["-f", f"{name}={value}"]
    result = subprocess.run(command, capture_output=True, text=True, timeout=30)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or "gh failed")
    return json.loads(result.stdout)["data"]


def lines(viewer, today):
    names = [(entry["repository"]["owner"]["login"], entry["repository"]["name"])
             for entry in viewer["contributionsCollection"]["commitContributionsByRepository"]]
    names = [name for name in names if all(re.fullmatch(r"[\w.-]+", part) for part in name)]
    days = {(today - datetime.timedelta(days=offset)).isoformat(): [0, 0, 0] for offset in range(DAYS)}
    if not names:
        return days
    since = datetime.datetime.combine(today - datetime.timedelta(days=DAYS - 1), datetime.time(), datetime.UTC)
    query = "query($id: ID!, $since: GitTimestamp!) {" + "".join(
        HISTORY % (index, owner, name) for index, (owner, name) in enumerate(names)) + "}"
    data = graphql(query, id=viewer["id"], since=since.isoformat())
    for repository in data.values():
        target = ((repository or {}).get("defaultBranchRef") or {}).get("target") or {}
        for commit in target.get("history", {}).get("nodes", []):
            day = datetime.datetime.fromisoformat(commit["committedDate"]).astimezone().date().isoformat()
            if day in days:
                days[day][0] += commit["additions"]
                days[day][1] += commit["deletions"]
                days[day][2] += 1
    return days


def main():
    try:
        viewer = graphql(CALENDAR)["viewer"]
        today = datetime.date.today()
        days = lines(viewer, today)
    except (OSError, RuntimeError, subprocess.TimeoutExpired, KeyError, ValueError) as error:
        print(f"Could not read GitHub activity: {error}", file=sys.stderr)
        return 1
    contributions = viewer["contributionsCollection"]
    summary = {
        "updated": int(time.time()),
        "login": viewer["login"],
        "total": contributions["contributionCalendar"]["totalContributions"],
        "commits": contributions["totalCommitContributions"],
        "weeks": [[day["contributionCount"] for day in week["contributionDays"]]
                  for week in contributions["contributionCalendar"]["weeks"]],
        "days": [{"date": date, "added": added, "removed": removed, "commits": commits}
                 for date, (added, removed, commits) in sorted(days.items())],
    }
    CACHE.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", dir=CACHE.parent, delete=False) as temporary:
        json.dump(summary, temporary)
    os.replace(temporary.name, CACHE)
    return 0


if __name__ == "__main__":
    sys.exit(main())
