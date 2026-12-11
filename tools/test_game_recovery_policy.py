import unittest
from datetime import datetime, timezone
from unittest.mock import Mock
from game_recovery_policy import active_game_build


class GameRecoveryPolicy(unittest.TestCase):
    def setUp(self):
        self.now = datetime(2026, 12, 10, 18, 0, tzinfo=timezone.utc)
        self.old = {"status": "queued", "created_at": "2026-12-10T16:00:00Z", "head_sha": "a" * 40}
        self.recent = dict(self.old, created_at="2026-12-10T17:50:00Z")

    def test_only_obsolete_requests_allow_recovery(self):
        for status in ("queued", "pending", "in_progress", "waiting", "requested"):
            self.assertFalse(active_game_build([dict(self.old, status=status)], lambda sha: False, self.now))

    def test_matching_old_build_and_recent_request_prevent_duplicate(self):
        self.assertTrue(active_game_build([self.old], lambda sha: True, self.now))
        compare = Mock(return_value=False)
        self.assertTrue(active_game_build([self.old, self.recent], compare, self.now))
        compare.assert_not_called()

    def test_uncertain_metadata_fails_closed(self):
        for value in (None, "invalid", "2026-12-10T16:00:00"):
            self.assertTrue(active_game_build([dict(self.old, created_at=value)], lambda sha: False, self.now))
        self.assertTrue(active_game_build([dict(self.old, head_sha=None)], lambda sha: False, self.now))

    def test_parked_scheduled_request_does_not_block_hosted_recovery(self):
        parked = dict(self.old, event="schedule")
        self.assertFalse(active_game_build([parked], lambda sha: True, self.now))
        self.assertTrue(active_game_build([dict(parked, status="in_progress")], lambda sha: True, self.now))
        self.assertTrue(active_game_build([dict(self.recent, event="schedule")], lambda sha: True, self.now))
        self.assertTrue(active_game_build([parked, dict(self.recent, event="workflow_dispatch")], lambda sha: True, self.now))

    def test_completed_runs_do_not_block(self):
        self.assertFalse(active_game_build([dict(self.recent, status="completed")], lambda sha: True, self.now))

    def test_future_timestamp_fails_closed(self):
        self.assertTrue(active_game_build([dict(self.old, created_at="2026-12-10T19:00:00Z")], lambda sha: False, self.now))


if __name__ == "__main__":
    unittest.main()
