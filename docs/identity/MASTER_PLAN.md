# IDENTITY UPDATE — master plan

All stages are gated: implement, test the human and NPC paths under identical rules, verify save/load, repair regressions, commit without rewriting main. No simulation shortcuts, no balance changes without agreement. Visible changes require comparable in-game captures; do not claim a test or a completed stage without evidence.

| Stage | Scope |
|---|---|
| 1 | Identity foundation: stable keys, existing account UID audit, migration and save/load integration |
| 2 | FACEIT: account/owner/session/operator separation, immutable match attribution |
| 3 | Independent LINK registration, contacts, messages and presence |
| 4 | Distinguish account friends from person relationships |
| 5 | Privacy, verified links, selective disclosure |
| 6 | Observer-local sparse knowledge, no omniscient NPCs |
| 7 | Natural recognition, evidence and uncertainty |
| 8 | Darknet sale/loan integration and social consequences |
| 9 | Person reputation, HLTV, teams, community qualification |
| 10 | NPC dialogue, social events and secrets |
| 11 | Integrated visual rework, RU/EN and in-game comparison |
| 12 | Long-run simulation, migration, performance, regression and polish |

Stage 1 is split into 1A (read-only audit foundation), 1B (actual legacy normalization and UID invariants, integration with real save lifecycle), 1C (real career/save regression and stable build verification). User override 2026-12-10: begin stage 2 with the outstanding stage 1 checks explicitly deferred, not passed. Do not silently enable UID materialization; return to the deferred regression and historical save gates before final release. Read PROGRESS.md, ARCHITECTURE.md, DECISIONS.md, KNOWN_ISSUES.md and TEST_RESULTS.md before the next change.

User override 2026-12-11: proceed immediately to stage 3 while the remaining stage 2 recovery/chronology gates are deferred, not passed. Stage 3 is split into 3A independent registration and author identity, 3B independent contacts/direct messages and preservation of old account-bound evidence, 3C presence, navigation and full regression. Do not equate public account linkage with personal acquaintance; stage 4/5 still govern relationships and disclosure.
