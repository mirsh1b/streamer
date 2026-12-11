# FACEIT monthly ladders

The FACEIT monthly page now has two separate calendar-month standings.

| Rule | OPEN | GLOBAL |
| --- | --- | --- |
| Eligibility | Main accounts without a professional contract | Main accounts, including contracted professionals |
| Qualification | 10 completed ranked games in the calendar month | Same |
| Sorting | Current main-account Elo; stable participant ID breaks ties | Same |
| Rewards | Existing $900 fund / top 10 | $9,000 fund / top 10; same prize for NPCs and hero |
| Archive | Full recorded entries for newly closed months; existing top-ten archive retained | Full recorded entries, including players who did not qualify |

Both use the same settled match hooks in `faceit_world.gd` and `career_progress.gd`. Main accounts only, no alternate/boosting account qualification. Generated world history is not counted in new qualification. Match serials prevent replay from adding points twice. OPEN preserves its previous eligibility checks at settlement and month close; GLOBAL ignores only professional-contract status. Signing a pro contract does not erase the GLOBAL counter. The same rules apply to the player and NPCs.

The page includes separately themed mode tabs, a prominent period selector with older/newer navigation across every saved month, paginated rankings, and user-selectable sorting by Elo, matches, wins, losses, win rate, prize or official place in either direction. Sorting changes display order only: frozen official ranks, podium, qualification and payouts remain Elo-based (legacy archives retain their recorded ranking). The local browser preserves the mode, selected archived month, sort key/direction, page and search across tabs, profile navigation and save reload. Live month uses a zero sentinel so it follows the calendar. Partial recoveries explicitly distinguish a confirmed count from a lower bound. Search by nickname or ID to see a recorded player, including players below ten matches, a current ban, no account, inactive status, or a professional contract blocking OPEN. Full frozen entries in the new archives retain original rank, Elo, wins, games, preferred role and eligibility status.

## Why both ladders exist

OPEN is a competitive path for unsigned players to earn money and demonstrate their skill without competing against salaried professionals. GLOBAL is a world ranking open to every eligible main account, with much higher stakes. Signing a professional contract removes OPEN eligibility but leaves GLOBAL progress intact. Both rank by current Elo, require ten actual completed matches in the calendar month, and exclude alternate accounts, boosting, generated history and active bans. The in-game Russian and English rules explain both purposes, qualification, independent prizes and monthly reset.

| Place | OPEN | GLOBAL |
| --- | ---: | ---: |
| 1 | $250 | $2,500 |
| 2 | $180 | $1,800 |
| 3 | $120 | $1,200 |
| 4 | $90 | $900 |
| 5 | $75 | $750 |
| 6 | $60 | $600 |
| 7 | $45 | $450 |
| 8 | $35 | $350 |
| 9 | $25 | $250 |
| 10 | $20 | $200 |
| Total | $900 | $9,000 |

## Save compatibility

The existing `monthly_faceit_ladder` OPEN keys (`months`, `archive`, `income`, `closed_through`) remain unchanged; new `global_months`, `global_archive`, `global_partial` and `global_v1` fields are additive. On first access of a legacy save, the open calendar month(s) are recovered from retained real settled scoreboards, excluding generated-world cards. Explicit archived account/owner stamps are checked when present, and unstamped human games require a matching main-account history reference. Existing OPEN counters can supply a stronger lower bound: for months overlapping complete version-2 prehistory, subtract every possible generated win and loss first; if that archive is incomplete, do not use that ambiguous baseline. Merge overlapping evidence by the maximum proven wins and losses rather than adding the same games. Version 2 migration also repairs partial GLOBAL rows from the initial dual-ladder release, without rewriting OPEN or closed archives. The first new settlement excludes its own card from migration before incrementing either counter. Pruned or ambiguous historical results cannot be invented: the recovered GLOBAL month is marked partial. Old finalized months are not retrospectively reconstructed or paid. Existing OPEN records, history and rewards are not rewritten.

New matches qualify by archived completion time, not the live room start day: a room crossing midnight into a new month belongs to the new month. A match already counted in GLOBAL cannot be replayed into OPEN after leaving a professional club. At month rollover both snapshots close once. OPEN uses the original `monthly-ladder/<month>` payment key and GLOBAL uses a distinct `global-monthly-ladder/<month>` key. Both use the same hero-wallet / NPC Chronicle prize settlement as the original OPEN implementation. A player eligible for both standings can earn both independently. `income` tracks OPEN and `global_income` tracks GLOBAL. Each finalized archive stores its actual `pool` and `paid`; old prestige-only GLOBAL archives remain unchanged and receive no retroactive money. Unfilled prize positions are not paid. No NPC activity-frequency, Elo, or qualification changes.

## Verification coverage (not executed automatically)

The existing `tests/faceit_monthly_ladder_test.gd` includes the old OPEN regressions plus professional and human parity, nine/ten match threshold, replay/alias/generated history rejection, independent GLOBAL payouts, archive rollover, old prize-free archive preservation, save roundtrip and legacy migration. Run it only when requested. A real-game UI check and screenshots remain necessary before declaring the visuals verified.
