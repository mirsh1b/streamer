# Game-wide stability audit — 2026-12-11

Scope: static review of current main, SaveManager disk/recovery path, browser routing/sidecar persistence, career planner and activity reservation rollback. No runtime execution, simulation, test or CI requested.

## Corrected

- Preserve the original uncompressed checkpoint before promotion of a newer verified compressed temporary save; normal backup rotation cannot recover the old format after promotion. Shared helper retains the existing one-time backup policy. No changes to save-size limits, schema, recovery precedence or compression.
- Slot summaries use the timestamp of the selected validated recovery file, not unrelated damaged or stale temp/backup timestamps. Continue/latest-slot selection no longer treats an invalid write as newer progress.
- Planner failed AIM admission uses the same rolling quota rollback as manual play. A failed duel does not consume an invisible activity entry. DM loop checks the whole next training step against the remaining planned minutes. Empty search range exits through the normal no-lobby wait without opening a human queue.
- Browser same-route redraws preserve stored scroll position. Sanitizer ensures internal home exists and clamps untrusted route index before integer conversion. Sidecar writer matches reader UTF-8 byte limit and refuses replacement on failed flush.

## Not verified

Actual build/compilation, disk interruption/recovery on Windows, historical player saves, planner cancellation/queue lifecycle, and browser scroll behavior require runtime validation. Existing game-design limits and match/economy rules are unchanged. This is a focused broadening of the audit, not a claim that every script or bug in the project has been examined. No new tests or simulations run.


## Matchmaking and market follow-up

- Manual search handles empty rating ranges; acceptance callbacks scoped to their generation. Role selection reserves rather than consumes NPC entries; match start revalidates account/roster before energy and queue claim. Planner checks the same identity.
- Refuse already archived result objects and missing essential scoreboard/round/score data before settlement. This is not a persistent exactly-once ledger. Manual settlement requests the existing near-term autosave.
- Skin listing validates current owner; swap rechecks quote after normalization before moving cash/items.
- Static review only; runtime, save, balance regression and compilation remain open. No tests, simulation, export or CI.


## Professional career / tournaments

- Block signing, self-buyout and loan start while a human official map is pending. Reject a same-club transfer instead of recording a fictitious fee; use renewal for extensions. Salary accrual never predates the contract start. Clocked manual pro lineups exclude already selected opponents; duplicate participant identities reject before simulation.
- An orphan/finished-event pending series is retained in recovery_series without settlement, allowing other due matches to complete. Release only reservations matching that job's end and not shared with another pending map. Tournament final payout rejects already finished events and retained matching archived editions. No replay or fabricated results. Recovery may require manual review, especially for malformed reservations lacking scoreboard evidence.
- Reject nonfinite root numeric professional-career values through existing default normalization. No economy/rating formulas changed. Static source review only; Godot compilation, historical saves, actual tournament lifecycle and financial reconciliation unverified. No tests, simulation, export or CI.
