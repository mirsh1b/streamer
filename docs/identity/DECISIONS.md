# Design decisions

Accepted direction: separate person, FACEIT account, LINK and darknet identity. Player and NPC follow the same rules. No balance or simulation simplification. Stable internal person ID survives zero accounts, transfers and nickname changes. Account statistics and followers belong to the account; personal ties remain with people. Keep current account and career mechanics intact during stage 1.

Stage 1A engineering choice: derived diagnostic snapshot rather than a second persistent ownership ledger, so no divergence or migration risk is introduced before integration. LINK/darknet keys are internal reservations, not registration. Do not expose private owner or holder information in public UI. Distinguish holder from actual match operator.

Open decisions: qualification rules for legitimately purchased high-Elo accounts; details of disclosure and verification; how legacy ambiguous relationship edges will migrate. Resolve before changing those systems.
