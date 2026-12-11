# AIM HUB — voluntary evening cup participation

New evening registrations use interest_version=1. The ordinary duel queue and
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
