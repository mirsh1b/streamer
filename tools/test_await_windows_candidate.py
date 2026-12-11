import unittest
from unittest.mock import Mock
from await_windows_candidate import WORKFLOW, wait_for_candidate


class CandidateWait(unittest.TestCase):
    def setUp(self):
        self.repo = "example/game"
        self.sha = "a" * 40
        self.row = {"id": 123, "path": WORKFLOW, "head_branch": "main", "head_repository": {"full_name": self.repo}, "head_sha": self.sha, "status": "completed", "conclusion": "success"}
        self.sleep = Mock()

    def test_completed_success(self):
        self.assertEqual(wait_for_candidate("123", self.repo, Mock(return_value=self.row), self.sleep), self.sha)
        self.sleep.assert_not_called()

    def test_waits_until_parent_finishes(self):
        read = Mock(side_effect=[dict(self.row, status="in_progress", conclusion=None), self.row])
        self.assertEqual(wait_for_candidate("123", self.repo, read, self.sleep), self.sha)
        self.sleep.assert_called_once_with(3)

    def test_invalid_id(self):
        for value in ("", "0", "../123", "abc", "123?x=1"):
            read = Mock()
            with self.assertRaises(ValueError):
                wait_for_candidate(value, self.repo, read, self.sleep)
            read.assert_not_called()

    def test_untrusted_sources(self):
        for change in ({"id": 999}, {"path": "other.yml"}, {"head_branch": "dev"}, {"head_repository": {"full_name": "other/game"}}, {"head_sha": "invalid"}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                wait_for_candidate("123", self.repo, Mock(return_value=dict(self.row, **change)), self.sleep)

    def test_failed_or_cancelled_not_publishable(self):
        for result in ("failure", "cancelled", "skipped", None):
            with self.subTest(result=result), self.assertRaises(ValueError):
                wait_for_candidate("123", self.repo, Mock(return_value=dict(self.row, conclusion=result)), self.sleep)

    def test_bounded_wait(self):
        read = Mock(return_value=dict(self.row, status="in_progress", conclusion=None))
        with self.assertRaises(TimeoutError):
            wait_for_candidate("123", self.repo, read, self.sleep, attempts=3)
        self.assertEqual(read.call_count, 3)
        self.assertEqual(self.sleep.call_count, 2)


if __name__ == "__main__":
    unittest.main()
