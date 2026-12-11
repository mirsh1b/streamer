# Known issues / gates

- Current LINK private dialogs use current FACEIT state; planned stage 3.
- Current account investigation uses hidden OVR/true owner information; planned stages 5–7.
- Current storage uses legacy person IDs and account slot IDs in several graphs; planned stable UID migration.
- Stage 1A snapshot is internal, derived, not a fully validated registry or a replacement for save normalization. Incomplete/malformed input and legacy active-loan repairs need real integration tests. No active consumers until stage 1B/1C passes.
- Full local checkout and PCK startup blocked by GitHub DNS failure. CI and full-game validation not yet confirmed.
- Main is actively changing from parallel work; use current head and non-forced updates.

- 1B.1 prevents reallocation of known historical serials after counter loss. Unknown history, already duplicated UIDs, invalid/missing UID semantics, save lifecycle and transaction boundary integration remain open. No automatic ownership inference or UID rewrite.
- 1A workflow runs cancelled; 1B integration test is authored, not locally executed. Full source and current stable PCK unavailable in local environment.

- 1B.2a detects known ambiguity and can explicitly materialize missing fields in isolated normalized fixtures, but does not automatically repair conflicting UIDs. Historical references outside scanned ledgers, malformed nested evidence, real save migration and transaction tests still need verification. Do not treat ready as universal proof of historical identity.
- Latest published PCK can be obtained from Actions embedded Windows executable; graphical menu baseline now verified. Current main has no verified stable build containing identity changes. Previous CI was cancelled; direct clone still blocked.

- 1B.2b: published 603 is hundreds of commits behind main. Do not use it as current-build evidence. Direct clone remains unavailable, but the PCK can run actual lifecycle methods with test-only identity overlay. Dedicated CI has been added; current-main execution and real player historical saves remain open. No automatic migration enabled. Known nested ledger and moderation checks are conservative; broader history/reference scope and production backup policy remain to be validated.

- Raw v5 protection retains the first affected save before normalization; it is not a per-version backup and does not resolve conflicts. A corrupt existing protection copy causes loading to stop, consistent with the existing migration backup policy. Full candidate load against build 603 is incompatible with newer DARKNET APIs; mixed-PCK exact guard and deletion tests passed, current checkout load test still pending. No user historical save provided or altered.

- User-approved deferral: stage 1B.2b historical save/current checkout verification and 1C remain open. No automatic UID materialization. Stage 2A records internal evidence, not proof of public identity; NPC settlement still addresses slots, and current full checkout/CI, exact live/rematch hooks, historical reference scanning for the new archive, compacted prehistory and long-run memory overhead remain open. Old unstamped records are not reconstructed.

- 2B.1: explicit match evidence now reserves known serials and blocks ambiguous missing-field materialization. Missing fallback with matching private history may trigger existing one-time raw-save protection (conservative, not proof of corruption); large historical archive load overhead and real user saves still need verification. Current release 921 is near main, but new code tested via exact candidate source/overlay, not a freshly exported candidate. Ordinary/LIVE NPC guards exist; background settlement and replay/recovery of valid delayed matches remain open. No retroactive identity reconstruction.

- 2B.2a: old background-day path demonstrably accepted changed UIDs. New preflight/diagnostic recovery helper tested; current-source production day regression pending. Recovery is not a replay queue; future reconciler must verify ownership/operator chronology, calculate/commit once and avoid duplicate side effects. Rare unresolved results are intentionally retained without a size cap; growth under repeated corruption and eventual retention/reconciliation policy remain open. No user save modified. Previous 2B.1 CI stopped on stale expected test count, not a failing session assertion; later tests remain unverified until rerun.

- 2B.2b partial: repeat background retention is now deduplicated and malformed numeric/stamp fields are rejected before settlement. This is not a transaction ledger or automatic recovery. Distinct outcomes for a job are retained for review; safely settling a delayed valid result exactly once, actual historical saves, current-project regression and long-run overhead remain open.

- 2B.2b receipt preparation: the isolated helper can distinguish retained exact/conflicting outcomes and unproven history. It is not connected to the production settlement or archive prune path. Current card linkage only verifies the day; full archived match/stamp linkage and a stable logical job identity independent of mutable nickname/owner presentation still need validation. Missing/pruned receipts do not permit replay. Actual exactly-once settlement, partial effects/save boundaries, real historical saves and performance remain open. No new CI or career simulation started in this increment.

- 2B.2b: same-pass equivalent-record repair, owner check, in-pass duplicate rejection and completed-day watermark implemented and locally validated. No automatic replay of historical quarantined matches; a fully completed day does not rerun to recover them. Contract instance identity, interruption between individual side effects, concurrent passes, user historical saves and long-run load/memory overhead require follow-up. Broad UI workflow failures documented in TEST_RESULTS; full current checkout regression for this patch pending.
