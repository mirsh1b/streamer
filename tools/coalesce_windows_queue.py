"""Remove obsolete automatic Windows requests without interrupting active jobs or valid exports."""
import argparse
import json
import os
import re
import subprocess
from published_queue_policy import prune_published, published_sha

PATH = ".github/workflows/windows-every-patch.yml"
QUEUED = {"queued", "pending"}
LIVE = QUEUED | {"in_progress", "waiting", "requested"}
NOT_STARTED = QUEUED | {"waiting", "requested"}
PIN = re.compile(r"\[pin[-_]|\bpin(?:ned)?\b", re.I)
SHA = re.compile(r"[0-9a-f]{40}")


def automatic(run, repo):
    message = (run.get("head_commit") or {}).get("message")
    return (run.get("path") == PATH and run.get("event") == "push"
            and run.get("head_branch") == "main"
            and (run.get("head_repository") or {}).get("full_name") == repo
            and run.get("run_attempt") == 1 and isinstance(message, str)
            and PIN.search(message) is None
            and isinstance(run.get("head_sha"), str) and SHA.fullmatch(run["head_sha"]) is not None
            and type(run.get("id")) is int and type(run.get("run_number")) is int)


def plan(rows, repo):
    eligible = {r["id"]: r for r in rows if automatic(r, repo) and r.get("status") in QUEUED}
    ordered = sorted(eligible.values(), key=lambda r: (r["run_number"], r["id"]), reverse=True)
    return (ordered[0], ordered[1:]) if ordered else (None, [])


def same_run(fresh, planned, repo):
    return automatic(fresh, repo) and all(fresh.get(k) == planned.get(k) for k in ("id", "head_sha", "run_number"))


def retained(fresh, planned, repo):
    return same_run(fresh, planned, repo) and (fresh.get("status") in LIVE or
        (fresh.get("status") == "completed" and fresh.get("conclusion") == "success"))


def untouched_jobs(payload):
    jobs = payload.get("jobs")
    return (isinstance(jobs, list) and payload.get("total_count") == len(jobs)
            and all(j.get("status") in NOT_STARTED and not j.get("started_at")
                    and not j.get("conclusion") for j in jobs))


def discardable_jobs(payload):
    if untouched_jobs(payload):
        return True
    jobs = payload.get("jobs")
    if not isinstance(jobs, list) or payload.get("total_count") != len(jobs):
        return False
    # Older workflows can remain queued even after their export failed. Their
    # remaining tests cannot produce a releasable EXE. Preserve successful
    # exports and any active job, and keep the original logs and artifacts.
    exports = [j for j in jobs if j.get("name") == "export"]
    if len(exports) != 1 or exports[0].get("status") != "completed" or exports[0].get("conclusion") not in {
            "failure", "cancelled", "timed_out", "startup_failure"}:
        return False
    return all((j.get("status") == "completed" and j.get("conclusion")) or
               (j.get("status") in NOT_STARTED and not j.get("started_at") and not j.get("conclusion"))
               for j in jobs)


def reconcile(rows, repo, get, compare, cancel, apply=False, log=print):
    keep, old = plan(rows, repo)
    if keep is None:
        return 0
    log(f"Retaining newest automatic Windows build {keep['id']} ({keep['head_sha']}).")
    cancelled = 0
    for candidate in old:
        # Fail closed on API errors, uncertain ancestry or missing metadata.
        try:
            if not retained(get(keep["id"]), keep, repo):
                log("Retained build changed or failed; stopping queue maintenance.")
                break
            if not same_run(get(candidate["id"]), candidate, repo):
                continue
            if compare(candidate["head_sha"], keep["head_sha"]) not in {"ahead", "identical"}:
                continue
            if not discardable_jobs(get(candidate["id"], jobs=True)):
                continue
            # Recheck both runs immediately before cancellation. GitHub has no
            # atomic compare-and-cancel API, so never select an active run.
            if not retained(get(keep["id"]), keep, repo):
                break
            fresh = get(candidate["id"])
            if not same_run(fresh, candidate, repo) or fresh.get("status") not in QUEUED:
                continue
            log(f"{'Cancelling' if apply else 'Would cancel'} obsolete Windows request {candidate['id']}.")
            if apply:
                cancel(candidate["id"])
            cancelled += 1
        except (subprocess.CalledProcessError, KeyError, TypeError, ValueError) as exc:
            log(f"Skipping {candidate['id']}: unable to verify safely ({exc}).")
    return cancelled


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="Cancel verified obsolete queued requests; default is dry-run.")
    parser.add_argument("--prune-published", action="store_true", help="Cancel only idle local duplicates covered by verified Stable.")
    args = parser.parse_args()
    repo = os.environ["GH_REPO"]

    def gh(*args):
        return subprocess.check_output(["gh", *args], text=True)

    rows = []
    for status in sorted(QUEUED):
        # --slurp produces one array of page objects; don't lose pages after 100.
        raw = gh("api", "--paginate", "--slurp", f"repos/{repo}/actions/runs?branch=main&event=push&status={status}&per_page=100")
        for page in json.loads(raw):
            rows.extend(page["workflow_runs"])

    def get(run_id, jobs=False):
        suffix = "/jobs?per_page=100" if jobs else ""
        return json.loads(gh("api", f"repos/{repo}/actions/runs/{run_id}{suffix}"))

    def compare(base, head):
        if base == head:
            return "identical"
        return gh("api", f"repos/{repo}/compare/{base}...{head}", "--jq", ".status").strip()

    def cancel(run_id):
        gh("api", "-X", "POST", f"repos/{repo}/actions/runs/{run_id}/cancel", "--silent")

    def current():
        release = json.loads(gh("api", f"repos/{repo}/releases/latest"))
        tag = release.get("tag_name", "")
        if not isinstance(tag, str) or not tag.startswith("nr-game-") or not SHA.fullmatch(tag.removeprefix("nr-game-")):
            return ""
        manifest = json.loads(gh("release", "download", tag, "--pattern", "manifest.json", "--output", "-", "--repo", repo))
        return published_sha(release, manifest)

    if args.prune_published:
        count = prune_published(rows, repo, get, compare, cancel, current, automatic)
        result = f"Idle automatic local duplicates covered by verified Stable cancelled: {count}"
    else:
        count = reconcile(rows, repo, get, compare, cancel, args.apply)
        result = f"Obsolete automatic Windows requests {'cancelled' if args.apply else 'eligible in dry-run'}: {count}"
    print(result)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
            summary.write(result + "\n")


if __name__ == "__main__":
    main()
