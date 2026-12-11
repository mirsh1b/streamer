"""Recognize a Windows-tested artifact, including the isolated inline fast lane."""
import json
import sys

INLINE_SMOKE = "Start exact exported EXE on isolated Windows"
EXPORT_STEP = "Import and export Windows x64 EXE"


def tested(payload):
    jobs = payload.get("jobs") if isinstance(payload, dict) else None
    if not isinstance(jobs, list) or payload.get("total_count") != len(jobs):
        return False
    if not all(isinstance(job, dict) for job in jobs):
        return False
    exports = [job for job in jobs if job.get("name") == "export"]
    smokes = [job for job in jobs if job.get("name") == "windows-smoke"]
    if len(exports) != 1 or len(smokes) != 1:
        return False
    export, smoke = exports[0], smokes[0]
    if export.get("status") != "completed" or export.get("conclusion") != "success":
        return False
    if smoke.get("status") != "completed":
        return False
    # The historical pipeline and full audit retain a second real Windows job.
    if smoke.get("conclusion") == "success":
        return True
    if smoke.get("conclusion") != "skipped":
        return False
    # A fast build can avoid acquiring another Windows runner only after the
    # actual isolated launch and all-script export step both succeeded.
    steps = export.get("steps")
    if not isinstance(steps, list) or not all(isinstance(step, dict) for step in steps):
        return False
    for name in (EXPORT_STEP, INLINE_SMOKE):
        matching = [step for step in steps if step.get("name") == name]
        if len(matching) != 1 or matching[0].get("status") != "completed" or matching[0].get("conclusion") != "success":
            return False
    return True


if __name__ == "__main__":
    try:
        valid = tested(json.load(sys.stdin))
    except (ValueError, TypeError):
        valid = False
    sys.exit(0 if valid else 1)
