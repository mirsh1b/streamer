# Daily simulation progress

Open the running GitHub Actions job and expand the simulation step. Search for `DAY_PROGRESS`. Each JSON line records a real completed day, total target, percentage, process uptime, and scenario metrics. Example (illustrative, not measured):

    DAY_PROGRESS {"completed_days":1,"target_days":3,"progress_pct":33.33,"process_uptime_ms":120000,"maps":420}

The original daily/monthly reports, assertions, save/reload checkpoints and final completion markers remain unchanged. The new lines are progress, not a PASS verdict. Job summaries and downloaded artifacts may only be available after the step/job ends. Existing runs use their original commit and cannot acquire this instrumentation retroactively.

For future tests import the helper and call `Report.day(completed_days, target_days, metrics)` at the real completed-day boundary. Use phase identifiers for multiple scenarios; do not emit fake daily results for non-calendar tests. Use direct stdout streaming and retain logs even on failure. Do not start a duplicate test to obtain progress.
