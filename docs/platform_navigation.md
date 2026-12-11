# Platform-first navigation

The career simulation remains one shared saved world. The former overview dashboard is replaced by a neutral, zero-tab start page. No NPC data, progression or activity is removed.

| Site | Native pages |
| --- | --- |
| LINK | Identity, messages, personal news, awards |
| FACEIT | Account profile, matchmaking, ranking, live, statistics |
| HLTV | Pro scene, clubs, official statistics, tournaments, contracts, amateur roster, club market |
| AIM HUB | Duels, ladders, cups, off-server training, attributes and roles |
| CYBERSHOKE | DM, records, coaching and profile |
| Global | Clock, calendar, recovery scheduling, mail, settings |

Internal page IDs are retained for existing gameplay callbacks; the browser assigns ownership separately. Legacy `team` and `market` shortcuts point to HLTV; old home bookmarks map to the appropriate site. HLTV uses the existing `scene` site key. The start page no longer runs old dashboard clock refreshes. The old dashboard code remains for compatibility pending a runtime audit.

Source-only change. No new simulation, CI run, game launch or performance benchmark initiated. Real in-game screenshot and navigation regression checks remain required.
