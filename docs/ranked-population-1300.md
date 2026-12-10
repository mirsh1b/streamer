# Ranked population and shared matchmaking

- Permanent base slots: 0–999. Existing additional slots: 1000–1154. New slots: 1155–1299, IDs npc_900155–npc_900299. No ID or existing history is rewritten by expansion.
- New seeds: 400–799: 19; 800–1199: 31; 1200–1599: 30; 1600–1999: 19; 2000–2499: 21; 2500–2999: 17; 3000–3500: 8. These are seed intentions, not guaranteed final ladder bands; normal skill calibration and played matches determine actual Elo. No new prodigies or seeded professional rosters.
- New careers still generate real match history via WorldPrehistory. Existing saves append new NPCs with empty match histories; do not fabricate historical results.
- Manual and planner use the same rating/hour search stages as LIVE. LIVE selects the first viable stage from the actual shared queue instead of an independent random global search. The paid duo uses its average Elo as the center. Planner includes its party when calculating ranges.
- Both queued paths use World.assemble_ranked, identical party-group selection, three-sample waiting preference and identical team partition scoring. The pre-existing human search radius and target-gap parameters are intentionally preserved. Account choice, activity gates, paid-duo commitments, real queue arrivals, invitation decisions, cooldowns, room capacity and match engine stay in place.
- Manual animation/timers and LIVE clock ticks are still different scheduling interfaces; no claim of equal real-time wait distributions until measured in full career simulations.
- Regression: ranked_search_policy_test.gd (pure policy), roster_expansion_test.gd (1155-slot migration), live_faceit_test.gd (LIVE ranges and membership).
