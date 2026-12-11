# AIM HUB — voluntary evening cup participation

New evening registrations use interest_version=5. The ordinary duel queue and
legacy registration logic retain their prior behavior. A registration whose
candidate queue was already created is not regenerated on load.

## Private decision inputs

Each NPC has stable identity-derived competitive affinity, money motivation,
risk tolerance and reservation price. The current contract tier and daily
income raise the opportunity cost of an evening spent on a cup. Liquid cash,
financial goals, saving style, fatigue and daily mood affect the decision.
The net first prize is the estimated winner payout minus the entry fee.
Professional monetary attraction is squared to suppress small-prize interest
without excluding enthusiasts. No hard tier exclusions are introduced.

The opening shortlist uses the maximum possible pool to consider candidates.
At the scheduled registration attempt, the same deterministic choice roll is
compared with willingness calculated using actual paid fees and a conservative
forecast of remaining signups. This does not change match skill or outcomes.
The forecast is bounded by the maximum fund and is not a guaranteed payout.

Candidates must independently want to participate before random ordering into
the limited arrival slots. There is no forced special identity invitation or
replacement on closing for modern events. Existing injury, commitment, ban,
busy, fatigue, capacity and payment rules continue to apply. Insufficient
liquid cash prevents paid entry; no credit or synthetic funding is provided.
The final pool and awards are still based exclusively on retained payments.

## Follow-up verification (not executed in this patch)

- Compare the same NPC across free, $2 and $5 cups, controlling for their
  contract, wallet, fatigue and day; inspect the decision probabilities.
- Verify lower willingness after a substantial salary increase and lower
  willingness for savers when the fee consumes a large share of cash.
- Compare attendance by group (FREE, GRINDER, T3, T2, T1) over multiple days,
  including vacancies and cancellations. Do not tune from a single evening.
- Confirm actual fees, refunds and frozen awards against wallet ledgers.
- Reload during registration and confirm unchanged scheduled candidates,
  no duplicated attempts and no duplicated payments.

No simulations or tests were executed as part of this source-only change.

## Version 2 refinement

The shortlist now permits at most twice the seat capacity in private intentions.
Independent identity/event-derived arrival times are sorted chronologically;
actual registration stops at capacity. No additional invitations are generated
at closing. Version-1 saved queues retain their existing size and arrival times.
At registration the version-2 candidate must also satisfy the existing AIM
routine/availability gate, including work, rest and training limits.

The payout forecast uses actual retained fees, observed signup pace and a
conservative early prior, plus the prospective entrant's own fee. It is capped
at the advertised maximum. A subjective expected return uses public FACEIT Elo
and, when sufficient modern AIM history exists, earned AIM rating. The current
confirmed field is smoothed with a prior; no hidden mechanical attributes or
future match results are used. Estimated time cost rises with draw depth, and
professional time is more expensive. These factors modify willingness only.

Follow-up audit: compare low/high purse events while holding the same public
ratings and fatigue fixed; inspect actual fill rates and the tier distribution;
verify that the two-capacity private shortlist never becomes a two-capacity
roster. Check save reloads, schedule conflicts and the forecast late in signup.
These checks have not been executed.

## Version 3: alternatives, preferences and availability

New candidate queues distinguish initial interest from actual availability.
Being in an ordinary match when registration opens does not exclude someone
from considering a later signup. Existing hard injury, ban, fatigue and team
commitment gates remain. At actual signup and the start of the competition,
version-3 participants must pass the AIM activity/routine gate. A failed
start check removes the entrant and uses the existing entry refund path
before the prize pool is frozen.

Each NPC has a stable preference for each weapon mode. The AWP role gets a
small additional interest in AWP cups, with no restriction on other formats.
Players compare the current opportunity to later same-day cups using public
prize forecasts, their own willingness and an individual patience trait.
Waiting discounts for time and uncertain availability prevent later cups
from being treated as guaranteed seats. A deterministic deferral choice can
cause an NPC to pass on a cheaper tournament; it does not reserve them a
seat in the later event. Confirmed registrations with overlapping advertised
competition windows are incompatible. Adjacent windows remain allowed,
subject to real availability. No new fees, match odds or prize rules change.
Existing version-1/2 queues are not regenerated.

Additional audit cases: an NPC occupied at opening but free at signup; a
player who defers for a later cup but misses it; a participant unavailable at
start receives exactly one refund; adjacent vs overlapping windows; different
weapon preferences among otherwise identical players. No tests or simulations
were run for these changes.

## Version 4: remembered outcomes

Newly started modern brackets copy the actual retained entry ledger. Only
settled cups with a confirmed champion and this snapshot contribute to the
NPC's bounded recent_cups history (12 events per identity). Records contain
the event key, settlement day, mode, actual fee, credited prize, competitive
match wins and champion status. BYEs and forfeits are not counted as wins.
Cancelled registrations do not contribute. The existing payout guard plus
per-event deduplication prevent duplicate memories. No speculative legacy
history is created. The user profile retains its existing history.

V4 decisions incorporate a time-decaying experience factor (seven-day
half-life, 28-day cutoff). Paid losses discourage further paid participation,
especially for risk-averse players; successful results give a small bounded
positive signal, and frequent recent participation increases desire for
variety. The factor is clamped to 0.65–1.12. This never changes skill, ELO,
prizes, or wallet balances and never encourages chasing a loss. Previous
registration queue versions keep their decision rules. Public AIM profiles
show four recorded NPC cup results initially, expandable to the retained history and net credited prizes minus fees,
respecting the selected time filter. Private preferences remain private.

Follow-up verification: settle a paid loss, a paid win, a free cup, a
cancelled cup and a forfeit; inspect the saved records and actual wallets;
reload and confirm deduplication; compare future decision factors while
holding other inputs constant. No tests or simulations executed.

## Version 5: sporting prestige and familiar opponents

New registrations add a bounded sporting/social factor (0.72–1.32).
The factor uses confirmed entrants, not hidden candidate intentions. A
strong field may attract competitively motivated NPCs, while the existing
expected-return model still accounts for difficulty. The prestige signal
is attenuated when only a few people have signed up. Established friendships
and legacy relationship scores may increase interest; tension and former
friendships may reduce it. Recent actual cup pairings may motivate sporting
rematches. No friendships or feuds are invented, and financial losses are
not rewarded. Player FACEIT bonds are excluded because they may belong to
an alternate account.

Newly settled cups store actual opponent IDs and match outcomes alongside
bounded experience records. BYEs, forfeits, invalid pairings and alternate
IDs are excluded. Public AIM profiles show the last played pairing of each
recorded cup; private motives remain private. The opening shortlist uses
an upper bound for the social multiplier; actual signup uses the observed
roster. Earlier registration versions keep their decision rules. Match
odds, fees and payouts are unchanged.

Follow-up audit: compare otherwise identical decisions before and after a
friend, former rival or tense contact joins; inspect empty roster neutrality,
multiplier limits, identity privacy, save reloads and settled opponent
history. No tests or simulations executed.

## Persistent cup career and month archive

The existing recent experience window remains limited to 12 settled cups;
career statistics are stored separately under aim_hub.cup_career. Each
recorded identity has lifetime totals, calendar-month totals, all-time mode
totals and the first recorded day. Each aggregate tracks entries, titles,
final appearances, competitive pairing wins, real entry fees, credited
prizes, largest individual prize and largest winning field. Champions
are included in finals. BYEs and forfeits do not count as played wins.
The archive includes the human and NPCs under the same accounting rules.
Only settled brackets with the retained fee snapshot and a confirmed
champion contribute; the existing payout guard and per-event recent-record
deduplication prevent duplicate accounting. No additional money is credited.
Monthly buckets remain when the recent history rolls over. The career
profile exposes the tracking start date, lifetime or selected calendar
month, net earnings and personal records. All-time mode totals are shown
in the lifetime view. The career selector is independent of the existing
rolling duel-statistics period. No incomplete legacy history is invented or
mixed into the tracked totals. The human also receives the same recent-cup
result list. No tests or simulations were executed in this patch.

## Compact profile polish

The tournament section is collapsed by default and absent for profiles without
recorded results. The expanded view uses a single outer panel, compact rows,
a month selector and an optional expansion from four to all retained recent
results. The human settlement path now saves a completion guard before
copying the final bracket into the registration archive, preventing repeated
new completion callbacks from crediting the player's prize twice. No balance
coefficients or existing historical data were changed. Runtime verification
has not been performed.
