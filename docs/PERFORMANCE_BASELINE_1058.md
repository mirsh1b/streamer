# Build 1058 — three-day optimization baseline (2026-12-11)

Published stable: ed6b869b09417a0ffe01ed93c8f5a1f9d247c5e3; Actions run 48775533198, artifact 16518991203.
Godot 4.7.2, Linux headless, GDScript fallback, AMD EPYC 9V74, five logical CPUs. Fresh career, seed 123456 after world initialization, 1300 NPCs. Three complete calendar days: 21.286136, 23.596417, 22.731505 s; simulation 67.614058 s, mean 22.538019 s. LIVE 40.294239 s, DM 22.297183 s, midnight 2.042679 s. 596 LIVE maps, 14751 rounds. Save snapshot 1.110918 s, full save 3.758761 s, reload 1.544698 s, 6301808 bytes. Peak RSS 1558012 KiB. Total including checkpoint 72.919396 s; process 113.37 s. These are historical local baseline values, not a current-main or Windows native benchmark.

First follow-up on 97700bfe9d9e39fb9bddd418d4948c04b88d19fe: freeze immutable DM weapon/style coefficients once, retain public fresh-dictionary API and unknown-loadout fallback; compute the deterministic arrival time curve once per roster fill, no mutable NPC decisions cached. Reuse fallback round site-cover terms for surviving defenders in original order; keep the native path and original public site_access method. Reuse formatted score in match chat without altering candidate ordering or RNG. No change to balance, time steps, populations, contact counts, ratings or chat frequency intended.

Validation: static source review only. No Godot compile, fixture execution, new simulation, CI dispatch or measured speedup in this follow-up, per user instruction. Before claiming improvement, compare the same three-day baseline with equivalent seed, hardware, runtime backend and instrumentation. Check exact match and DM outcomes and save/reload.

## Second follow-up — matchmaking and allocation hot paths

- FACEIT: defer the read-only deterministic NPC friend-group builder until a real party roll cannot be satisfied by an existing LFG group. Preserve the initial candidate sequence before pool mutation, both random draws, group choice order and eligibility. Skip only group searches that cannot fit even a two-person group. LFG builds its roster lookup only when a queued pair exists; empty group sets do not build a pool lookup.
- Rating V2: accumulate the same seven float contributions in the same order without an intermediate typed Array on each scoreboard update. Public component breakdown remains unchanged.
- CYBERSHOKE: allocate map, weapon and lifetime counter defaults only for first entries, preserving the existing values, totals and update order.
- The experimental native DM implementation from the parallel native-core work remains opt-in. No default feature-flag changes, no model changes. No tests, builds or benchmarks executed for this follow-up. Pending exact seeded outcome and timing comparison against build 1058.

## Third follow-up — availability and combat scratch storage

- DM availability passes its immediately verified empty commitment into routine_status, retaining the early rejection, all personal and retirement checks, and the later professional recheck. No cross-tick availability cache or stale result can survive. The default routine_status API still performs the full check.
- FACEIT fallback reuses a round-owned trade-weight array; it overwrites every living teammate weight before the same weighted RNG selection. Calls without scratch retain the original independent copy. Empty event metadata skips a no-op dictionary merge; defender kit presence exits on the first actual kit. All events, arithmetic and RNG draw order retained by design.
- DM weapon classification avoids slicing the weapon array. Source inspection only; no simulation, tests, compilation or build dispatched. Native flags unchanged. Actual speed and exact seeded parity remain unverified.

## Fourth follow-up — checkpoint RAM and clock UI

- Save codec: select existing NRZ2 bounded text encoding at 16 Mi Unicode code points, before any potentially 64 MiB UTF-8 allocation. Each existing frame remains bounded to 8 MiB. Release full UTF-8/compressed buffers before file flush when possible. This is a conservative memory/format-selection tradeoff; some formerly NRZ1 saves will use NRZ2 with different compression ratio. JSON content, full precision, SHA-256 verification, atomic rotation and recovery compatibility remain unchanged. The full JSON string and owned career snapshot still exist.
- Recovery: choose the primary/temp/backup order once after the writer is joined, retaining newer/equal timestamp temp precedence and fallback. No change to disk verification or backups. External simultaneous writers to a career path are not supported.
- Clock/queue UI: construct final status text and hints before assigning them; avoid repeated identical property writes on navigation, calendar labels, energy/fatigue bars, queue counts and level tiles. Continue reading actual state and updating at the existing cadence; no simulation tick removed or page refresh throttled.
- Static review only. No tests, build, simulation, actual RAM/FPS measurements or CI dispatch. Before release, compare exact save bytes/readback and corruption recovery (including Unicode NRZ2), and measure peak RSS, save duration and UI frame times on equivalent workloads.
