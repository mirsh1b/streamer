"""Player-facing release notes from the exact tested source tree, never git log."""
import datetime
import json
import re
import subprocess
import sys

ROOT = "data/release_news/"
MAX_ENTRIES = 100
CATEGORIES = {"Игра", "Карьера", "FACEIT", "LINK", "Интерфейс", "Производительность", "Лаунчер"}
NAME = re.compile(r"(\d{4}-\d{2}-\d{2})-[a-z0-9][a-z0-9-]{0,63}\.json\Z")
CYRILLIC = re.compile(r"[А-Яа-яЁё]")


def clean_text(value, limit):
    return (isinstance(value, str) and 0 < len(value) <= limit
            and value == value.strip() and value.isprintable()
            and CYRILLIC.search(value) is not None)


def parse(path, raw):
    filename = path.removeprefix(ROOT)
    match = NAME.fullmatch(filename)
    if not match or len(raw) > 4096:
        raise ValueError("Invalid name or oversized note")
    date = match.group(1)
    if datetime.date.fromisoformat(date).isoformat() != date:
        raise ValueError("Invalid date")
    item = json.loads(raw)
    if not isinstance(item, dict) or set(item) != {"category", "title", "body"}:
        raise ValueError("Expected category, title and body")
    if item["category"] not in CATEGORIES or not clean_text(item["title"], 64) or not clean_text(item["body"], 180):
        raise ValueError("Invalid Russian headline, description or category")
    return {"id": filename[:-5], "date": date, **item}


def collect(sha):
    if not re.fullmatch(r"[0-9a-f]{40}", sha):
        raise ValueError("Expected exact source SHA")
    paths = subprocess.check_output(["git", "ls-tree", "-r", "--name-only", "-z", sha, "--", ROOT]).decode().split("\0")
    entries = []
    for path in sorted(filter(None, paths), reverse=True):
        if not path.endswith(".json"):
            continue
        try:
            raw = subprocess.check_output(["git", "show", f"{sha}:{path}"])
            entries.append(parse(path, raw))
        except (ValueError, TypeError, UnicodeError) as exc:
            # A malformed note is not a reason to block a working game release.
            print(f"::warning::Ignoring malformed release news {path}: {exc}", file=sys.stderr)
        if len(entries) >= MAX_ENTRIES:
            break
    return entries


def legacy_notes(entries):
    return "\n".join(f"{e['title']} — {e['body']}" for e in entries[:4]) or "Подробности этой сборки ещё не опубликованы."
