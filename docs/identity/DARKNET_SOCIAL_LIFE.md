# DARKNET — private reputation, account behavior and double life

Status: implementation increment in main; runtime validation pending. Do not mark IDENTITY stage 7 complete.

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
- Current engine/archive has no authenticated account-specific chat/voice transcript. Communication channel remains available but not automatically populated; do not infer words or behavior from the hidden communication attribute. A true communication integration requires a verified observed-message source.

## Double life
- Paid shift forecast and actual plan use the same free-slot helper. Full-day fixtures, tournament, injuries, rest, school/work and pre-fixture preparation are respected. Actual team practice reservation occupies only its existing time interval; evening free time is no longer discarded solely due to the reservation.
- Time-resolved LIVE and human ranked searches choose a loan/helper account only during work intent; ordinary personal accounts are chosen outside it. Loan accounts are excluded from discretionary alternate selection. No new match quota or sleep bypass; T1 eligibility and existing T2/T3 participation policy are unchanged.
- Abstract daily background batches have no minute-level chronology and retain their prior account selection. Real months-long career behavior, frequency of suspicion, performance and balance have not been measured. No new simulation or test was run.

## Verification to perform when authorized
Check identity encounter memory and UI, customer history, paid shift plan, team practice attendance, human/LIVE selection and old saves. Compare career-level outcomes with matched seeds and audit no unauthorized identity exposure. New trust/referral regression assertions were added but not executed.
