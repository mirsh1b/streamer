# FACEIT matchmaking workspace

The matchmaking lobby uses one platform navigation (left sidebar), one account/search header, and one match-search action. On compact displays the same button and live status are moved above the party roster so the primary action remains visible without scrolling; larger displays retain the side queue panel. The pre-login workspace has no sidebar or disabled site routes. Local account transitions, PIN, balance, and saved slots continue to use FaceitAccounts.

## Routes
- PLAY: matchmaking lobby, five party slots, actual queue population, current account Elo, map preference, recovery limits, recent form.
- MATCHES: shared paginated detailed-match archive; legacy personal history remains readable if the archive is unavailable.
- STATS: personal statistics without a second archive tab inside FACEIT.
- SOCIAL, LADDER, LIVE, FACEIT_MONTHLY, FACEIT_SEASON: existing pages and actions.
- ACCOUNTS / AVATARS: local account settings; no duplicated Play button.

## Unified ranked simulation
Manual and planner searches register a group in the same owner-level scheduling view as autonomous NPC entrants. The LIVE dispatcher chooses anchors by the existing queue age and rotating tie policy; registered controller groups can be anchors or ordinary candidates. It uses the same Elo stages, capacity budget, group constraints and team partitioner for all participants. An offer containing the interactive account is routed to its controller after selection; the UI and planner never perform a second matching pass. A pending interactive offer or match counts against the same room limit.

The scheduling view projects explicit party consent without manufacturing persistent autonomous arrivals. All ten physical owners must be distinct and free. Groups are indivisible. If random party selection cannot fill a legal room, a bounded capacity pack tries complete compatible registered parties without splitting them. Incompatible anchors do not spend the live assembly-attempt budget. A blocked participant cannot invalidate an otherwise viable unrelated room. NPC acceptance is resolved exactly once; a declined NPC receives the same 30-minute cooldown as a declining interactive participant, and other autonomous entrants retain their queue age. Interactive acceptance remains a controller action. Cancel/reload releases transient reservations without clearing the NPC queue. A replay request starts an ordinary new search rather than a private instant ranked match.

The offline daily resolver uses the same ranked attempt helper on its existing evening snapshot; it has no active interactive controller. Queue arrival rates, Elo bands, NPC patience, availability, account selection and simulation settlement rules are unchanged. The LIVE room limit and per-window budget are existing capacity constraints, now applied to all admitted LIVE matches.

## Visual implementation
faceit_matchmaking_design.gd provides reusable map cards with full-bleed existing art, cached gradient and vector invitation art, and native Godot button/hover/focus states. The dashboard renders only the active page, and the queue activity summary retains its existing refresh cadence. The final team badges are handled by match_result_badge.gd.

## Autonomous CS modes (independent of player participation)

The mode engines are advanced by game time, not by opening their UI pages or joining a server:

- **CYBERSHOKE / Deathmatch:** `CareerCalendar.advance` calls `DM.advance` directly for every calendar segment, even when no main-scene callback or human session exists. `DM.sync` independently fills all three servers with eligible NPCs when the player has no active session; `_simulate_slice` resolves NPC-vs-NPC combat and persists kills, deaths, headshots, weapon totals, daily stats, DM career records, training load, form and progression. The player's connected session only adds the player's own row and personal-session accounting. A reload ends the human connection once but preserves valid NPC roster state; it does not invent wall-clock offline time.
- **AIM duels:** `Aim.advance_npc_duels` is called at each persisted daily NPC duel window. It selects NPCs from their own availability, interest, fatigue, injury, moderation, FACEIT and DM commitments, then settles both competitors' rating, statistics, monthly records, practice and form without requiring a human opponent.
- **AIM cups:** registration arrivals and close times are now synchronized at their actual calendar boundaries. NPC-only brackets expose their persisted `next_round_at` to the calendar, so each unattended round advances at its scheduled time, including rounds that continue past midnight. NPC entrants receive match records, practice, form, rewards and cup history. If the human entered a cup but does not play, the existing deadline/forfeit rule removes the human while the NPC bracket continues.
- **Club tournaments and the Amateur Circuit:** the 18:00 calendar event runs regardless of whether the human is eligible or present. The human eligibility flag controls only the human lineup; NPC-vs-NPC matches, substitutions/forfeits, map settlement, team records, player development and prizes continue independently.

These systems advance with the in-game calendar. Closing the application does not advance game time in real time; no wall-clock offline simulation is implied.

## Ranked party eligibility
The standard party rule is symmetric: if the lowest member is below 2000 Elo, the full highest-minus-lowest spread must be at most 1000. If every member is at least 2000 Elo, there is no upper rating limit. Human invitations, party validation, teammate discovery, autonomous NPC friend groups and public LFG use this policy. Existing rare trusted-friend and professional-roster exceptions in human social parties retain their reduced-Elo treatment; public LFG does not grant those exceptions. Matchmaking search radii and team balancing are unchanged.
