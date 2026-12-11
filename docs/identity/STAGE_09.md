# Stage 9 — person reputation, HLTV, professional teams

Status: **9A IN PROGRESS**, assigned independently by the user on 2026-12-11. Earlier global gates remain open. No stage is marked complete.

## 9A — official match attribution

- Existing HLTV rows use stable person IDs. Explicit account/slot namespaces are not professional identities. Do not map unknown IDs using nicknames or current account ownership.
- `identity_pro_evidence.gd` validates ten distinct participant IDs, five per side, finite nonnegative recorded ratings and, when supplied, the exact selected lineups. Opaque legacy person IDs remain accepted; a valid-looking opaque ID alone is not proof of roster ownership.
- Both production official-map paths supply their selected lineups to `ProStats.record`. Annual cup awards use the same gate before any partial award credit. Valid results keep the original scoring, rating, career and trophy formulas. No new random draws or match simulations, no account UID migration or public disclosure.
- This is a gate for HLTV and annual award publication/credit, not a transaction guard for all club/career settlement effects. Invalid board handling outside these two ledgers, historical ambiguity and idempotent settlement remain open. No legacy rows are rewritten.

## Verification

Godot 4.7.2 from the supplied Linux ZIP. Local isolated project: exact helper and test scripts, plus exact extracted production methods ProStats.state/record and AnnualAwards._player/track_map (no full project or PCK). Final two runs each: 20 evidence checks and 10 method integration checks, zero failures (60 final checks). Tests exercise same-nickname distinct people, account/UID/slot rejection, invalid ratings, swapped sides, no partial writes, symmetric human/NPC credit, accountless person, JSON round trip. Initial helper and integration runs also passed. Direct repository clone unavailable (GitHub DNS failure); no new GitHub runner dispatch or duplicate simulation. Full source compilation, real match execution, SaveManager disk round trip, production lineup hooks and current export remain unverified. These tests are not a completed stage gate.

## Remaining stage 9 work

1. Confirm production official result attribution end-to-end for human and NPC lineups, including a signed-in alt, account sale/loan, no FACEIT account, legitimate substitute and save/reload.
2. Separate account recognition from person reputation. Current Respect.breakdown uses account ladder/honors/followers and distinct human/NPC career inputs; human primary account scoring can still depend on transferred account stats. Stable UID/verified operator evidence from earlier stages must be available before changing attribution. Do not retroactively grant or erase fame using nickname/current holder. Preserve the fixed streamer audience reference.
3. Reconcile community qualification and scouting: current Pro.assessment uses human primary-account exposure, skill, form and weighted respect; ClubMarket._find_candidate uses separate NPC Elo/skill gates and respect bonus. The formulas and thresholds differ. Do not unify by silently changing balance: document and obtain agreement on qualification policy and use validated person evidence for both paths.
4. Audit club roster/contracts, historical HLTV and awards for ambiguous IDs and transfer/retirement edges; verify actual save/load and full current-source regression. Only after these gates, integrate permission-filtered public reputation/qualification presentation and capture comparable in-game visuals. Stage 9 remains open until these gates pass.
