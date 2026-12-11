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
