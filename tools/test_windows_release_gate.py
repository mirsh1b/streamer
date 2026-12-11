import copy
import unittest
from windows_release_gate import EXPORT_STEP, INLINE_SMOKE, tested


def job(name, conclusion="success", **extra):
    return {"name": name, "status": "completed", "conclusion": conclusion, **extra}


def payload(export, smoke):
    return {"total_count": 2, "jobs": [export, smoke]}


class ReleaseGate(unittest.TestCase):
    def setUp(self):
        self.legacy = payload(job("export"), job("windows-smoke"))
        self.fast = payload(job("export", steps=[job(EXPORT_STEP), job(INLINE_SMOKE)]), job("windows-smoke", "skipped"))

    def test_existing_two_job_release_remains_valid(self):
        self.assertTrue(tested(self.legacy))

    def test_fast_release_requires_actual_inline_startup(self):
        self.assertTrue(tested(self.fast))
        for conclusion in ("failure", "cancelled", "skipped", None):
            row = copy.deepcopy(self.fast)
            row["jobs"][0]["steps"][1]["conclusion"] = conclusion
            self.assertFalse(tested(row))

    def test_export_only_is_not_a_release(self):
        self.assertFalse(tested(payload(job("export"), job("windows-smoke", "skipped"))))
        self.assertFalse(tested(payload(job("export", steps=[job(INLINE_SMOKE)]), job("windows-smoke", "skipped"))))

    def test_full_smoke_failure_is_not_overridden(self):
        for conclusion in ("failure", "cancelled", "timed_out"):
            row = copy.deepcopy(self.fast)
            row["jobs"][1]["conclusion"] = conclusion
            self.assertFalse(tested(row))

    def test_unfinished_or_failed_export_rejected(self):
        for status, conclusion in (("queued", None), ("in_progress", None), ("completed", "failure")):
            row = copy.deepcopy(self.fast)
            row["jobs"][0].update(status=status, conclusion=conclusion)
            self.assertFalse(tested(row))

    def test_partial_or_ambiguous_jobs_fail_closed(self):
        for row in ({}, {"jobs": [], "total_count": 1}, {"jobs": [None], "total_count": 1}, {"jobs": self.fast["jobs"], "total_count": 3}, {"jobs": self.fast["jobs"] + [job("export")], "total_count": 3}):
            self.assertFalse(tested(row))
        row = copy.deepcopy(self.fast)
        row["jobs"][0]["steps"].append(job(INLINE_SMOKE))
        self.assertFalse(tested(row))


if __name__ == "__main__":
    unittest.main()
