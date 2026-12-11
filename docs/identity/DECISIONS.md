# Design decisions

Accepted direction: separate person, FACEIT account, LINK and darknet identity. Player and NPC follow the same rules. No balance or simulation simplification. Stable internal person ID survives zero accounts, transfers and nickname changes. Account statistics and followers belong to the account; personal ties remain with people. Keep current account and career mechanics intact during stage 1.

Stage 1A engineering choice: derived diagnostic snapshot rather than a second persistent ownership ledger, so no divergence or migration risk is introduced before integration. LINK/darknet keys are internal reservations, not registration. Do not expose private owner or holder information in public UI. Distinguish holder from actual match operator.

Open decisions: qualification rules for legitimately purchased high-Elo accounts; details of disclosure and verification; how legacy ambiguous relationship edges will migrate. Resolve before changing those systems.

Stage 1B.2a engineering decision: only absent UID fields may be materialized from existing fallback rules, and only with a clean batch audit. Preserve explicitly malformed values and ambiguous evidence for review; do not silently relabel, merge or delete accounts. The helper is opt-in until real-save and transaction validation; no balance or public identity change.

Stage 1B.2b: separate release baseline, overlay lifecycle verification and current-source CI. Never use a stale PCK as proof of a new feature. Add a dedicated identity-only workflow so unrelated main pushes do not intentionally cancel its regression gate. Keep production migration opt-in pending current-code and historical-save evidence.

Stage 1B.2b raw-save protection: connect read-only evidence detection before normalization, without activating automatic UID materialization. Reuse existing exact-byte, one-time backup convention and recovery ordering, and remove that backup on explicit slot deletion. Keep first affected snapshot, not a backup on every tick or load. Preserve pre-v5 policy. Full current checkout gate required before completing stage.

2026-12-10: user explicitly directed proceeding despite the blocked first-stage verification. Treat the remaining foundation gates as deferred technical debt; keep automatic migration disabled. Stage 2A choice: immutable match-time metadata captured from selected profiles/inventory and matching contract; store private evidence separately from public match cards. No new public identity knowledge, no balances or simulation shortcuts. Keep NPC settlement migration for 2B, with symmetric validation and recovery rather than silently dropping matches.

2026-12-11 stage 2B.1: use explicit historical match stamps as UID reservation evidence, not proof of current ownership. Missing-field ambiguity remains review-only; preserve known UID in partially damaged evidence and deduplicate diagnostic sources. Reuse existing load-time audit and allocator hooks; no additional permanent identity ledger, no simulation or balance changes. Previous dedicated CI success verified from actual logs; new full checkout gate still required.

2026-12-11 stage 2B.2a: quarantine the entire conflicting background match before per-match mutations; do not award partial Elo or record public history for unapplied results. Keep exact compact result plus original job for future verified reconciliation, without silent eviction or automatic replay. Normal simulation/selection/rewards unchanged. Only successfully settled maps contribute to totals. Update CI count gates to reflect expanded parallel tests.

2B.2b recovery preparation: deduplicate only equivalent retained evidence, not all outcomes sharing a seed. Use SaveManager-compatible JSON normalization to survive numeric type conversion; never erase old ambiguous evidence or mark a result settled just because a recovery token exists.

2B.2b receipt preparation: distinguish a completed-result receipt from a recovery fingerprint; do not make a missing receipt a replay authorization. Keep evidence private and tied to the existing match archive; avoid an unbounded independent history. Land the isolated helper and fixture without production wiring until full match linkage, transaction boundaries and gameplay integration are validated. No changes to balance, public identity or simulation behavior.

2026-12-11: recover equivalent detached records within the original synchronous settlement pass only, after validating unchanged legal owner/UID/operator and full group. Preserve original RNG, job order, score and all normal side effects. Keep same-pass UID/person claims and one completed-day watermark rather than a growing permanent receipt for each background map. Do not rerun completed days or replay quarantined results until historical chronology and atomic persistence can be proven. Existing old saves without a watermark retain scheduler behavior.
