import contextlib
import io
import json
import os
import pathlib
import subprocess
import tempfile
import unittest
from release_news import collect, legacy_notes, parse


class ReleaseNewsTest(unittest.TestCase):
    def test_exact_tree_and_russian_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            previous = os.getcwd()
            try:
                os.chdir(tmp)
                def git(*args):
                    return subprocess.check_output(["git", *args], stderr=subprocess.DEVNULL).decode().strip()
                git("init", "-q")
                git("config", "user.name", "QA")
                git("config", "user.email", "qa@example.invalid")
                root = pathlib.Path("data/release_news")
                root.mkdir(parents=True)
                def put(name, title, body="Краткое описание для игрока."):
                    (root / name).write_text(json.dumps({"category": "Игра", "title": title, "body": body}, ensure_ascii=False), encoding="utf-8")
                put("2026-12-10-a.json", "Первое обновление")
                git("add", ".")
                git("commit", "-qm", "Internal English implementation details")
                old = git("rev-parse", "HEAD")
                put("2026-12-11-b.json", "Новое обновление")
                put("2026-12-11-invalid.json", "Internal commit")
                put("2026-12-12-long.json", "Слишком длинно", "я" * 181)
                git("add", ".")
                git("commit", "-qm", "Unrelated technical details")
                new = git("rev-parse", "HEAD")
                self.assertEqual([x["title"] for x in collect(old)], ["Первое обновление"])
                warnings = io.StringIO()
                with contextlib.redirect_stderr(warnings):
                    entries = collect(new)
                diagnostics = warnings.getvalue()
                self.assertIn("2026-12-11-invalid.json", diagnostics)
                self.assertIn("2026-12-12-long.json", diagnostics)
                self.assertEqual(diagnostics.count("::warning::Ignoring malformed release news"), 2)
                self.assertEqual([x["title"] for x in entries], ["Новое обновление", "Первое обновление"])
                self.assertNotIn("Internal", legacy_notes(entries))
                self.assertNotIn("Internal", legacy_notes([]))
            finally:
                os.chdir(previous)

    def test_limits(self):
        for name in ("2026-02-31-invalid.json", "2026-12-10-bad/path.json"):
            with self.assertRaises(ValueError):
                parse("data/release_news/" + name, b"{}")


if __name__ == "__main__":
    unittest.main()
