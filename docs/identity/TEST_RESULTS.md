# Test results

Stage 1A, 2026-12-10: isolated minimal Godot project containing the exact new script and test, Godot 4.7.2.stable.official.ed1daf0bf (user-provided Linux engine). Three executions, each 21 checks, 0 failures, exit 0. Fixture checks: immutable read, active/retired persons, accountless person, distinct same-name persons, independent namespaced keys, account switch and rename, JSON round-trip, sale projection, NPC and player loan projections, invalid loan and duplicate UID exclusion, empty inventory, unnormalized and malformed data diagnostics.

Command: godot --headless --path . --script res://tests/identity_foundation_test.gd

This is not a full-game test: fixtures represent legacy inventory directly, without invoking real purchase, boost, roster or SaveManager methods. No actual save files or full game available locally; GitHub DNS resolution failed. Latest release reported by GitHub at initial check: nr-game-ef013266597f93a4d946dec68cd18627a5dc465c. Main was ahead of that release. No visual or performance changes; no capture or benchmark claimed. Full CI/game regression remains open.

## Stage 1B.1 — 2026-12-10

Isolated Godot 4.7.2.stable.official.ed1daf0bf: identity_uid_migration_test.gd, 3 runs x 21 checks, zero failures, exit 0. Old allocator collision reproduced from the old counter/local-slot rule for both human and NPC. Tests cover transferred UIDs, sold account history, retired accounts, contract references, invalid UIDs, malformed counters, monotonicity, no account creation, exact non-counter preservation, idempotency and JSON round trip. Initial JSON equality failed because JSON numbers change types; corrected the test to compare two parsed JSON representations. Original identity_foundation_test.gd rerun: 21 checks, zero failures. These are isolated fixtures, not a full game or actual historical save.

Added full-project identity_uid_integration_test.gd using actual Schema.normalize, Accounts.state and paid human/NPC registration, and registered both tests in Godot validation. The integration test has not yet been executed locally: git ls-remote still fails with DNS resolution. Previous 1A CI runs were cancelled, not passed. Latest published release still nr-game-ef013266597f93a4d946dec68cd18627a5dc465c at check. Await actual CI and full save/game verification before completing 1B. No visual or gameplay changes; no full startup benchmark claimed.
