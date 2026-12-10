# Test results

Stage 1A, 2026-12-10: isolated minimal Godot project containing the exact new script and test, Godot 4.7.2.stable.official.ed1daf0bf (user-provided Linux engine). Three executions, each 21 checks, 0 failures, exit 0. Fixture checks: immutable read, active/retired persons, accountless person, distinct same-name persons, independent namespaced keys, account switch and rename, JSON round-trip, sale projection, NPC and player loan projections, invalid loan and duplicate UID exclusion, empty inventory, unnormalized and malformed data diagnostics.

Command: godot --headless --path . --script res://tests/identity_foundation_test.gd

This is not a full-game test: fixtures represent legacy inventory directly, without invoking real purchase, boost, roster or SaveManager methods. No actual save files or full game available locally; GitHub DNS resolution failed. Latest release reported by GitHub at initial check: nr-game-ef013266597f93a4d946dec68cd18627a5dc465c. Main was ahead of that release. No visual or performance changes; no capture or benchmark claimed. Full CI/game regression remains open.
