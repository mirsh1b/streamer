import unittest
from unittest.mock import patch
import release_recovery as r

SHA = "a"*40
REPO = "example/game"

def run(number=1, status="completed", conclusion="failure", attempt=1, event="push"):
    return {"id":number,"run_number":number,"status":status,"conclusion":conclusion,
            "run_attempt":attempt,"head_sha":SHA,"head_branch":"main",
            "head_repository":{"full_name":REPO},"event":event,
            "created_at":"2026-01-02T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}

class Recovery(unittest.TestCase):
    def setUp(self):
        self.repo = patch.object(r,"REPO",REPO)
        self.repo.start()
        self.addCleanup(self.repo.stop)

    def test_published_no_duplicate(self):
        with patch.object(r,"published_launcher",return_value=SHA), patch.object(r,"same_launcher",return_value=True), patch.object(r,"dispatch") as dispatch:
            r.launcher()
            dispatch.assert_not_called()

    def test_active_no_duplicate(self):
        with patch.object(r,"published_launcher",return_value=""), patch.object(r,"same_launcher",return_value=False), patch.object(r,"runs",return_value=[run(status="queued")]), patch.object(r,"dispatch") as dispatch:
            r.launcher()
            dispatch.assert_not_called()

    def test_failed_retry_once(self):
        with patch.object(r,"api",return_value=run()), patch.object(r,"gh") as gh:
            r.retry(run())
            gh.assert_called_once_with("run","rerun","1","--failed","--repo",REPO)
            gh.reset_mock()
            r.retry(run(attempt=2))
            gh.assert_not_called()

    def test_missing_launcher_dispatch(self):
        with patch.object(r,"published_launcher",return_value=""), patch.object(r,"same_launcher",return_value=False), patch.object(r,"runs",return_value=[]), patch.object(r,"dispatch") as dispatch:
            r.launcher()
            dispatch.assert_called_once_with(r.LAUNCHER)

    def test_stable_recovery_and_no_rebuild(self):
        with patch.object(r,"runs",side_effect=[[run(conclusion="success")],[]]), patch.object(r,"release",return_value={}), patch.object(r,"ancestor",return_value=True), patch.object(r,"local_commit",return_value=False), patch.object(r.subprocess,"check_output",return_value=SHA+"\n"), patch.object(r,"dispatch") as dispatch:
            r.stable()
            dispatch.assert_called_once_with(r.STABLE)

    def test_stable_already_current(self):
        with patch.object(r,"runs",return_value=[run(conclusion="success")]), patch.object(r,"release",return_value={"tag_name":"nr-game-"+SHA}), patch.object(r,"ancestor",return_value=True), patch.object(r.subprocess,"check_output",return_value=SHA+"\n"), patch.object(r,"dispatch") as dispatch:
            r.stable()
            dispatch.assert_not_called()

if __name__ == "__main__":
    unittest.main()
