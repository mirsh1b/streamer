# DARKNET — private reputation, account behavior and double life

Status: DARKNET social-life implementation pass closed in main; runtime validation pending. This does not mark the wider IDENTITY stage 7 complete.

## Private marketplace relationships
- Completed lead contracts update customer-owned direct links in the existing customer memory. Failed orders decrease confidence; an unsuccessful latest order revokes trusted-circle status. Unassigned and removed services do not create worker evidence.
- Two successful orders, more successes than failures and a successful latest order qualify a direct relationship for the circle. One-hop recommendations require actual successful direct experience and at least two successful mutual coworker records; no roster-wide relationship inference. Legacy preferred-worker evidence is used conservatively, without inventing lost orders.
- The existing one-day repeat-order priority window now admits the preferred worker and other directly trusted workers. Existing escrow, eligibility, capacity, bid price and contract limits remain; all ordinary candidates may compete after expiry. Direct history replaces the older bounded affinity input rather than adding a second bonus. Recommendations are a small bid preference, not eligibility or a guarantee. A failed last order adds a negative personal signal.
- Customer bids show private relationship state. Worker dashboard shows own aggregate trust/distrust counts, not other people's private networks.

## Account behavior
- The existing authenticated settled ranked encounter hook is shared by human and NPC participants. Compare a teammate's same stable account UID with at least three earlier personally observed teammate samples among the existing twenty retained encounter references. Compare actual match rating only within the same rating formula version, dominant role and headshot share. No hidden operator comparison, skill, contract lookup, or global reputation.
- Changes are weak clues; normal results supply counter-evidence. The existing suspicion ledger requires multiple distinct dates and channels and expires evidence after 90 days. No automatic confirmation, ban, money penalty or team expulsion.
- A completed team practice/scrim can create one private conversation between actual teammates. A direct suspicious observer can rarely share one rumor, with 14-day per-speaker cooldown. Hearsay never becomes direct evidence or a basis for retransmission. Player controls remain voluntary: NPCs may share with the human, but the human is not made to speak automatically.
- The recognition panel displays the player's own evidence and rumor counts. No private identity or actual contract disclosure.
- Communication evidence now consumes actual resolved criticism incidents from the match engine. A sparse archive sidecar stores participant indices, round and resolved reply action only, never raw hidden effects or personality. The stamped encounter reader exposes replies only to their actual teammates; silence, opponents, ambiguous DUEL/mixed responses and unresolved incidents produce no signal. No backfill into old matches.
- Observer-local communication baselines retain at most 12 distinct response days per account and 32 recent subjects in the existing knowledge graph. Only three or more prior comparable days with a dominant cooperative/hostile reaction establish a baseline. Actual deviations and familiar reactions become uncertain support/counter-evidence. This is observation of in-match responses, not a general voice or free-text classifier.
- The player can expand a dated 90-day timeline with distinct observation, counter-evidence, hearsay and disputed-record labels. Raw person IDs, hidden operator links and contract data are not displayed.

## Double life
- Paid shift forecast and actual plan use the same free-slot helper. Full-day fixtures, tournament, injuries, rest, school/work and pre-fixture preparation are respected. Actual team practice reservation occupies only its existing time interval; evening free time is no longer discarded solely due to the reservation.
- Time-resolved LIVE and human ranked searches choose a loan/helper account only during work intent; ordinary personal accounts are chosen outside it. Loan accounts are excluded from discretionary alternate selection. No new match quota or sleep bypass; T1 eligibility and existing T2/T3 participation policy are unchanged.
- Team appointments are planned before the current day's DARKNET shift forecasts, so known training reservations are already available to the work planner. Abstract daily background batches still lack minute-level chronology, but an explicitly planned day must contain a complete 90-minute paid session before a loan can be selected. Unplanned legacy contracts keep their previous fallback. Existing whole-day background commitment gates remain conservative; no additional maps or sleep exceptions.
- Real months-long career behavior, frequency of suspicion, performance and balance have not been measured. No new simulation or test was run.

## Follow-up: persistent familiarity and evidence consistency
- Repeatedly encountered teammates now retain a compact observer-local baseline of up to 12 separate days for up to 16 familiar accounts. Retention uses the existing 90-day evidence window. Ordinary 20-match reference eviction no longer erases all familiarity; no additional full match cards are pinned. The same validated numeric observations are used after JSON reload, and older ratings with incompatible models are excluded.
- The dated UI history now normalizes aliases of the same match ID and groups consistent observations by day/channel, like the summary. Conflicting same-day observations are displayed as disputed, including profiles with only disputed evidence. Hearsay remains distinct from direct evidence.
- Daily background account selection excludes missing, ready, expired and non-boost orders, for both leads and helpers. This is a contract lifecycle correction, not a change to the work quota, prices or eligibility.
- Regression fixtures cover a reunion after unrelated matches and save reload, opposing-team isolation and conflicting same-day observations. Fixtures were added, not run.

## Final consistency pass
- The profile uses the same detached evidence projection as the conversation report, including authorized legacy observations. Historical reconstruction excludes opposing-team observations, canonicalizes match ID aliases and cannot override recorded live evidence. The dated history and summary consume the same merged data without persisting reconstructed evidence when the profile is opened.
- A failed latest order cannot yield a positive personal trust bonus, even after a long successful relationship. A recorded latest coworker failure blocks that pair's recommendation until successful cooperation resumes. Legacy partner records without a latest-outcome flag retain their existing interpretation. No price, work quota, payment or eligibility adjustment.
- New posted orders discard incoming stale priority fields before deriving the current customer circle. Existing escrow and contract lifecycle rules are unchanged.
- Added unexecuted regression assertions for legacy opposing-team isolation, consistent dossier/timeline, negative trust after a veteran's failed order and withdrawal of a failed coworker recommendation.

## Completion boundary
The requested marketplace, behavioral suspicion and double-life features are implemented in code. The current communication evidence measures resolved match criticism responses, not unrestricted chat authorship or voice recognition. Private rumors use actual team sessions; they are not public accusations or sanctions. Abstract background days retain their existing conservative calendar granularity. Runtime compilation, visual review, save/load and long-career behavior remain verification gates; no new tests, simulations or builds were launched for this pass.

## Post-implementation bug audit
- Clock-driven and abstract work selection now validate the same saved shift intervals, including integral JSON numbers, real day bounds and minimum complete-session length. Invalid/missing window fields cannot crash the shift reader or authorize work.
- Late settlement of an older match cannot overwrite a familiar-account or communication baseline containing more recent dates. The actual match reference is still retained under the normal history rules.
- Evidence storage canonicalizes equivalent ranked match identifiers and removes duplicate records before applying the existing bounded memory budget. Contradictions remain distinct and disputed.
- Regression assertions were added to the existing shift and encounter tests; no tests, builds or simulations were executed.

## Additional account-selection and queue bug fixes
- Timed and abstract background work selection now use the same contract intent reader. Expired, ready, not-yet-accepted, invalid and future-shift records cannot initiate paid matchmaking. Explicitly empty plans stay empty. Correct unplanned legacy contracts keep their previous fallback.
- A stale helper index cannot authorize an explicitly different helper. Work-account selection validates loan UID, executor and alias ownership; a helper slot cannot select another person's account or a locked/retired alias. Personal account selection excludes private loan rows even if a stale contract index is missing.
- Malformed duo-shift records and negative queue waits cannot authorize partner waiting. Invalid private priority lists fall back to the valid original reservation (or ordinary public access if the preferred worker is the customer).
- Added unexecuted regression assertions for timed/daily consistency, malformed and empty work plans, future shifts and stale helper indices. No tests, builds or simulations were launched.

## Verification to perform when authorized
Check identity encounter memory and UI, customer history, paid shift plan, team practice attendance, human/LIVE selection and old saves. Compare career-level outcomes with matched seeds and audit no unauthorized identity exposure. New trust/referral, resolved communication/privacy, JSON round-trip, evidence expiry and empty/fragmented work-plan regression assertions were added but not executed.

## Technical stability — targeted ledger regression

- Funded postings now reject duplicate client/account claims even when legacy
  reverse indexes are missing. Contradictory indexes and nonpositive or
  fractional escrow block consumption, repricing, acceptance and refund.
  Disputed postings remain in the save for review; no automatic deletion or
  redistribution. Missing indexes are tolerated for a unique funded posting
  by the ledger, not reconstructed as new orders.
- Settlement identity rejects malformed acceptance day/serial. Contract match
  receipts reject pre-acceptance days and malformed receipt arrays. Existing
  match attribution and stable account UID remain unchanged; old unstamped
  match compatibility remains. No historical replay or guessed progress.
- Local Godot 4.7.2 (official ed1daf0bf), isolated fixture
  tests/darknet_stability_test.gd: 31/31 checks, 0.29 s wall time.
  Tested exact blobs 7a82ba866fe6c32a7ef403822322fc2a9c2e33c8 (ledger)
  and f91ff166658ea7dc041cad3ec074a3ccd4ac5419 (terms).
  Covers JSON round trip, missing/conflicting indexes, duplicate reserve/refund,
  receipt retention, duplicate progress, stable UID and immutable match stamp.
- Not a full-source build, actual historical career or SaveManager disk
  round trip. Full checkout blocked by GitHub DNS. Current service wiring,
  real sale/loan/return with match archive and cross-stage IDENTITY regression
  remain open. No Actions dispatch or career simulation; no user save modified.
  Technical stability and IDENTITY stage 8 remain in progress.

## Conservative legacy index repair

The new darknet_index_repair helper derives absent posted client/UID and NPC
client/helper indexes from existing funded orders and unique active loans.
Active NPC loans require a matching executor, a valid unsettled contract key,
a unique live UID at the locked alias and nonconflicting participants. Posted
orders require an unambiguous positive escrow and reserved marker. A conflicting
index, duplicate ownership or overlapping posted/active claim is not repaired.
No account, match history, contract, wallet or existing index value is modified.
SaveManager checks the plan after normalization, protects the exact original
checkpoint as .pre_darknet_indexes_v1.bak before applying it, and refuses the
migration if backup fails. No automatic replay of settlement.

Isolated Godot 4.7.2 test darknet_index_repair_test.gd passed 13/13 checks in
0.44 seconds, including JSON reload, idempotence, conflicts and preservation of
cash and match history. Full current-project SaveManager integration and actual
historical saves remain unverified; GitHub DNS prevented a complete checkout.
No user save modification, career simulation or runner dispatch. Stage remains
in progress.
