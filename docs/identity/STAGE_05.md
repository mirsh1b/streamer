# Stage 5 — Privacy, verified links, selective disclosure

Status: IN PROGRESS (parallel assignment on 2026-12-11). Earlier stage gates are not declared passed. Work stays on existing account UID and LINK identity storage.

## 5A — current ownership gate

- LINK verification checks normalized inventory, legal owner and holder, exact slot/UID, duplicate UID, loan evidence, lock state and valid LINK identity. Uncertain evidence fails closed. No UID materialization, inference from nickname, or friendship-as-proof.
- The active signed-in human account is required for new private verification and publication. Existing public NPC adoption probability is unchanged. Reading consent is read-only. Private connection does not publish; hiding removes only public visibility, disconnecting removes verification and grants.
- Recheck at actual FACEIT/LINK navigation; unknown/unpublished connection is not represented as a confirmed hidden owner. Header age/team, person biography, reputation, schedule and person-only FACEIT tabs now have permission gates. Account match history and account social information stay separate.
- Current implementation supports the hero's inventory slots and NPC primary accounts. NPC alternate-account explicit verification and safe account-to-person navigation are still open; do not claim full symmetric production coverage.

## 5B — selective disclosure

- On an existing person's LINK profile, a new disclosure panel grants/revokes access to one owned, privately verified FACEIT account for that recipient's stable LINK UID. No automatic friendship/contact creation; no implicit public link.
- The existing account row stores a sparse `link_disclosure` map (recipient LINK UID -> exact FACEIT UID). NPC primary record stores the equivalent map and private marker. The same current ownership/recipient constraints apply; NPC APIs are explicit actions, not a new random policy. Existing NPC adoption stays unchanged.
- Revocation can remove existing grants even after the account becomes inactive; disconnect clears grants. Transfer/primary installation and alias projection remove private disclosure metadata. No grants are inferred for legacy friendships, and no new grants are carried through a sale/loan.
- Grant is current access, not an observer's historical knowledge or proof that the recipient read it. Stage 6/7 must consume permission-filtered projections and distinguish past disclosed evidence from current permission. NPC autonomous consent decisions are not implemented in this increment.

## Validation

Godot 4.7.2 supplied Linux engine, isolated project using exact source files (git blob hashes: foundation `c120002f5def201e3367e8ae7f1334b6f27b9138`, LINK identity `b3c9efd47a153b233b57dd39326784c74b42bad1`, privacy `458bdfd09b7c10a5488ec0fa4eeb14c72ed70251`, fixture `70fc56ecde02ffb9fccd9f31233dbc5afff7cf09`). First 29-check ownership suite passed, then final 60 checks passed twice. No script errors. JSON round trip, private/public states, wrong/inactive UID, revoked permissions, duplicate UID, malformed/active loan, account replacement, retired recipients, explicit NPC primary consent and selective recipient isolation covered. Not a real disk save or production sale/loan lifecycle test. No gameplay simulator, runner dispatch, new build or user save mutation. Full checkout blocked by GitHub DNS. UI and transfer wiring statically inspected only.

## Remaining completion gates

- Actual current-source compile/UI capture, both directions of navigation including stale browser history and profile previews, RU/EN rendering, consent revocation and save/load via SaveManager.
- NPC alternate account verification and per-account navigation without automatic owner lookup; independent NPC decision policy must use the same permission gate.
- Actual DARKNET sale, loan, return, account retirement/deletion and migration with old saves; verify no stale grant resurrection.
- Audit other public account surfaces and remaining hidden person attributes (including quick preview, talent/skill hints and investigation), then coordinate stage 6/7 observer evidence. No changes to existing investigation probability or game balance in 5A/5B.
- Confirm stage 3/4 prerequisites and full project regression before marking stage 5 done.

## 5C — second pass (source-only, runtime validation pending)

- Alternate account consent lives on the exact NPC inventory row, bound to current owner, slot and UID; current ownership, lock/loan state, valid LINK identity and recipient remain mandatory. No automatic public adoption for alts.
- LINK shows only permitted alternate accounts, and the explicit FACEIT ↔ LINK shortcuts recheck the account and consent at click time. An unlocked shortcut does not unlock unrelated person-only FACEIT attributes. No inference from alias text.
- An existing new FRIENDS account intent may share that exact account privately with the selected established friend. No added random roll, matchmaking/skill/economy changes or broadcast. Persist one decision per recipient/UID to respect revocation. This is a narrow first autonomous policy; other motives and primary-account decisions remain open.
- DARKNET loan metadata now strips recipient grants at checkout and return, including legacy return snapshots. Existing trade reconstruction creates fresh inventory rows without consent. No real transaction or disk save/load was executed.
- Static source review only at user request. No tests, gameplay simulations, builds or runner dispatch. Full project compile, stable graphical capture, real sale/loan/return, SaveManager disk round trip, browser history and remaining surface audit are outstanding. Stage 5 remains IN PROGRESS.

Static follow-up: existing UID-based NPC consent APIs now also accept unambiguous alternate accounts; an explicit disconnect suppresses subsequent automatic sharing even when no previous recipient exists. Read-only grant maps are rejected. No runtime validation performed.

## 5D — account preview and navigation (source-only)

- Quick preview suppresses internal OVR for other players; age and role require visible person identity. Alias general-profile routes are redirected to the account workspace; stale attribute tabs cannot bypass the permission gate. Rating anomaly uses observable stats rather than the hidden purchase flag.
- Return metadata between LINK and FACEIT records the exact alternate slot, UID and permitted owner; stale/revoked links are checked before navigation. No runtime tests, simulations, builds or graphical captures were run. Stage remains IN PROGRESS.

## 5E — real addressed requests and archive cleanup (source-only)

- A primary account may be selectively disclosed after an actual paired, read LINK message explicitly requesting that profile. Existing recent FRIEND relationship/trust/tension/cooldown is required. No extra random draw, invented contact, public publication or automatic alt disclosure. Repeated grants and explicit disconnection/revocation are guarded by UID-bound decisions. Delayed responses use the original paired question only. Exact RU/EN request phrases are deliberately narrow.
- New retired archive copies strip current consent and decision fields while retaining career/account history. Primary replacement removes UID-bound decisions. SaveManager uses the existing JSON transaction; no parallel save system or forced migration added.
- No runtime compilation, tests, simulations, runner dispatch, builds or graphical captures. SaveManager disk round trip, production sale/loan/return and remaining public surfaces still need validation. Stage remains IN PROGRESS.

Static 5E follow-up: alias projection now uses the shared consent scrubber so new and old primary decision fields cannot travel into a projected alias. LINK account cards distinguish private access from public publication and display account-specific level/ELO and match counts. The existing observer memory action remains separate; no grant implies an observation. Graphical validation remains pending.

## 5F — consent notice lifecycle (source-only)

- Pending selective notices are cancelled on disconnect, reconnect, sale/loan removal, slot promotion, account deletion and retirement. Only the affected subject/slot/UID is removed. Previously acknowledged evidence is deliberately preserved.
- Human account deletion uses copy-on-write pending notice cleanup in the existing staged save transaction; failed persistence cannot erase the live queue. Successful persistence adopts the staged queue including deletion of the last pending entry.
- Read-only own account rows reject consent mutation. No tests, builds, simulations or graphical runs performed; runtime validation remains outstanding.

Static 5F follow-up: private chat shows only currently granted accounts with nickname/level/ELO and a route to LINK, without acknowledging evidence just by rendering. A draft-only request shortcut uses the existing real message path and does not overwrite drafts or send automatically. Legacy pending notices whose exact slot/UID grant no longer exists are removed even if their recipient is offline; actual reading still uses full ownership authorization. No new relationship thresholds, gameplay rolls, tests, builds or graphical checks.

## 5G — exact-account delayed request resolution (source-only)

- A primary account request captures its exact currently eligible UID only on the NPC recipient's private incoming message at delivery. Immediate and delayed replies both recheck that UID, paired read receipt, restrictions and existing consent policy. Old unbound requests fail closed; a sale/loan/replacement cannot turn a pending question into consent for a different account.
- The original sender's message shows an explicit historical result (access granted / no new access), without storing the private target UID in that message. Actual current access still comes from the existing permission projection. Both local thread/feed copies receive the outcome, including after reload. Resolved requests cannot be replayed. Existing generic dialogue attention policy remains unchanged.
- No tests, builds, simulations or graphical runs performed; runtime validation remains outstanding.

5G follow-up: primary-account lifecycle invalidation clears delivery-time request UIDs in both materialized NPC inbox indexes, including when there are no pending disclosure notices. A loan followed by return of the same UID cannot revive an earlier unprocessed request; a fresh actual message is required. Human staged deletion still only changes the copy-on-write notice queue. Runtime validation pending.

5G person-local trust follow-up: primary requests may use the NPC recipient's existing LINK trust (same trust/tension and 30-day recency gates as competitive friendship), verified reciprocal paired read exchanges and both parties' restrictions. The alternative route applies to human and NPC contacts equally, does not import FACEIT friendships, does not award trust or roll a new chance. No claim that all relationship-growth paths are already symmetric; those remain stage 3/10 dependencies. No runtime tests.

## 5H — actual match-driven alternate consent (source-only)

- Removed automatic disclosure from daily alt intent selection. A recorded FRIENDS motive can now disclose only at real match settlement, with the selected friend on the same team, frozen subject slot/UID/operator/owner and friend operator/owner evidence. Ordinary, live NPC and daily batch settlement use their existing lobby snapshots. Generated history, unplayed plans, unknown/legacy stamps, loans and mismatched recipients cannot trigger new grants. Existing account selection and simulation balance unchanged.
- Both primary requests and autonomous alt disclosure respect existing two-way LINK mute/block restrictions without creating an inbox. Previously learned evidence is retained. No new random draws or trust points.
- No runtime tests, simulations, builds or graphical checks. In particular older source-only intent fixtures may need updates to use a settled stamped lobby; stage remains IN PROGRESS.

## Release audit — receipt path and visible profile regression

- Route explicit profile requests through the same authenticated receipt callback for visible reads, deferred first reads and delayed replies. Old or undated receipts cannot trigger new grants. Conflicting private request metadata in detached saved indexes fails closed. Existing grant/UID/restriction policy unchanged.
- Initialize the news front-page selection explicitly instead of leaving absent metadata when the default tab is clicked. The age UI regression now checks both undisclosed and explicitly published accounts; it does not restore age leaks.
- Source review against existing failed CI logs only. No new tests, builds or simulations executed; fresh Windows and focused identity checks remain required.

## Release audit — LIVE follows by account UID

- LIVE follow buttons, following feed and new-match notifications use the frozen account UID, not the operator ID or alias prefix. A follow does not reveal the operator's other accounts. Historical rooms without an identity stamp remain watchable but cannot create a follow. Age display additionally requires the same current account UID and existing disclosure permission.
- Legacy owner-based subscriptions migrate once to the original canonical primary UID; the original person list is retained as archival migration data. The old schema cannot identify which alternate was originally clicked, so no alternate or replacement account is inferred. Existing 40-account cap and match balance unchanged.
- Source review only; no test, build or simulation launched. Runtime save migration and GUI click verification pending.

LIVE/save follow-up: the shared disk writer now requests full-precision JSON float serialization for both explicit and background saves; compressed container and backup recovery logic unchanged. Added unexecuted regressions for independent alias subscriptions, replacement/transfer, legacy migration idempotence and full scoreboard replay (exact recursive numeric equivalence, no tolerance). UI regression targets the selected match's frozen UID. The existing replay failure is not considered resolved until rerun; old rounded saves cannot regain lost precision. Save size/write latency also need validation.

## Privacy audit — account presentation surfaces

- Shared physical-person presentation gate for public/account UI. Undisclosed primary and alias accounts no longer display owner age in generic profile-button tooltips/friend cards or private talent markers in ranked headers and roster cards. Matchroom tilt warning derives from observable account losses rather than hidden psychology. Procedural avatar fingerprints no longer directly encode person/alternate slot arithmetic. Original underlying portrait art and gameplay state retained.
- Static changes only, no runtime validation. Remaining audit includes account presence/detail and legacy social navigation; no claim of total privacy closure.

Privacy audit follow-up: ranked social presentation separates private scheduling/availability from visible account presence (exact frozen match UID, queue slot, generic offline for undisclosed personal activities). No admission checks changed. Legacy social account contacts require consent for LINK navigation and show account avatars; cross-platform AIM/DM buttons and callback revalidate person access. Matchroom possible-tilt derives from the newest three actual loss records (chronological history with won field). Remaining action reason text and historical routes require separate audit. No runtime tests.

Privacy audit — historical scoreboard routing: archive display uses recorded Elo, never a current-slot substitute, and historical roster cards use neutral nickname artwork instead of today's avatar or match totals. News and profile archive navigation requires an exact saved scoreboard and participant UID matching the present account. Without evidence, the click opens an immutable match-stat card; old prehistory remains readable. No identities or new knowledge emitted from archive evidence. This deliberately changes old unknown-UID links to archive-only, and the affected UI regression expectations need updating. Source review only.

Privacy audit — indirect public evidence: LIVE professionals filter consumes frozen public professional recognition instead of operator club membership, and friends filter confirms the exact current account UID. Public FACEIT friends directories do not fall back to personal career relationships. Purchased-account warnings use only observed rating/results with existing thresholds; the internal matchmaking predicate is unchanged. Matchroom stores a bounded observable loss streak in snapshots. Person-wide ban expiry is shown only for the human's own profile, with other accounts retaining generic suspension status and full enforcement. No new rolls or economy changes; runtime and performance validation pending.
