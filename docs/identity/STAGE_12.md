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

## Second increment: encounter references and private checkpoint coverage

The shared encounter reference helper preserves the existing twenty-match window, numeric ordering, exact deduplication and malformed-input fallback. Canonical arrays bypass dictionary construction and sorting; settlement normalizes the prior window once and inserts the new event into a detached array. This does not change observation access, archive retention policy, suspicion formulas, reply baselines, RNG or simulation. No new saved fields or cache. The existing read and retain consumers use the same normalized references.

Exact local Godot 4.7.2 tests: 16/16 reference checks including 5,000 deterministic malformed/unordered inputs and detached-array invariants; benchmark of 1,300 filled windows (seven repeated timings per run) old/new median 52,247/16,706, 51,274/16,464, 56,073/17,571 microseconds (~3.1–3.2x on this operation only). This is an artificial data workload, not calendar simulation or whole-game performance. The prior 30-day save predates the new knowledge/inbox fields; no claim that those new ledgers were present in it.

The existing encounter memory regression initially reproduced a GDScript inference failure in the earlier inspected revision. Concurrent stage-7 commits fixed the type and expanded suspicion and reply logic; the optimization was reapplied without replacing those changes. Latest tested candidate memory blob cc026e7141f0b6e6bdedcf329ebc2dbc26eb9031, references 2d723ca01297c85c0ef28b08cc42e5d676bafb15, exact dependency blobs 68f56be1d65d2c7387de01bf33d0f3f1cfa146ee (encounters), 6beedf0e88df98bedb7a0ed868adb603fb6314c6 (suspicion), 72a1fd2779073cb0cc8229faaaa0b4411c9e199d (recognition), b4bb62c57720af4b05a008d9f56b486f7fd5043d (rating), existing test ad19bb7a2df9e79f56709ca91d05e9a25a67b4ff. 26/26 encounter-memory checks after the final rebase, no script errors. The test uses actual isolated modules and data fixtures, not a full game or combat engine.

Checkpoint diagnostics now compare optional observer-local knowledge, suspicion and rumor cooldown dictionaries and private LINK inbox per person, including presence/absence of roots and JSON-compatible contents. No private dialogue text is logged. Local expanded regression 25/25, including loss/mutation of private knowledge, encounter refs, suspicion, cooldown and inbox content/version; exact tested helper c7b2577193a89196a88e40e269248ac0b8d068b1. Calendar profile reports these ledger counts and nearest-rank p50/p95, start/last/highest sampled day-end memory (not process peak). Existing workflow's short gate includes the new reference and existing memory checks. Full profiler run and current-source import remain unexecuted.

GitHub direct clone still blocked by DNS. Latest published release observed nr-game-25914e0af4c0d1d663b2368fb1404890b09ec003 (2026-12-11 10:47:02Z), not current main. Four active runs and zero queued at the second runner inspection; no workflow dispatch tool available and no extra runner jobs started. No stage 12 completion claim: 12A.2, 12B and 12C remain open. No user save modified, balance changed or new gameplay simulation started.

## Third increment: real historical codec round trips and current build blockers

Exact shipping codec `22867a90a4d5956b3447ee6d51da8dd5e97ce138` and evidence scanner `ea41b3c7feb71ce959e624083123f7bd45ba67f8` run locally in Godot 4.7.2. The new explicitly local-only `tests/identity_historical_codec_test.gd` reads caller-supplied saves, writes unique temporary copies, independently verifies their UTF-8 SHA-256, parses the resulting JSON, compares day/population and private identity evidence, removes the temporary copies, and verifies that the input files are unchanged. No actual user save is uploaded, rewritten or normalized. Never auto-selects a save slot.

| Fixture | Day | Raw UTF-8 bytes | New compressed bytes | Format | UIDs | Stamps |
| --- | ---: | ---: | ---: | --- | ---: | ---: |
| Main | 30 | 88,040,555 | 11,327,754 | NRZ2 | 1,339 | 4,322 |
| Backup | 30 | 88,040,401 | 11,327,913 | NRZ2 | 1,339 | 4,322 |
| Pre-UID backup | 2 | 10,746,109 | 1,441,642 | NRZ1 | 1,044 | 177 |

42/42 checks across three files in 23.98 seconds; repeat main with extended checkpoint 14/14 in 14.58 seconds. All raw JSON bytes identical by SHA-256. Main codec read/write/verify/re-read in the first run: 718/793/376/709 ms (does not include JSON parsing or whole checkpoint). Peak process RSS for the three-file audit 3,216,656 KiB (~3.07 GiB); the audit temporarily holds two complete parsed careers, so this is not gameplay RAM and is a warning against simultaneous large-save audit jobs. The historical codec gate is manual/local, not an automatic CI task. Example on a checkout:

```sh
godot --headless --path . --script res://tests/identity_historical_codec_test.gd -- /path/to/copy.json
```

Checkpoint comparison now also checks private archive `dialogue_by_match` and pending selective LINK notices `link_disclosure_pending_v1`, including absent vs present and malformed root shape; no private contents in logs. 30/30 exact isolated checks passed; workflow expected count updated. New local fixture test and both checkpoint source/test blobs match their local Git hashes. Actual SaveManager normalization, live continuation, new identity state in historical files and crash recovery still require full current source. Codec compatibility subgate passed only.

Latest examined full Godot validation run 48770874650 (job 149934599026, commit d7d11e0) failed during independent production compilation: 13 of 284 scripts failed, including three direct parser roots (reserved `signal` in AIM HUB, reserved `breakpoint` in LINK sections, inferred `outgoing` in identity social events). These roots were also present in b3c5bd3, then independently fixed by concurrent changes verified in e436938. Do not overwrite those changes or infer a successful full compile from source inspection. Latest release observed nr-game-25914e0af4c0d1d663b2368fb1404890b09ec003 (2026-12-11 10:47:02Z), still behind main. Direct clone fails DNS. At initial inspection no active or queued runner jobs; available connector supports reruns but not workflow_dispatch, so no calendar run initiated, no CI jobs added. Stage 12 remains IN PROGRESS; 12A.2, 12B and remaining 12C gates not closed.
