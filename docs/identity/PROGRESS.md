# Progress

Current: stage 2 — IN PROGRESS (user-approved deferral of outstanding stage 1 gates).

- [x] 1A: audited current storage conventions and added internal read-only identity snapshot + isolated regression test.
- [ ] 1B: UID lifetime, normalization and migration (in progress).
  - [x] 1B.1: high-water repair module with isolated tests; hook in existing slow Accounts.state normalization and integration CI test authored. Full integration suite passed in CI 48735735814.
  - [ ] 1B.2: missing/duplicate UID handling, transaction boundaries, historical references and real career saves.
    - [x] 1B.2a: offline audit, conservative missing-field materialization and 33 isolated fixture checks; no automatic save migration.
    - [ ] 1B.2b: real lifecycle and historical evidence (in progress). Nested ledger/loan-index/moderation checks implemented; 100-NPC lifecycle fixture exercised via published PCK and real SaveManager. Dedicated full-checkout lifecycle/save tests passed in CI 48735735814; actual historical user saves remain unverified; automatic UID migration remains disabled. Raw v5 save evidence protection is now connected to SaveManager before normalization; exact candidate method and slot deletion tested in mixed PCK. Full current-project load gate passed in that CI.
- [ ] 1C: full source/project regression, actual save/load round trip, stable PCK and Godot game verification.
- [ ] 2: FACEIT identity and immutable match attribution.
  - [x] 2A: selected-profile match-time identity helper, human same-slot UID protection, private archive and production hooks authored; isolated and published-PCK helper tests passed. Dedicated full-checkout CI 48578666142 passed on 2A commit.
  - [ ] 2B: symmetric NPC settlement/session validation and historical UID reference audit.
    - Existing parallel main changes already added ordinary/LIVE NPC session checks, bounded recovery and private-evidence retention for compacted v2 prehistory; audit their remaining edges separately.
    - [x] 2B.1: historical match-stamp evidence scanner, allocation-counter protection and conservative missing-field audit; exact new modules tested with released build 921. Full-checkout CI 48733791332 stopped on an outdated count; subsequent CI 48736566798 passed the complete suite on 9b01a98.
    - [ ] 2B.2: background settlement and recovery (in progress).
      - [x] 2B.2a: preflight helper, production loop guard and preservation of rejected compact results/original jobs authored; helper tested against build 921 and old full-day regression reproduced. Subsequent full-checkout CI 48736566798 passed the 10-check day gate on 9b01a98.
      - [ ] 2B.2b: reconcile legitimately delayed/conflicting results without replay or double settlement; verify save/load, prehistory and long-run overhead.
        - Recovery record deduplication and malformed-result preflight implemented; exact candidate tested on published build 921 (16 checks x 3). Dedicated CI 48736566798 passed the full suite on 9b01a98; newer head and actual single-settlement reconciliation remain open.
        - Isolated receipt preparation helper and 20-check fixture added; existing local data-only run passed. No production wiring, replay, or real transaction/save proof yet.
- [ ] Stages 3–12 (see MASTER_PLAN.md).

Next session: verify new dedicated CI and continue 2B.2b historical reconciliation design, including chronology and safe transaction boundaries. Do not start stage 3 or enable automatic UID materialization. Stage 1 historical user saves/final regression and long-run overhead remain open.
