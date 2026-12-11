# FACEIT matchmaking workspace

The matchmaking lobby uses one platform navigation (left sidebar), one account/search header, and one match-search action. On compact displays the same button and live status are moved above the party roster so the primary action remains visible without scrolling; larger displays retain the side queue panel. The pre-login workspace has no sidebar or disabled site routes. Local account transitions, PIN, balance, and saved slots continue to use FaceitAccounts.

## Routes
- PLAY: matchmaking lobby, five party slots, actual queue population, current account Elo, map preference, recovery limits, recent form.
- MATCHES: shared paginated detailed-match archive; legacy personal history remains readable if the archive is unavailable.
- STATS: personal statistics without a second archive tab inside FACEIT.
- SOCIAL, LADDER, LIVE, FACEIT_MONTHLY, FACEIT_SEASON: existing pages and actions.
- ACCOUNTS / AVATARS: local account settings; no duplicated Play button.

## Unified ranked simulation
Manual player search, autonomous LIVE NPC search, and offline daily NPC resolution now use the same persisted owner-level queue as their source of eligible participants. Queue intent is decided by the NPC's live ranked-interest rules or an active ranked-work contract; online presence alone does not force a match. Existing availability, work/school, training, recovery, injury, moderation, account-owner uniqueness, queue patience, and invitation refusal rules remain authoritative.

All three paths use RankedPolicy's staged Elo search and shared team partitioner. The NPC selected as the search anchor determines the rating center; the pool widens through the same ordered radius stages until a complete lobby exists. Party members remain pinned together, while solo searches anchor on one NPC. The background resolver records its search center, accepted radius, hour, and autonomous-search provenance in each frozen match job.

Background NPC matches consume accepted queue entries exactly once. A declined invitation leaves non-decliners waiting and applies the existing decline cooldown only to the decliner. Queue entries already reserved by a player search or active LIVE match are excluded, preventing double-booking across manual, LIVE, and offline resolution. Match simulation, identity freezing, settlement receipts, complete career history, rating, training, chemistry, moderation, and social effects continue through the existing background settlement pipeline.

The LIVE room limit remains a presentation/concurrency limit, not a population cap on the persisted queue. NPCs who cannot enter a LIVE room remain eligible for a later queue opportunity until their existing patience expires.

## Visual implementation
faceit_matchmaking_design.gd provides reusable map cards with full-bleed existing art, cached gradient and vector invitation art, and native Godot button/hover/focus states. The dashboard renders only the active page, and the queue activity summary retains its existing refresh cadence. The final team badges are handled by match_result_badge.gd.
