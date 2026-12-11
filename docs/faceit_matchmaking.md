# FACEIT matchmaking workspace

The matchmaking lobby uses one platform navigation (left sidebar), one account/search header, and one match-search action. On compact displays the same button and live status are moved above the party roster so the primary action remains visible without scrolling; larger displays retain the side queue panel. The pre-login workspace has no sidebar or disabled site routes. Local account transitions, PIN, balance, and saved slots continue to use FaceitAccounts.

## Routes
- PLAY: matchmaking lobby, five party slots, actual queue population, current account Elo, map preference, recovery limits, recent form.
- MATCHES: shared paginated detailed-match archive; legacy personal history remains readable if the archive is unavailable.
- STATS: personal statistics without a second archive tab inside FACEIT.
- SOCIAL, LADDER, LIVE, FACEIT_MONTHLY, FACEIT_SEASON: existing pages and actions.
- ACCOUNTS / AVATARS: local account settings; no duplicated Play button.

## Matchmaking
Map preference tiles call the existing selected-map handler. A map preference is not a guaranteed map. The acceptance dialog preserves the original 15-second timer, acceptance/cancel callbacks, and vote selection; its confirmation indicators use only the recorded queue_accepted value. The final vote still goes through FaceitRules.vote.

The search button exposes the existing calendar, break, party, eligibility and matchmaking restrictions before invoking the normal queue handler. Party invitation/removal and account transitions are not simulated by the UI. No ELO, NPC activity, queue timing, rating, economy, or match engine balance was changed.

## Visual implementation
faceit_matchmaking_design.gd provides reusable map cards with full-bleed existing art, cached gradient and vector invitation art, and native Godot button/hover/focus states. The dashboard renders only the active page, and the queue activity summary retains its existing refresh cadence. The final team badges are handled by match_result_badge.gd.
