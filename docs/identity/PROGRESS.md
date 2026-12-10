# Progress

Current: stage 1 — IN PROGRESS.

- [x] 1A: audited current storage conventions and added internal read-only identity snapshot + isolated regression test.
- [ ] 1B: UID lifetime, normalization and migration (in progress).
  - [x] 1B.1: high-water repair module with isolated tests; hook in existing slow Accounts.state normalization and integration CI test authored. Full integration gate still pending.
  - [ ] 1B.2: missing/duplicate UID handling, transaction boundaries, historical references and real career saves.
    - [x] 1B.2a: offline audit, conservative missing-field materialization and 33 isolated fixture checks; no automatic save migration.
    - [ ] 1B.2b: real lifecycle and historical evidence (in progress). Nested ledger/loan-index/moderation checks implemented; 100-NPC lifecycle fixture exercised via published PCK and real SaveManager. Current-main dedicated CI and actual historical user saves still unverified; automatic UID migration remains disabled. Raw v5 save evidence protection is now connected to SaveManager before normalization; exact candidate method and slot deletion tested in mixed PCK. Full current-project load gate pending.
- [ ] 1C: full source/project regression, actual save/load round trip, stable PCK and Godot game verification.
- [ ] Stages 2–12 (see MASTER_PLAN.md).

Next session: check the dedicated Identity lifecycle validation workflow (including the raw save guard); continue 1B.2b, not stage 2. Obtain historical saves and finish current-source integration validation. Latest published build 603 was downloaded via Actions and opened to menu in Linux Godot; use the same artifact route for a fresh build containing the identity changes. Read current main again because unrelated patches are concurrent. Do not mark stage 1 complete from the isolated test. 1A introduced no save-format or gameplay changes; 1B.1 repairs only existing allocation counters.
