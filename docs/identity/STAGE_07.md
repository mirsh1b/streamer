# Stage 7 — recognition, evidence and uncertainty

Status: 7A foundation implemented and isolated regression passed; stage 7 remains IN PROGRESS.

## Contract

- A suspicion compares two stable account UIDs in the knowledge of one observer person (human or NPC). An account is not a person; a nickname or slot cannot serve as a UID. The calling stage-6 permission boundary must authenticate the observer, account UIDs and provenance of each event. This module cannot establish authorization itself.
- `scripts/identity_recognition.gd` is a small data-only utility. `clue` creates a whitelisted canonical observation, `record` deduplicates exact events in a caller-owned list, and `summary` derives a read-only projection of evidence available up to a specified day. No additional persistent registry is introduced.
- Sources: observed match style, public match history, and actual shared-contact evidence. Supporting and counter-evidence remain separate. A conflicting version of the same event contributes nothing; its records remain available for review. Sources and counts are not calibrated probabilities. States UNKNOWN, POSSIBLE, MIXED and COUNTER_EVIDENCE never confirm ownership. Explicit disclosure/verification must come through stage 5; no hidden OVR, private owner, artificial shortlist or automatic sanction in this helper.
- Legacy investigation records in faceit_accounts.gd are not trusted as new evidence. Their indirect reveal uses private owner/skill and the existing confidence process; neither those records nor their UI are migrated or silently treated as verified by 7A. Existing gameplay behavior and balance are unchanged.

## 7A validation (2026-12-11)

Isolated Godot 4.7.2.stable.official.ed1daf0bf; `godot --headless --path <isolated-project> --script res://tests/identity_recognition_test.gd`. 28 checks, 0 failures, exit 0. Checks cover canonical pair ordering, observer isolation, identical hero/NPC API, duplicate/replayed observations, chronological projection, malformed rows, hidden-source rejection, stripping private fields, supporting/counter-evidence, contradictory event exclusion, deterministic output, JSON round-trip and read-only projection. Tested script and test Git blob hashes match main: 72a1fd2779073cb0cc8229faaaa0b4411c9e199d and 36090e55cbe0e98f8e3bab44ef1a01f9aee127b3.

No full-game startup, graphical captures, actual user save, source authentication test or world simulation was performed. Direct git clone is blocked by DNS in the execution environment. No GitHub Actions run dispatched; no simulation workload. This isolated fixture is not a claim about a new stable build.

## Remaining 7B production gate

1. Finish/verify stages 3–6 or obtain an explicit integration override. Use their shared, permission-filtered observation graph rather than a second store.
2. Connect real, settled encounter evidence (match-time account UID and observable performance/style), public account history and mutually visible contacts for both player and NPC. Audit source/event provenance and deduplication at the producing boundaries; do not infer owner/operator from names or hidden stats. Unknown or absent evidence must remain unknown.
3. Replace the old investigation shortlist, hidden OVR and automatic indirect reveal together, preserve dated explicit disclosures only when supported by stage 5, and quarantine ambiguous legacy clues without deleting evidence. No unapproved probability or gameplay balance changes.
4. Implement a localized evidence UI with sources, date, uncertainty and counter-evidence; no false confirmation or hidden identity leakage. Keep permissions across account sale, loan, switch, rename, retirement and save/load. Test actual player and NPC paths, real saves, and current stable candidate in Godot; capture comparable UI screenshots, check sparse storage/performance and record release evidence.

No prior stage is closed by this increment.

## 7B.1 — personal encounter projection and FACEIT panel (2026-12-11)

The stage-6 `identity_knowledge.gd` foundation now exists, but its person/name/disclosure events do not yet authorize arbitrary account comparisons or verify links. This increment uses the existing archived match as the source, without creating any competing persistent store. It is an on-demand projection only.

- `identity_encounters.gd` reads positive-day, complete 5v5 archive cards, requiring all ten unique stamped account UIDs and operators, matching recorded nicknames, and a frozen operator matching the requested observer. An unrelated history row cannot grant access. It returns scoreboard facts only; private operator/owner fields and hidden skill never reach the display. No lookup of today's owner, no backfilling legacy cards, no prehistory replay, no extra simulation.
- The common comparison API accepts the same history and observer parameters for the player and NPCs. Separate appearances with equal recorded map/role produce at most one weak supporting observation per map/role; simultaneous appearances oppose the hypothesis that one person operated both accounts in that match, not that they share an owner. No probabilities, automatic accusations, confirmation, sanctions or account/relationship mutations.
- `identity_recognition_ui.gd` replaces the legacy inquiry panel in `faceit_ui.gd` (profile and existing conversation entrypoints). RU/EN native controls, selector restricted to encountered account UIDs (only historical nicknames, dates and match references visible), separate similarity/coappearance metrics, dated explanations and a genuine unknown state. The human projection currently uses the existing last 20 active-account history entries; it does not scan the roster or all world matches. No storage limit is added. Direct message/friend controls remain. Legacy investigation evidence and old saved disclosures are preserved, not rendered as verified facts. The old ASK/motive actions are temporarily absent from this panel until permission-scoped disclosure is integrated.
- Existing legacy backend methods and moderation remain unchanged. In particular, legacy reports still consult old `revealed` records; do not claim that all old false confirmations are removed from internal moderation. The new comparison never supplies moderation evidence.

### Validation

Local isolated Godot 4.7.2.stable.official.ed1daf0bf; no career/world simulation or CI dispatch. Initial encounter test failed on JSON team numeric type (float vs int). Replaced typed-array membership with explicit numeric comparisons; final `identity_encounters_test.gd` 18 checks, 0 failures, exit 0. Native panel fixture `identity_recognition_ui_test.gd` 16 checks, 0 failures, exit 0 (real Godot controls with fake host, not full game). Covers authorization, both observer types, chronology, duplicate history, weak/counter evidence, corrupt stamps, JSON round-trip, no save mutation, Russian selection/clear, unknown target and private data exclusion in options. Git blob hashes checked against main: adapter a5a454eb1a59ac5c6314a88a725774a4a217c7ea, adapter test e2047a24a64f831cd564eab218c65957f9f92c4c, UI d76f369dbd658303d361feb577756a0137ada377, UI test 8e1bc310cc874015322bf40a97a2ce2f7747bda1. Production hook statically inspected at 6dddeff. No full-current-source or actual stable game capture, actual old-save migration, or full RU/EN layout audit. Git clone remains blocked by DNS.

### Remaining

Stage 7 remains IN PROGRESS. Integrate NPC autonomous recognition through the shared knowledge graph, stage-5 scoped voluntary disclosure and verified public/contact evidence; settle legacy investigation/moderation compatibility without changing sanction policy without agreement; account switching/history retention across transfers and long-term sparse knowledge; full current-source/game validation and real comparable captures. Neither a weak map/role match nor a simultaneous match proves permanent ownership. Earlier stages are not closed.
