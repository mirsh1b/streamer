import copy
import unittest
from unittest.mock import Mock
from published_queue_policy import idle_local_duplicate, prune_published, published_sha

SHA = "a" * 40
DIGEST = "b" * 64
REPO = "owner/game"


def release():
    return {"tag_name": "nr-game-" + SHA, "draft": False, "prerelease": False,
            "assets": [{"name": n, "state": "uploaded", "size": 50, "digest": "sha256:" + DIGEST}
                       for n in ("NextRound.exe", "NextRound.pck", "manifest.json")]}


def manifest():
    return {"commit": SHA, "files": {n: {"size": 50, "sha256": DIGEST} for n in ("NextRound.exe", "NextRound.pck")}}


def jobs():
    return {"total_count": 3, "jobs": [
        {"name": "dispatch-cloud", "status": "completed", "conclusion": "success"},
        {"name": "export", "status": "queued", "conclusion": None, "runner_id": 0, "runner_name": "", "steps": [], "completed_at": None, "started_at": "2026-12-11T05:25:58Z", "labels": ["streamer-windows-export"]},
        {"name": "linux-validation", "status": "completed", "conclusion": "skipped"}]}


def run(i=1, **change):
    return {"id": i, "run_number": i, "head_sha": SHA, "status": "queued", "event": "push", **change}


def automatic(row, repo):
    return repo == REPO and row.get("event") == "push" and not row.get("pinned")


class PublishedCleanup(unittest.TestCase):
    def test_exact_release_manifest_and_assets(self):
        self.assertEqual(published_sha(release(), manifest()), SHA)
        for change in ({"draft": True}, {"prerelease": True}, {"tag_name": "other"}, {"assets": []}):
            self.assertEqual(published_sha(dict(release(), **change), manifest()), "")
        for change in ({"size": 51}, {"state": "new"}, {"digest": "sha256:" + "c" * 64}):
            row = release()
            row["assets"][0].update(change)
            self.assertEqual(published_sha(row, manifest()), "")
        self.assertEqual(published_sha(release(), dict(manifest(), commit="c" * 40)), "")

    def test_real_queued_job_shape_even_with_started_at(self):
        self.assertTrue(idle_local_duplicate(jobs()))

    def test_active_assigned_or_completed_export_never_cancelled(self):
        for change in ({"status": "in_progress"}, {"runner_id": 12}, {"runner_name": "PC"}, {"steps": [{"status": "in_progress"}]}, {"status": "completed", "conclusion": "success"}, {"labels": ["windows-latest"]}):
            row = jobs()
            row["jobs"][1].update(change)
            self.assertFalse(idle_local_duplicate(row))

    def test_full_or_active_audit_and_unverified_dispatch_protected(self):
        for i, change in ((0, {"conclusion": "failure"}), (0, {"status": "queued"}), (2, {"conclusion": "success"}), (2, {"status": "in_progress"})):
            row = jobs()
            row["jobs"][i].update(change)
            self.assertFalse(idle_local_duplicate(row))
        self.assertFalse(idle_local_duplicate(dict(jobs(), total_count=4)))

    def execute(self, rows=None, ancestry="ahead", current=None, fresh=None, job_response=None):
        cancel = Mock()
        rows = [run()] if rows is None else rows
        def get(i, jobs=False):
            return job_response() if jobs and job_response else globals()["jobs"]() if jobs else fresh or run(i)
        count = prune_published(rows, REPO, get, lambda a, b: ancestry, cancel, current or (lambda: SHA), automatic, lambda msg: None)
        return count, cancel

    def test_only_covered_idle_ordinary_push(self):
        count, cancel = self.execute([run(), run(), run(2, event="workflow_dispatch"), run(3, pinned=True)])
        self.assertEqual(count, 1)
        cancel.assert_called_once_with(1)
        for ancestry in ("behind", "diverged"):
            count, cancel = self.execute(ancestry=ancestry)
            self.assertEqual(count, 0)
            cancel.assert_not_called()

    def test_release_or_run_changed_before_cancel(self):
        for kwargs in ({"current": Mock(side_effect=[SHA, "c" * 40])}, {"current": lambda: ""}, {"fresh": run(status="in_progress")}):
            count, cancel = self.execute(**kwargs)
            self.assertEqual(count, 0)
            cancel.assert_not_called()
        changed = jobs()
        changed["jobs"][1]["runner_id"] = 22
        count, cancel = self.execute(job_response=Mock(side_effect=[jobs(), changed]))
        self.assertEqual(count, 0)
        cancel.assert_not_called()


if __name__ == "__main__":
    unittest.main()
