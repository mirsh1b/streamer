# CPU and UI hot-path optimization — 2026-12-11

Scope: calendar time advancement, match economy, large career saving, LINK/DARKNET background work, clock UI. Started from main 041a6c24262b5b041c2909a984cd69b3ee0880ae. The preceding identity settlement-cache pass is documented in docs/identity/STAGE_07.md.

| Area | Source | Change and invariant |
| --- | --- | --- |
| Calendar | living_world.gd, career_calendar.gd | Find the next future personal slot directly instead of building and linearly deduplicating a boundary array every step. Read live slots again at every step because a retry or training completion can add a boundary. Public boundary enumeration still preserves first-occurrence order. No event or calendar tick removed. |
| Match engine | match_simulator.gd | Share the two pre-purchase team budget totals between automatic purchasing and round report. Non-pistol AUTO rounds previously scanned both five-player teams twice; now once each. Economy preview also shares its total with the policy. No changes to weapons, prices, decisions, RNG or round count. |
| Saves | save_manager.gd | Reuse the primary checksum freshly validated in the same writer invocation (including an explicitly promoted pending checkpoint) when rotating the backup. Independently hash the staged backup copy; mismatch stops the write with verified temp recoverable. Unknown or invalid primary keeps the previous validation/recovery paths. No format, precision, durability protocol or retention changes. |
| DARKNET | darknet_service.gd | Hoist pure daily capacity caps and order distance; compute worker forecast inputs lazily once for viable quote variants. All actual schedule slots, contract terms, bids, forecasts and ordering retained. |
| LINK | link_living_groups.gd | Count autonomous groups only if an actual candidate passes the deterministic founding roll; keep the same group cap, relationship checks, pruning and invitation conditions. No global cache. |
| UI | interface_ui.gd, main.gd | Derive common clock-button presentation once and update captions, hints, pressed/disabled state only when changed. Dead controls still removed; tooltips retain final text. No refresh-rate restriction or input suppression. |

New regression fixture: tests/hot_path_equivalence_test.gd compares direct personal boundary selection against the previous algorithm (including overlapping slots and a new retry), reuses versus recomputes team budgets, and checks enabled/disabled/custom tooltip text. The existing save, market, LINK and seeded round fixtures remain applicable.

Validation status: static review of source and GitHub commits only. No Godot compile, fixture execution, CI dispatch, calendar/match simulation or live FPS/CPU/disk benchmark requested or run. The reduction in operation counts is analytical, not a measured runtime improvement. The previous 256/256 identity checks do not certify these later changes. Before claiming end-to-end speed gains, run the focused equivalence/save/market/seeded engine checks and compare the same full careers at 5 and 10 years, with actual day progress logs, wall time, memory, distributions and UI frame times. Do not publish a release-news claim until validated. No changes to simulation population, balance or save history intended.

Remaining priorities: profile the actual calendar/settlement bottlenecks (especially evening official matches), match trace/native backend, compression/serialization and main-thread snapshots, social-market hot paths, and large-page render/layout work. This is a first cross-system optimization increment, not a complete performance overhaul.

## Follow-up: shared queue and candidate preparation

Base revision ef781788f2c1f0f3ac935ff62e7ed54f13fe99c1.

- Shared ranked queue: a cooperative arrival refresh uses one detached deep comparison snapshot plus shallow copies of the entries/cooldown dictionaries instead of two deep snapshots. The working refresh only inserts/removes entry rows and updates scalar fields; it does not edit existing row payloads or reservation objects. The live queue is still compared against the detached baseline before publication. Same-tick cleanup unchanged. The diagnostic queue_snapshot_copies now counts deep snapshots.
- LFG: precompute each candidate's exact existing deterministic sort key once, preserving the comparator and input order (including ties). Do not build/sort candidate keys when the group cap is already reached after processing existing offers.
- Account ladder: build the ordered primary profile list in one pass instead of filter followed by map; preserve the same primary, human and alias inclusion rules and subsequent sorting.
- NPC ranked arrival: reuse the existing pure time-of-day factor per queue scan; the arithmetic and native path are retained. The public wants_ranked API calculates the same factor independently for other callers. Mutable player inputs, availability, contract intent, queue entry and social checks are still read at their existing decision points. Category weights moved to a constant dictionary.

Static review only; no fixture execution, compile, simulation, FPS measurement or Actions dispatch in this follow-up. Reductions in snapshot count and deterministic key evaluations are source-derived, not measured speed gains. In particular, verify cooperative conflict/retry behavior, seeded LFG order, direct versus shared arrival intent and full match settlement before shipping. No claim about total career speed until the prescribed long-run comparison is performed.
