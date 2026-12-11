"""Wait for a trusted Windows build before requesting Stable candidate selection."""
import argparse
import json
import re
import subprocess
import time

WORKFLOW = ".github/workflows/windows-every-patch.yml"


def wait_for_candidate(run_id, repo, read, sleep=time.sleep, attempts=30):
    if not re.fullmatch(r"[1-9][0-9]*", str(run_id)):
        raise ValueError("Invalid source run ID")
    for i in range(attempts):
        run = read(run_id)
        sha = run.get("head_sha", "")
        if (str(run.get("id")) != str(run_id)
                or run.get("path") != WORKFLOW
                or run.get("head_branch") != "main"
                or (run.get("head_repository") or {}).get("full_name") != repo
                or not isinstance(sha, str)
                or not re.fullmatch(r"[0-9a-f]{40}", sha)):
            raise ValueError("Untrusted Windows source run")
        if run.get("status") == "completed":
            if run.get("conclusion") != "success":
                raise ValueError("Windows source run did not succeed")
            return sha
        if i + 1 < attempts:
            sleep(3)
    raise TimeoutError("Windows source run did not finish in time; scheduled recovery remains available")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run_id")
    parser.add_argument("repo")
    args = parser.parse_args()

    def read(run_id):
        return json.loads(subprocess.check_output(["gh", "api", f"repos/{args.repo}/actions/runs/{run_id}"], text=True))

    print(wait_for_candidate(args.run_id, args.repo, read))


if __name__ == "__main__":
    main()
