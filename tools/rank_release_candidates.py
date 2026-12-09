"""Rank successful build candidates by actual main ancestry."""
import re
import subprocess
import sys
from pathlib import Path


def rank(rows, history):
    by_sha = {}
    for line in rows:
        parts = line.split()
        if len(parts) != 2 or not re.fullmatch(r"[0-9]+", parts[0]) or not re.fullmatch(r"[0-9a-f]{40}", parts[1]):
            continue
        run, sha = parts
        by_sha.setdefault(sha, []).append(int(run))
    for sha in history:
        for run in sorted(set(by_sha.get(sha, [])), reverse=True):
            yield f"{run}\t{sha}"


def main():
    history = subprocess.check_output(["git", "rev-list", "--topo-order", "origin/main"], text=True).splitlines()
    print("\n".join(rank(Path(sys.argv[1]).read_text().splitlines(), history)))


if __name__ == "__main__":
    main()
