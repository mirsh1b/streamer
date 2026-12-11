"""Prune only idle automatic local duplicates covered by a verified Stable release."""
import re
import subprocess

SHA = re.compile(r"[0-9a-f]{40}")
DIGEST = re.compile(r"[0-9a-f]{64}")
QUEUED = {"queued", "pending"}


def published_sha(release, manifest):
    tag = release.get("tag_name", "")
    sha = tag.removeprefix("nr-game-") if tag.startswith("nr-game-") else ""
    if not SHA.fullmatch(sha) or release.get("draft") or release.get("prerelease") or manifest.get("commit") != sha:
        return ""
    assets = {}
    for item in release.get("assets", []):
        name = item.get("name")
        if name in assets:
            return ""
        assets[name] = item
    for name in ("NextRound.exe", "NextRound.pck", "manifest.json"):
        item = assets.get(name, {})
        if item.get("state") != "uploaded" or type(item.get("size")) is not int or item["size"] <= 0:
            return ""
        if name != "manifest.json":
            info = manifest.get("files", {}).get(name, {})
            digest = info.get("sha256", "")
            if info.get("size") != item["size"] or not isinstance(digest, str) or not DIGEST.fullmatch(digest):
                return ""
            if item.get("digest") and item["digest"] != "sha256:" + digest:
                return ""
    return sha


def idle_local_duplicate(payload):
    jobs = payload.get("jobs")
    if not isinstance(jobs, list) or payload.get("total_count") != len(jobs):
        return False
    if not all(isinstance(j, dict) for j in jobs):
        return False
    names = [j.get("name") for j in jobs]
    if names.count("export") != 1 or names.count("dispatch-cloud") != 1 or len(names) != len(set(names)):
        return False
    for job in jobs:
        name = job.get("name")
        if name == "export":
            # GitHub sometimes sets started_at to created_at even on an
            # unassigned queued job. Require actual no-runner/no-step evidence.
            if (job.get("status") not in QUEUED or job.get("conclusion") is not None
                    or job.get("completed_at") is not None or job.get("runner_id") != 0
                    or job.get("runner_name") != "" or job.get("steps") != []
                    or "streamer-windows-export" not in job.get("labels", [])):
                return False
        elif name == "dispatch-cloud":
            if job.get("status") != "completed" or job.get("conclusion") != "success":
                return False
        elif name in {"linux-validation", "windows-native-validation", "windows-smoke", "request-stable"}:
            if job.get("status") != "completed" or job.get("conclusion") != "skipped":
                return False
        else:
            return False
    return True


def prune_published(rows, repo, get, compare, cancel, current, automatic, log=print):
    published = current()
    if not published:
        log("No verified published Stable; retaining all Windows requests.")
        return 0
    count = 0
    seen = set()
    for row in rows:
        if not automatic(row, repo) or row.get("status") not in QUEUED or row["id"] in seen:
            continue
        run_id = row["id"]
        seen.add(run_id)
        try:
            if compare(row["head_sha"], published) not in {"ahead", "identical"}:
                continue
            if not idle_local_duplicate(get(run_id, jobs=True)):
                continue
            if current() != published:
                log("Stable changed during cleanup; retaining remaining requests.")
                break
            fresh = get(run_id)
            if (not automatic(fresh, repo) or fresh.get("status") not in QUEUED
                    or any(fresh.get(k) != row.get(k) for k in ("id", "head_sha", "run_number"))):
                continue
            if not idle_local_duplicate(get(run_id, jobs=True)):
                continue
            cancel(run_id)
            log(f"Cancelled idle duplicate local request {run_id}; covered by verified Stable {published}.")
            count += 1
        except (subprocess.CalledProcessError, KeyError, TypeError, ValueError, AttributeError) as exc:
            log(f"Retaining {run_id}: verification failed ({exc}).")
    return count
