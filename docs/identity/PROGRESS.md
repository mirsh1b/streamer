# Progress

Current: stage 3 — IN PROGRESS (user-approved deferral of outstanding stages 1 and 2 gates).

- [x] 1A: audited current storage conventions and added internal read-only identity snapshot + isolated regression test.
- [ ] 1B: UID lifetime, normalization and migration (in progress).
  - [x] 1B.1: high-water repair module with isolated tests; hook in existing slow Accounts.state normalization and integration CI test authored. Full integration suite passed in CI 48735735814.
  - [ ] 1B.2: missing/duplicate UID handling, transaction boundaries, historical references and real career saves.
    - [x] 1B.2a: offline audit, conservative missing-field materialization and 33 isolated fixture checks; no automatic save migration.
    - [ ] 1B.2b: real lifecycle and historical evidence (in progress). Nested ledger/loan-index/moderation checks implemented; 100-NPC lifecycle fixture exercised via published PCK and real SaveManager. Dedicated full-checkout lifecycle/save tests passed in CI 48735735814; actual historical user saves remain unverified; automatic UID migration remains disabled. Raw v5 save evidence protection is now connected to SaveManager before normalization; exact candidate method and slot deletion tested in mixed PCK. Full current-project load gate passed in that CI.
- [ ] 1C: full source/project regression, actual save/load round trip, stable PCK and Godot game verification.
- [ ] 2: FACEIT identity and immutable match attribution.
  - [x] 2A: selected-profile match-time identity helper, human same-slot UID protection, private archive and production hooks authored; isolated and published-PCK helper tests passed. Dedicated full-checkout CI 48578666142 passed on 2A commit.
  - [ ] 2B: symmetric NPC settlement/session validation and historical UID reference audit.
    - Existing parallel main changes already added ordinary/LIVE NPC session checks, bounded recovery and private-evidence retention for compacted v2 prehistory; audit their remaining edges separately.
    - [x] 2B.1: historical match-stamp evidence scanner, allocation-counter protection and conservative missing-field audit; exact new modules tested with released build 921. Full-checkout CI 48733791332 stopped on an outdated count; subsequent CI 48736566798 passed the complete suite on 9b01a98.
    - [ ] 2B.2: background settlement and recovery (in progress).
      - [x] 2B.2a: preflight helper, production loop guard and preservation of rejected compact results/original jobs authored; helper tested against build 921 and old full-day regression reproduced. Subsequent full-checkout CI 48736566798 passed the 10-check day gate on 9b01a98.
      - [ ] 2B.2b: reconcile legitimately delayed/conflicting results without replay or double settlement; verify save/load, prehistory and long-run overhead.
        - Recovery record deduplication and malformed-result preflight implemented; exact candidate tested on published build 921 (16 checks x 3). Dedicated CI 48736566798 passed the full suite on 9b01a98; newer head and actual single-settlement reconciliation remain open.
        - Same-pass equivalent-record reconciliation and completed-day fence: full-checkout CI 48741449765 passed on df27751.
        - Hardened receipt proof binds actual archived card and private UID stamp; logical job key ignores presentation/owner fields. Exact candidate helper passed 24 checks x 3 against release 951; production preflight, post-settlement recording and archive pruning wired. Combined full-checkout CI 48747823636 passed on 2af4c3a; historical recovery/atomic persistence remain open.
        - Same-pass NPC boost/duo contract-instance fence and scalar recovery evidence implemented; 15 local data-only checks passed on build 1005. Full production wiring, real service lifecycle and cross-save chronology still require validation.
        - Runtime checkpoint boundary: block disk/queued snapshots throughout cooperative background settlement and the surrounding world advance; no runtime marker in durable saves. Local 26-check integration test x3 passed against release 988 with candidate guard wrappers; dedicated full-source CI 48760500246 passed on 2b98c75. Historical replay and all-calendar interruption handling remain open.
        - Private historical recovery audit and malformed receipt hardening implemented; 26 local data-only checks passed on release 1009. Audit does not replay or delete evidence; full current-source regression and actual old saves remain open.
- [ ] 3: Independent LINK identity, contacts, messages and presence.
  - [x] 3A: stable career-local LINK UID and nickname independent of FACEIT, existing human registration, implicit NPC identity preserved, public/group authorship and world initialization wired. Exact helper and both store candidates passed local 26+24 checks x3 on Godot/build 1009; full current checkout and graphical header regression pending.
  - [ ] 3B: independent LINK contacts, direct-message threads and reply memory, account-independent access and conservative legacy migration. Do not copy ambiguous FACEIT friendships as personal acquaintances.
  - [ ] 3C: presence/navigation, full save/load, symmetric human/NPC and UI regression.
- [ ] Stages 4–12 (see MASTER_PLAN.md).

Next session: verify 3A dedicated CI and proceed to 3B independent LINK contacts and private messages. Stage 2B.2b historical replay/contract chronology/all-calendar checkpoint gates and stage 1 historical saves remain deferred technical debt; no automatic replay or FACEIT UID materialization.

2B.2b checkpoint increment (3452dd9): move aggregate map/round credit into the synchronous per-match settlement slice before yielding; preserve same-day counters on receipt skips. Static source review only; current-source regression, interrupted-day scheduling/rest effects and disk recovery remain open. Stage remains IN PROGRESS.

2B.2b reconciliation increment (c20fb7e): verified already-settled results now reserve their frozen operator/account claims for the remainder of the pass; surplus worker results cannot index beyond scheduled jobs. No automatic replay. Static review only; runtime regression and interrupted-day persistence remain open.

### Stage 9 — parallel assigned work (IN PROGRESS)

- [ ] 9A: shared person/official-board validation wired to HLTV and annual awards; isolated method tests passed, full current-source production and save gates open. See [STAGE_09.md](STAGE_09.md). No earlier stage marked complete.
- [ ] 9B: verified person reputation, community qualification and symmetric team scouting; policy and earlier identity gates still open.

### Stage 8 — parallel assigned work (IN PROGRESS)

- [ ] 8A: DARKNET sale/loan identity boundary. Shared Trade._take invalidates outgoing holder LINK verification; human customer return metadata no longer restores old verification (b8f0421, f6cbbca). Explicit reconnection required after return; no changes to price, ELO, account history or personal LINK identity. Static source review only; symmetric sale/loan/return and save/load tests pending.
- [ ] 8B: observer-local social consequences, disclosure and account-versus-person graph policy; depends on stages 4–7. No automatic public exposure of private contracts or transactions. Earlier stages remain open.

- [ ] 9B.1: shared public professional dossier and conflict-aware current club display implemented, with separate checked/legacy map counts; isolated regression 92/92. Existing reputation/scouting formulas unchanged, visual and production verification still open.

Stage 8A increment: public LINK projections reject locked/contract accounts (82a4778); newly captured return metadata excludes old verification (4bea5b5); trade busy check resolves human lobby aliases to their operator (4205008). Shared loan_account guard requires matching UID, slot, lock and executor/client separation before progress, sanctions or settlement (99bdc41). Inconsistent loans remain unresolved rather than automatically transferred. Static review only; legacy contract compatibility and runtime lifecycle gates remain open. No balance change or new simulation.

### Stage 11 — assigned parallel interface work (IN PROGRESS)

- [ ] 11A: shared native table/list surfaces, workspace-accent header and keyboard focus polish (`6bfb6f5`); branded flow button text/icon width handling (`473fe27`). Static source review only. Existing margins, data sources, input actions and gameplay preserved; no simulation or CI dispatch.
- [ ] 11B: integrated person/account UI, public/private visibility, navigation, RU/EN and compact viewport audit across LINK, FACEIT, CYBERSHOKE, AIM HUB, HLTV and DARKNET. Earlier identity gates remain open.
- [ ] 11C: current-source Godot validation and comparable in-game captures at 720p/1080p, keyboard focus, long localized labels, save/load and human/NPC parity. No completion claim until verified.

### Stage 7 — parallel assigned work (IN PROGRESS)

- [x] 7A: observer-local, account-UID-pair evidence projection and exact duplicate/conflicting-event handling. Shared human/NPC API; indirect evidence cannot confirm identity. Isolated Godot 4.7.2 regression: 28 checks, zero failures, tested blobs verified on main. See [STAGE_07.md](STAGE_07.md).
- [ ] 7B: production encounter/contact/history adapters and permission-safe investigation replacement, localized UI and real save/game validation. Depends on unresolved stages 3–6. Existing legacy investigation remains active and is not treated as verified by the new helper. No gameplay or balance changes, no CI dispatch, no earlier stage marked complete.

- [ ] 9B.2: private shared operator-based FACEIT evidence and on-demand human scouting report; local 19/19 twice and prior 46/46, full runtime and qualification policy still open. No gameplay threshold/weight changes.

### Stage 10 — assigned parallel work (IN PROGRESS)

- [ ] 10A: actual answered dialogue context, explicit eligible-response metadata, private-thread read-only projection; isolated Godot 4.7.2 checks 19/19. Current-source production/save verification and symmetric person-local LINK integration still open. See [STAGE_10.md](STAGE_10.md).
- [ ] 10B–10D: actual social events, recipient-local secrets and voluntary disclosure, integrated UI and symmetry/save validation; depends on earlier identity gates. No automatic disclosure, balance change or new world simulation.

- [ ] 11B LINK PROFILE 2.0: public activity feed and on-demand comparison (`0e83a04`, `e0d534d`). Comparison uses separately authorized current FACEIT accounts, 20 retained matches, 30 days of DM aggregates, career AIM data and public professional dossier; no overall score or hidden-account inference. Static review only; Godot layout, localization, current-account switching, privacy and human/NPC regression gates remain open.

- [x] 7B.1: observer-authorized, read-only encounter adapter from complete stamped archive cards; localized comparison panel wired into FACEIT profile/conversation inquiry. Isolated Godot 4.7.2: 18 encounter + 16 UI checks, zero failures after JSON numeric-type repair; exact blobs verified. Legacy records retained; old guessed confidence/shortlist and ASK/motive actions are not displayed in the new panel. No change to report/moderation rules or simulation. See [STAGE_07.md](STAGE_07.md).
- [ ] 7B.2: autonomous NPC use, shared knowledge/disclosure/contact integration, legacy report evidence policy, cross-account encounter retention and real current-build/save/UI verification. Stage remains IN PROGRESS; no earlier gates closed.

### Stage 3B / 3C — independent private LINK inbox (IN PROGRESS)

- [ ] 3B: new person-owned inbox, bounded mirrored private messages, address book, block/mute, stable author snapshots, read receipts, independent topic memory and delayed reply tick implemented. Account-local FACEIT threads remain intact; no automatic attribution of historical contacts or aliases. Exact model passed 17/17 targeted checks with published build 1025. NPC-to-NPC production initiation, real account lifecycle and historical save coverage still open.
- [ ] 3C: dedicated LINK_DM view with search, contacts/history, composer, actual routine status, profile button, route persistence and back/forward tracking authored. Full candidate scene/checkout, graphical comparison, complete group/public presence integration and production save/load remain open. No Actions test dispatch or career simulation.

- [ ] 11B LINK PROFILE 2.0: achievement showcase (`73a8367`), eight cached vector emblems, responsive grid, public verified FACEIT account peak only, retained v2 DM record, AIM peaks/cups and public person-level annual professional honors. No legacy slot-keyed FACEIT season awards exposed, no invented achievements or gameplay changes. Static source review only; runtime rendering, privacy and save/load gates remain open.

### Stage 5 — parallel assigned work (IN PROGRESS)

- [ ] 5A: current ownership / UID / loan / registration verification and private/public LINK access gates implemented; navigation and person dossier restrictions wired. 29 isolated checks passed.
- [ ] 5B: per-recipient LINK disclosure and revocation for owned human slots and NPC primary accounts, UI and transfer cleanup implemented. Final 60 isolated checks passed twice. Full current-project integration, NPC alternate account parity, actual save/sale/loan/return and remaining public surfaces are open. See [STAGE_05.md](STAGE_05.md). No earlier stage marked complete.

### Stage 12 — assigned parallel performance preparation (IN PROGRESS)

- [x] 12A.1: read-only day-30 main/backup and day-2 UID backup checksum inspection; optimized historical UID reservation without removing evidence or changing allocator output. Exact local Godot 4.7.2 parity and migration tests, 2.73–2.78x faster reservation microbenchmark on actual save evidence. See [STAGE_12.md](STAGE_12.md).
- [ ] 12A.2: full current-source integration and stable export regression.
- [ ] 12B: existing core calendar profiler now supports a single selected duration, optional private checkpoint equivalence, timing and counts. Local diagnostic regression 13/13 twice; full calendar integration and 7/30/180/365-day runs remain unexecuted. No new runner dispatch; earlier stages remain open.
- [ ] 12C: full migration/resume, crash recovery, long-term behavior and end-to-end verification after stages 1–11 close. No automatic replay, UID materialization, simulation shortcuts or balance changes.

- [ ] 11B LINK PROFILE 2.0: on-demand public career timeline (`0e4e269`) for human/NPC: retained structured market moves, NPC chronicle observations, own documented transfers/current contract, tournament champion participation, annual-event MVP and earliest/latest retained validated official boards. No private contract economics, FACEIT alias inference or invented debut dates. Display capped at 40 entries; archived data may be incomplete. Static source and wiring review only; Godot rendering, privacy, localization and regression gates remain open.

- [ ] 10B.1: actual independent LINK read receipts now feed observer-local historical nickname knowledge; shared human/NPC helper, duplicate and conflicting mirror validation, immediate/deferred/explicit read hooks. Isolated Godot 4.7.2: 27/27 checks; full current-source integration and real save/UI/NPC lifecycle remain open. No balance change, CI dispatch, or autonomous secret propagation. See [STAGE_10.md](STAGE_10.md).

- [ ] 11B LINK PROFILE 2.0: public 90-day activity calendar (`bad9b5c`), per-platform filters and daily tooltips/click detail, shared human/NPC projection. Combined intensity counts distinct platforms, not mixed units; missing retained evidence is not proof of inactivity. FACEIT public current-account histories only; daily DM/AIM ledgers and validated official map boards. No new saved counters or simulation changes. Static review only; runtime layout, archive completeness, privacy and RU/EN gates remain open.

### Stage 3B/3C follow-up — IN PROGRESS

- Non-creating existing inbox lookup; read receipts no longer allocate a recipient inbox on profile viewing; cross-direction deferred messages cancelled on restrictions; numeric serial comparisons normalized; composer duplicate-click guard; all known contacts remain selectable. Existing group discussion uses person-local LINK relationships and personal activity, including existing members without FACEIT. Competitive group formation and invitations remain on their prior eligibility rules. Static review only, no tests or simulation authorized for this pass.
- DARKNET UI: anonymous alias badges, private cooperation history, actual contract timeline and explicit pace/deadline risk labels. Contract-local message record supports both participants and carries through existing close archives; UI writes only to a currently authorized contract. No automatic NPC reply/read receipts, no economic or settlement changes. Full scene, historical saves, privacy and lifecycle validation remain open.

- [ ] 9B.3: HLTV filtered archive and person dossier share validation; public roster excludes ambiguous/expired/retired claims. Isolated 117/117 checks across two passes, full-game and qualification policy gates still open.

- [ ] 11B LINK PROFILE 2.0: individual profile presentation (`4e2fa30`, `b8e8475`): eight shared palettes and six cover designs, stable NPC defaults keyed by LINK identity, person-local portrait independent of FACEIT cosmetics, 24-entry banner cache, expanded own editor, adaptive identity overview, public earned honor highlights and evidence-based showcase ordering. Existing personal biography remains local, existing public lore preserved. Cosmetic defaults are not simulated preferences, presence, or unique-per-person guarantees. No gameplay or balance changes. Source review only; Godot visuals, save/load, privacy and RU/EN gates remain open. All six PROFILE 2.0 feature groups have implementations; stage 11 is not complete.

- [ ] 10C.1: explicit recipient acknowledgement of a current selective account grant, observer-local historical link knowledge and private RU/EN LINK profile memory action; existing ownership/consent gates reused. NPC shared API only, autonomous reads and full lifecycle/GUI/SaveManager validation open. Static review only, no tests/CI/simulation, no balance change. See [STAGE_10.md](STAGE_10.md).


- [ ] 3B/3C follow-up 2: sparse person-local NPC check-ins from actual reciprocal private history, weekly sender and three-day human inbox cooldowns, existing activity/relationship checks. New group invitations now require reciprocal LINK conversations and existing trust rather than FACEIT friendship/sign-in; group invitation picker uses LINK names. Existing group formation and competitive plans retain prior match rules. Legacy pending invitations may no longer qualify; existing memberships are preserved. DARKNET participant read receipts, delayed factual NPC replies (30–120 game minutes plus availability), unread counters and pagination over retained contract archives. No generated replies on behalf of human, no economy changes, no CI or simulation. Static source review only; Godot compilation/runtime, real saves, full privacy and integration verification remain open.

- [ ] 11B LINK individuality expansion (`743ca19`, `3cdbdb2`): five independent cover motifs, 240 palette/cover/motif combinations, saved human showcase priority and deterministic LINK-UID NPC showcase priority, lazy six-cover gallery, live portrait frame and discard support. Existing saves default to no motif and all achievements; no honors suppressed, no account linkage inferred, no simulation RNG or balance changes. Showcase ordering applies after save. Runtime rendering, actual save/load and localization gates remain open.

- [ ] 9B.4: personal priority from new community qualifiers, 32/32 isolated checks; legacy policy, NPC qualifier lifecycle, production save/load and full scouting integration still open.

- [ ] 11B LINK profile evolution (`ae19aca`, `369cd41`, `88b9abb`, `495d9d0`, `8ddc5f5`): person-local appearance state, staggered weekly review during settled NPC world days, public club and professional honor deltas, deterministic one-in-three event selection, 60-day minimum between edits, cover/motif updates and PRO showcase preference after awards. First observation establishes a baseline, old events are not reconstructed; no updates during world generation or on profile open. Date and factual reason rendered in LINK; human retains manual customization. No NPC-authored bio rewriting, gameplay RNG or balance changes. Source review only; Godot parsing, runtime save/load and long-career regression gates remain open.

- [ ] 10C.2: newly granted selective account links enqueue private NPC notices; existing LINK tick models delayed availability-gated acknowledgement via the same current-consent/knowledge API as the human UI, with deduplication and bounded per-tick processing. Static source review only; runtime, actual save/load, transfer/revocation and performance gates open. See [STAGE_10.md](STAGE_10.md).

- [x] 7B.2a: personal ranked encounter references, actual archive settlement/prune hook, shared NPC/human autonomous evidence baseline and duplicate-safe live/legacy suspicion report. Profile inquiry remains available across account switches without extending report/friendship permissions. Local Godot final 89/89 isolated checks; core blobs verified. See [STAGE_07.md](STAGE_07.md).
- [ ] 7B.2b: stage-5 scoped disclosure, communication observations, legacy moderation evidence policy, real current-source graphical and disk-save integration and performance gates. Stage 7 remains IN PROGRESS; no previous stage marked complete.

- [ ] 10B.2: authenticated read-based LINK reciprocity, NPC existing hourly thread reads and RU/EN private chat contact history; uses retained mirrored messages only, preserves trust/initiative constants and does not create friendship. Static review only; current-source runtime/save/UI and group eligibility regression open. See [STAGE_10.md](STAGE_10.md).

- [ ] 11B LINK SOCIAL LIFE (`29096a7`, `ea13248`, `e3ec9b3`, `4e0a926`): person-local public wall with weekly observed public team/honor changes, 21-day NPC posting cooldown and three stable writing templates; manual human text posts, pin/unpin and confirmed deletion; eight posts per page; 32 retained NPC posts, no automatic eviction of human posts; 12 actual NPC cosmetic revision snapshots with lazy cover gallery. No invented earlier posts, private messages, hidden FACEIT account activity, reactions or follower system. Uses existing world review and social save paths; static source inspection only, no runtime, serialization round-trip or simulation validation. Stage remains open.

- [x] 12A.1 follow-up: exact isolated encounter-reference optimization preserves the existing 20-match window; 5,000 deterministic parity cases, 16/16 reference checks, 26/26 actual encounter-memory regression after merging concurrent stage-7 changes. Microbenchmark ~3.1–3.2x on reference processing only. Expanded private checkpoint diagnostics 25/25. See [STAGE_12.md](STAGE_12.md). Full project/long-run gates remain open.

- [ ] 9B.5: responsive HLTV dossier / scouting gate cards, recent form and qualification priority presentation; 56/56 isolated UI helper checks; full game rendering, qualification policy and NPC parity remain open.


- [ ] 3B/3C cross-platform reading pass: shared focused-window visibility observer batches exact message receipts after 750 ms of qualifying exposure (quarter-second samples), respects scroll clipping, filters and modal/activity guards. Applied to independent LINK, account-local FACEIT dialogues, LINK private groups/ranked/team/public channels and DARKNET active/archived chats. Old watermark remains valid; no new high-watermark reads; NPC responses confirm only actual quoted/read messages. Added first read timestamps where supported, group confirmed reader count, unread badges, scroll retention. Mail archive no longer means read; bulk read excludes reward letters, news first read day is stable. Existing archive limits and economy unchanged. Static review only, no execution tests or simulation, full current Godot UI and save verification open.


- [ ] 3B/3C reading follow-up: silent NPC private-group visits use bounded round-robin visits only in actual joined rooms, available personal presence, deterministic sociability and cooldowns. Exact read receipts retain first timestamp/source; new membership starts at join serial, rejoining does not read earlier history. Public/ranked audiences are not fabricated. Private inbox passive visits cap at six messages; UI uses continuous monotonic exposure and resets on focus loss or career/page mismatch. Receipt mutations request a coalesced near-term existing autosave (1.5 s scheduling target, actual writer/transaction availability governs persistence), not a full save per bubble. No economy, competitive rules, CI, tests or simulation changes. Static review only; runtime/save gates open.

- [ ] 11B LINK LIVE BIO (`f538ec2`, `c51ce9c`, `02e27d1`, `ea474b8`, `4166fab`, `7949230`, `982ee45`): editable 240-character human description and saved bilingual NPC statuses, 11 context groups and 8 existing fictional voice archetypes with 8 independent alternatives in each of four clause groups (360,448 full-form combinations per language; not an exhaustive uniqueness or runtime claim). Staggered weekly updates and settled tournament, annual TOP 20 and daily club-change hooks; verified recent public FACEIT, DM and AIM evidence; post-defeat FACEIT recovery only with recorded subsequent matches. Public FACEIT status hidden on revocation. No account IDs, hidden activity, real quotes or gameplay RNG changes. Existing NPCs acquire first status at their next scheduled review/event; no fabricated backfill. Static source and clause-group review only; Godot parse/render, save/load, performance and long-career regression gates remain open.


- [ ] Reading UX pass: per-row new/read markers, jump to first currently loaded unread and latest, search-aware group navigation, explicit load of older unread DARKNET history, distinct legacy contract channel keys, bounded 1.3 s refresh grace to allow actual exposure at fast game clocks. Navigation does not mark a message read. Static source changes only; full Godot runtime, UI and save checks remain open, no tests/CI/simulation.

- [ ] 9B.6: club overview, current/historical roster distinction and source-labeled scouting gates; 28/28 isolated club report checks, full-game UI and recruitment parity still open.

- [ ] 11B LINK LIVE BIO individual personas (`a78d7f8`, `d0b3fd1`): 15 individually authored player profiles, each with three goal, three victory and three setback clauses (135 original clauses per language), used alongside actual simulated event facts. Other NPCs use existing stable voice archetypes and role goals where applicable. Recent FACEIT recovery retains its verified evidence requirement; normal updates retry immediate duplicate text up to four times. No real-world team or result is imported, no gameplay attributes or RNG changed. Public interviews inform fictional writing only; source IDs retained in the persona table. Source inspection only, no Godot tests or simulations; full runtime/save gates remain open.

  Research references for this iteration (HLTV article IDs):
  - s1mple: https://www.hltv.org/news/28912 — top-level motivation and team goals.
  - donk: https://www.hltv.org/news/43363 — team success over individual star status.
  - m0NESY: https://www.hltv.org/news/41875 — practice and adapting to team structure.
  - ZywOo: https://www.hltv.org/news/39332 — team connection and enjoyment of playing.
  - NiKo: https://www.hltv.org/news/40720 — sustained high-level competition and major ambitions.
  - karrigan: https://www.hltv.org/news/42598 — leadership, team cohesion and responsibility.
  - ropz: https://www.hltv.org/news/43608 — focused preparation and details.
  - Jame: https://www.hltv.org/news/43911 — addressing errors and realistic expectations.
  - sh1ro: https://www.hltv.org/news/41938 — improvement demonstrated through actual play.
  - b1t: https://www.hltv.org/news/45927 — enjoyment of coordinated team CS.
  - flameZ: https://www.hltv.org/news/36779 — helping teammates excel in their roles.
  - XANTARES: https://www.hltv.org/news/40641 — ambition for Turkish CS.
  - Aleksib: https://www.hltv.org/news/43446 — deliberate team decisions.
  - Twistzz: https://www.hltv.org/news/45196 — leadership and responsibility.
  - frozen: https://www.hltv.org/news/45213 — continued improvement even after wins.


- [ ] Reading realism pass: shared deterministic person attention policy (availability, sociability, trust/tension, maturity and per-visit reading capacity); short rare mobile checks distinct from actual response time; silent FACEIT reads use existing account attention and never mutate bonds or actions; LINK prioritizes recent unread retained contacts in bounded rotation; group visits use the same policy. DARKNET reads and replies are separate: actual questions queue a later factual response, acknowledgments and automatic replies do not cause ping-pong, reply cooldown per participant. Existing economy/match rules unchanged. No world RNG, no tests/CI/simulation. Static review only, real runtime and save checks remain open.

- [x] 7B.2b increment: common historical LINK disclosure projection in FACEIT recognition, unified suspicion dossier/private contact action, exact-visible communication mirror validation, removal of legacy guessed verification metadata from new complaints. Local targeted checks 21/21 + 14/14; production hooks reviewed statically. See [STAGE_07.md](STAGE_07.md).
- [ ] 7 final gate: current full project compile, real UI/save and account transfer/revocation/social lifecycle, legacy backend and performance audit. Stage 7 remains IN PROGRESS; no previous stages closed, no world simulation or CI dispatch.


- [ ] Conversation pacing: exact short acknowledgment/closing detection; ordinary new conversation can wait for a first NPC visit, then separate response delay; active conversations can still answer promptly. Existing explicit competitive action paths and spam moderation remain separate. Deferred positive friendship credit retained only on actual eligible response; jobs check already-answered serials and expire through existing rules. LINK synchronizes first delayed read via authenticated mirrored message, not reply or whole-thread watermark. No tests/simulation/CI; static review only.

- [x] Account-control suspicion requested development pass: merged FACEIT dossier, observed performance/style and communication, rare local rumors; final read-time active-account/stamp/chronology safeguards and canonical evidence deduplication (9fbd522, 4c1c765). Implementation handoff only; revised 35-check communication and 14-check visibility fixtures not executed. Stage 7 runtime/save/visual and long-career verification remains open under the existing final gate; no simulation or CI dispatch. See [STAGE_07.md](STAGE_07.md).

- [ ] 11B LINK LIVE BIO full reference-roster coverage (`134963c`, `5368b26`, `c12910d`): 467 unique canonical IDs across existing public catalogues (240 PRO, 90 COMPETITIVE, 51 VETERAN, 86 STREAMER; legacy streamer overlap removed). All 137 streamers/veterans have individually authored bilingual goals; existing fictional expansion biographies inform their goals. All 330 professional/competitive IDs have explicit persistent role-focus, career-goal and preparation combinations, unique within original category/role; 17 new researched theme overrides plus the previous 15 curated profiles. Future catalog additions fall back to category/role context automatically. Only the identity/status writing changes; no new gameplay attributes, no current real-world scores or outcomes imported. Source comparison confirmed no uncovered catalog IDs or duplicate original-category/role signature allocations. This is not a claim that all 467 have individually verified interview-based personalities. No Godot tests, simulation, or save/load round trip run.
  New public research themes (fictional aspirations, not quotations):
  - https://www.hltv.org/news/42439 — apEX, renewing motivation and team records.
  - https://www.hltv.org/news/44414 — FalleN, helping others through CS.
  - https://www.hltv.org/news/41253 — EliGE, adapting to team requirements.
  - https://www.hltv.org/news/36261 — KSCERATO, finding comfortable opportunities and play style.
  - https://www.hltv.org/news/45612 — kyousuke, consistency and discipline.
  - https://www.hltv.org/news/45268 — rain, role fit and transition.
  - https://www.hltv.org/news/42497 — device, personal impact in rounds.
  - https://blast.tv/article/pimp-interview-blast-spring-groups — Pimp, analyst/player background.
  - https://www.hltv.org/news/41009 — launders, analysis and LAN community.
  - https://kwtd.gg/games/cs2?section=youtube — WarOwl, educational fundamentals.
  - https://t.me/s/wTeamCs?before=3150 — StRoGo, deko, ct0m, documented team/duo tournament participation.
  - https://taverna.gg/cs2/news/buster-i-evelone-sygrayut-na-rofl-streamers-battle-po-cs2-ot-shadowkek/ — buster, Evelone, Shadowkek, skywhywalker, documented media tournament participation. This supports content themes only, not inferred real personality.


- [ ] Conversation continuity: compound short acknowledgments and greetings are not conflated with substantive questions; explicit withdrawal cancels only the nearest prior outstanding dialogue job after the NPC reads it (no competitive action cancellation). Duplicate questions within 15 game minutes retain messages but share one pending response; bounded queue rotates contacts and selects the earliest due job, prunes answered/expired entries. Follow-up context uses already exposed replies, not unread text. DARKNET uses the same closing filter. Static review only; no tests, simulations or CI.

- [ ] 11B LINK LIVE BIO evolution (`33436c4`, `e5bdf74`, `88f9090`): 16 context banks (524,288 theoretical full-form combinations per language), including HLTV #1, title + MVP, AIM HUB cup wins and positive/negative FACEIT weeks. FACEIT form requires at least three retained live matches and a 75% win/loss share, not inferred hidden skill. Eight previous status snapshots per NPC, up to 12 alternative draws against retained texts, weekly updates can skip a repeated candidate; event updates retain priority over text uniqueness. 24 additional outcome/voice-specific bilingual reactions. Current/archive FACEIT descriptions require matching verified public primary account UID; older statuses without provenance are suppressed until replaced, not retroactively assigned. On-demand chronological archive UI, date and context chips. No imported real results, gameplay changes, new RNG calls or background simulation. Source review verified all 16 context banks and eight voice banks have eight distinct alternatives in each clause group. No Godot tests, simulation, exhaustive rendered uniqueness or save/load round trip performed; stage 11 remains open.


- [ ] Receipt/continuity hardening: validate matching immutable outgoing thread/feed copies before reads or delayed replies, preserve first timestamp or unknown legacy time, reject contradictory copies; use actually exposed recent conversation for prompt response decisions. Explicit withdrawal refers to the latest actual question, not an unrelated older pending job. LINK avoids materializing stale pending inboxes and validates both receipt indexes. UI marks each accepted serial individually, retries rejected/stale rows rather than showing false read status; account/career reference guards and current DARKNET archive/active row check. Static source review only; no tests, simulations, CI or game launch.


- [ ] Final static receipt pass: validate incoming duplicate indexes before assigning first visible timestamp; do not propagate failed local LINK receipt; validate group/public/contract sent times; delay blocked-by-availability jobs to avoid head-of-line retry; consider a later explicit withdrawal on actual NPC visit before composing queued reply. Group signature includes confirmed reader count/time without requiring a new message. UI exposure resets across stalled frames; invalid receipt timestamp does not render a fabricated date. No tests, simulation, CI, or Godot execution requested. Runtime gates remain open.

- [ ] 11B LINK AMBITIONS (`371a537`, `6538d33`, `6adf224`, `4ad494c`): persistent optional personal goals for NPCs and manually selected human goals, eight goal categories (HLTV #1/TOP20, official titles/Tier 1 titles/MVP, AIM HUB cups/duel wins, DM minutes). Shared read-only public counters with baseline at goal creation; no pre-existing results counted, no private FACEIT data. Weekly staggered NPC review, completion observed from existing counters, 28-day minimum before next goal after observed completion, reconsideration after 365 days without any measured progress, six retained goal archive snapshots. Occasional weekly bios reference the actual current goal and remaining count; human descriptions remain manual. UI displays progress and archive, manual goal change confirmation. No rewards, skills, economic changes, extra simulation runs or new gameplay decision effects. Static source integration review only; Godot parsing, runtime save/load and long-career regression gates remain open.

- [ ] 11B LINK AMBITIONS universal career depth (`b145e9a`, `e83465f`, `4e7c226`, `823798d`, `54b3bdc`): all eligible physical NPCs, including generated entrants, use a stage/role/category-aware goal pool with existing individual catalog signatures, recorded AIM/DM experience, club and honor evidence. 12 goal categories including FACEIT wins, DM kills, AIM played duels, annual TOP 5. Existing active goals preserved; new goals chosen on initial assignment or normal transitions. Difficulty tiers are goal targets only, not gameplay modifiers. Stalled goals may be reconsidered 365 days after last observed progress, including partially fulfilled goals. FACEIT goals use public active account UID and existing validated ownership snapshot, with no transfer of goal state across people or different UIDs; unavailable goals hidden in NPC profile/archive, eventually replaced after 28 days without verified progress. Manual human goals use same public counters and recheck evidence on apply; FACEIT-related goal text appears only in UID-bound statuses. Does not verify continuity of ownership across a sale and later reacquisition of the exact same UID between observations. Source review confirms all 12 target categories have counter, bio and interface labels. No Godot run, tests, simulation, actual save/load or runtime layout validation. Stage remains open.

- [ ] 11B LINK RELATIONSHIPS 2.0 (`aa35935`, `5f0e953`, `02a5898`, `d063eb9`, `53fecee`): lazy public competitive-network projection from valid current memberships and retained official maps with person-evidence version 1. Current teammates, previous shared sides and match opponents; up to eight displayed per group; together/against map counts, win counts, recorded last team and date. No inference of friendship, hostility or trust from competition. Human-only private contact panel uses exact mirrored READ receipt evidence, existing LINK address-book actions, and paginated saved-contact list. Public tournament congratulations generated only at accepted award settlement from actual title-winning participants; no automatic human authorship, no private message, no social-score or reward changes. Up to two congratulations per event/recipient, 16 retained, deduplicated by event/author, bilingual reaction text uses existing individual persona voice. No invented historical backfill; unverified legacy maps omitted. Static integration review confirmed current/own profile wiring, award hook and existing navigation/save APIs. No Godot run, simulations, tests or serialization round trip performed. Stage remains open; actual NPC friendship/rivalry mechanics and comments outside title wins are not implemented by this patch.
