# Progress

Current: stage 1 — IN PROGRESS.

- [x] 1A: audited current storage conventions and added internal read-only identity snapshot + isolated regression test.
- [ ] 1B: UID lifetime, normalization and migration (in progress).
  - [x] 1B.1: high-water repair module with isolated tests; hook in existing slow Accounts.state normalization and integration CI test authored. Full integration gate still pending.
  - [ ] 1B.2: verify actual integration CI, missing/duplicate UID handling, transaction boundaries, historical references and real career saves. Never silently rewrite ambiguous UIDs.
- [ ] 1C: full source/project regression, actual save/load round trip, stable PCK and Godot game verification.
- [ ] Stages 2–12 (see MASTER_PLAN.md).

Next session: check identity UID integration CI; continue 1B.2, not stage 2. Read current main again because unrelated patches are concurrent. Do not mark stage 1 complete from the isolated test. 1A introduced no save-format or gameplay changes; 1B.1 repairs only existing allocation counters.
