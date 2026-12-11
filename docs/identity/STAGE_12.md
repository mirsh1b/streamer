# Stage 12 — long-term simulation and optimization

Status: IN PROGRESS (12A preparation and measured optimization; 12B/12C blocked by prior unfinished stages and current-source full-game verification). No balance, NPC activity, simulation depth, RNG, match settlement, evidence retention or automatic UID migration changed.

## 12A: evidence reservation and historical save measurements

The allocator's slow normalization path previously built a complete provenance/diagnostics report and only used its UID keys. The new `reserved_uids` path shares the exact historical traversal (including damaged rows, inactive accounts, original recovery jobs, retired records, and explicit private match stamps), skips unnecessary provenance and duplicate-controller validation **only in the allocator**, and returns a set. Full audit and migration review still use `scan` unchanged in meaning. No cache invalidation or new persistent fields.

Read-only inspection of user-provided files (no upload, migration or mutation): all three NRZ1 payload checksums and JSON parsing succeeded.

| File | Game day | Raw bytes | Compressed bytes | Active NPCs | Private match stamp records |
| --- | ---: | ---: | ---: | ---: | ---: |
| career_1.json | 30 | 88,040,555 | 11,244,710 | 1,300 | 4,322 |
| career_1.json.bak | 30 | 88,040,401 | 11,244,612 | 1,300 | 4,322 |
| career_1.json.pre_identity_uid_v1.bak | 2 | 10,746,109 | 1,441,642 | 1,300 | 177 |

Main day-30 save retained 4,145 public cards and 177 compacted prehistory cards. Large root fields (compact UTF-8 JSON, approximate): NPC roster 41.7 MB, profile archive 21.6 MB, CYBERSHOKE 9.5 MB, moderation 7.7 MB. These are storage sizes, not RAM attribution or a justification to erase history. No full game load/normalization of these historical saves established.

Local Godot 4.7.2 isolated exact candidate: original scanner blob 52ce9ad48cecb55cf19ed2e6825eee8eb9744f15; candidate ea41b3c7feb71ce959e624083123f7bd45ba67f8; allocator dfc569ff9149c312964fcfe720b03e86007495b5. Evidence fixture projects only scanned fields from the actual day-30 save (6,091,058 bytes, 4,322 private stamp records), not a whole-career simulation. Full report equal to original scanner, exact reservation set parity (1,339 UIDs, zero scanner issues in this projection). Two 12-pair timing runs: old median 171,549 / 168,824 us; reservation median 62,853 / 60,824 us, approximately 2.73–2.78x faster on this operation only. No whole-game FPS, RAM or long-run speedup claimed. Exact allocator regression 21 checks, reservation parity 17 synthetic checks plus 5 real-fixture checks (22 total), checkpoint diagnostic 13 checks x2, zero failures. Original Godot project inaccessible by direct clone; no fresh exported candidate or full-checkout integration executed.

## 12B: controlled long-run profile

Extend the existing `core-simulation-profile` workflow rather than dispatch a second overlapping audit. Explicit workflow dispatch selects one duration: 7, 30 (default), 180 or 365 days; 25-minute measured calendar budget and existing hard runner timeout. Existing short equivalence gate precedes the calendar job instead of running in parallel. Optional identity checkpoints compare the live dictionary with the actual raw disk read at existing weekly/final saves: private stamp and receipt contents, both recovery ledgers, UID reservation set, allocator counters and completed-day fence. Compare JSON-compatible record values so integer/float reload differences do not trigger false alarms. No raw private evidence in logs. Output includes counts and scan durations alongside existing live/DM/midnight, save size/timing and memory metrics. Partial budget completion remains partial, never a successful full-duration result. This checks raw serialized persistence, not full migration or a resumed career.

Run locally on a full current checkout (example, not yet executed):
```sh
godot --headless --path . --script res://tests/core_year_profile.gd -- "" 7 1500 identity
```

Before dispatch: inspect queued/in-progress workflows and pin current revision; avoid parallel duplicate simulations. Initial inspection found 10 active GitHub runs, so no additional CI or career run was started. Do not start the existing multi-job active-career audit matrix merely to obtain a 30-day result. Estimates are provisional until a measured 7-day baseline exists: 7-day calibration within the configured 25-minute budget; derive 30/180/365 from measured p95 day cost plus save/load and startup overhead. A profile may hit the budget; do not infer completion. The full actual calendar must advance day by day without simulated shortcuts.

## Remaining acceptance gates

- [x] 12A.1 Read-only historical compressed save inspection and measured UID reservation optimization, exact isolated regressions.
- [ ] 12A.2 Full current checkout compile/regression including allocator integration, current release verification.
- [ ] 12B.1 Controlled real-calendar 7-day calibration, then 30 days; report p50/p95, save/read timing, actual completed days, memory growth, NPC and player effects.
- [ ] 12B.2 180/365-day profile, long-term retention/recovery review and deterministic equivalence; complete only after earlier identity stages are ready.
- [ ] 12C Actual historical save migration/load/resume and crash/recovery parity; no automatic replay or UID materialization before prior gates.
- [ ] 12C Integrated current-source and stable export/visual regression after stages 1–11 close. No new UI in this increment.
