"""Bound automatic Windows recovery when only obsolete requests are active."""
from datetime import datetime, timedelta, timezone


ACTIVE = {"queued", "pending", "in_progress", "waiting", "requested"}
RECENT = timedelta(minutes=30)


def parked_scheduled_run(run, now=None):
    """An offline scheduled runner must not indefinitely block cloud recovery."""
    if run.get("event") != "schedule" or run.get("status") not in {"queued", "pending", "waiting", "requested"}:
        return False
    now = datetime.now(timezone.utc) if now is None else now
    try:
        created = datetime.fromisoformat(run["created_at"].replace("Z", "+00:00"))
        return created.tzinfo is not None and now - created >= RECENT
    except (KeyError, AttributeError, TypeError, ValueError):
        return False


def active_game_build(rows, same_game, now=None):
    """Keep a matching build or a recent request; don't wait forever on old snapshots."""
    now = datetime.now(timezone.utc) if now is None else now
    stale = []
    for run in rows:
        if run.get("status") not in ACTIVE or parked_scheduled_run(run, now):
            continue
        try:
            created = datetime.fromisoformat(run["created_at"].replace("Z", "+00:00"))
            if created.tzinfo is None or now - created < RECENT:
                return True
        except (KeyError, AttributeError, TypeError, ValueError):
            # Missing or unreliable metadata must never cause a duplicate.
            return True
        stale.append(run)
    for run in stale:
        sha = run.get("head_sha")
        if not isinstance(sha, str) or not sha:
            return True
        if same_game(sha):
            return True
    return False
