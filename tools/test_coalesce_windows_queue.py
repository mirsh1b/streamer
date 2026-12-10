import unittest
from unittest.mock import Mock
from coalesce_windows_queue import PATH, plan, reconcile, untouched_jobs, discardable_jobs

REPO = "owner/game"


def run(i, **changes):
    r = {"id": i, "run_number": i, "path": PATH, "event": "push", "head_branch": "main",
         "head_repository": {"full_name": REPO}, "head_sha": f"{i:040x}", "run_attempt": 1,
         "status": "queued", "head_commit": {"message": "ordinary change"}}
    r.update(changes)
    return r


class QueueTests(unittest.TestCase):
    def test_selects_only_ordinary_pending_or_queued_and_deduplicates(self):
        rows = [run(1), run(1), run(2, status="pending"), run(3, event="workflow_dispatch"),
                run(4, event="schedule"), run(5, run_attempt=2), run(6, status="in_progress"),
                run(7, head_commit={"message": "[pin-build]"}), run(8, head_commit={"message": "Pin fresh EXE"}),
                run(9, head_commit={"message": "[pin-visual]"}), run(10, head_branch="test"),
                run(11, path=".github/workflows/windows-stable.yml"), run(12, head_commit=None),
                run(13, head_repository={"full_name": "other/game"})]
        keep, old = plan(rows, REPO)
        self.assertEqual(keep["id"], 2)
        self.assertEqual([r["id"] for r in old], [1])

    def test_empty_and_single(self):
        self.assertEqual(plan([], REPO), (None, []))
        self.assertEqual(plan([run(1)], REPO)[1], [])

    def test_jobs_require_complete_never_started_list(self):
        self.assertTrue(untouched_jobs({"jobs": [], "total_count": 0}))
        self.assertTrue(untouched_jobs({"jobs": [{"status": "queued"}], "total_count": 1}))
        for jobs in ([{"status": "in_progress"}], [{"status": "completed", "conclusion": "success"}],
                     [{"status": "queued", "started_at": "2026-01-01"}]):
            self.assertFalse(untouched_jobs({"jobs": jobs, "total_count": len(jobs)}))
        self.assertFalse(untouched_jobs({"jobs": [], "total_count": 101}))
        self.assertFalse(untouched_jobs({}))

    def execute(self, changes=None, ancestry="ahead", jobs=None, apply=True, get_override=None):
        rows = [run(1), run(2)]
        state = {1: run(1), 2: run(2)}
        for i, patch in (changes or {}).items():
            state[i].update(patch)
        def get(i, jobs=False):
            if jobs:
                return job_payload
            return state[i]
        job_payload = {"jobs": [], "total_count": 0} if jobs is None else jobs
        cancel = Mock()
        count = reconcile(rows, REPO, get_override or get, lambda a, b: ancestry, cancel, apply, lambda s: None)
        return count, cancel

    def test_dry_run_and_apply(self):
        count, cancel = self.execute(apply=False)
        self.assertEqual(count, 1)
        cancel.assert_not_called()
        count, cancel = self.execute()
        self.assertEqual(count, 1)
        cancel.assert_called_once_with(1)

    def test_active_or_pinned_or_rerun_or_failed_replacement_is_protected(self):
        for changes in ({1: {"status": "in_progress"}}, {1: {"run_attempt": 2}},
                        {1: {"head_commit": {"message": "[pin-build]"}}},
                        {2: {"status": "completed", "conclusion": "failure"}},
                        {2: {"head_sha": "f" * 40}}):
            count, cancel = self.execute(changes)
            self.assertEqual(count, 0)
            cancel.assert_not_called()

    def test_unrelated_or_started_jobs_protected(self):
        for kwargs in ({"ancestry": "diverged"}, {"ancestry": "behind"},
                       {"jobs": {"jobs": [{"status": "completed"}], "total_count": 1}}):
            count, cancel = self.execute(**kwargs)
            self.assertEqual(count, 0)
            cancel.assert_not_called()

    def test_failed_export_can_be_pruned_but_successful_export_is_protected(self):
        for conclusion, expected in (("failure", 1), ("cancelled", 1), ("timed_out", 1), ("success", 0), ("skipped", 0)):
            jobs = [{"name": "export", "status": "completed", "conclusion": conclusion},
                    {"name": "linux-validation", "status": "queued"}]
            count, cancel = self.execute(jobs={"jobs": jobs, "total_count": len(jobs)})
            self.assertEqual(count, expected)
            self.assertEqual(cancel.call_count, expected)

    def test_failed_export_with_active_or_uncertain_jobs_is_protected(self):
        failed = {"name": "export", "status": "completed", "conclusion": "failure"}
        for other in ({"status": "in_progress"}, {"status": "queued", "started_at": "2026-01-01"},
                      {"status": "completed"}, {"status": "unknown"}):
            self.assertFalse(discardable_jobs({"jobs": [failed, other], "total_count": 2}))
        self.assertFalse(discardable_jobs({"jobs": [failed], "total_count": 2}))
        self.assertFalse(discardable_jobs({"jobs": [failed, failed], "total_count": 2}))

    def test_rechecks_run_after_jobs_query(self):
        old_reads = 0
        def get(i, jobs=False):
            nonlocal old_reads
            if jobs:
                return {"jobs": [], "total_count": 0}
            if i == 1:
                old_reads += 1
                return run(i, status="in_progress" if old_reads > 1 else "queued")
            return run(i)
        count, cancel = self.execute(get_override=get)
        self.assertEqual(count, 0)
        cancel.assert_not_called()


if __name__ == "__main__":
    unittest.main()
