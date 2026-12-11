# NPC LIFE BALANCE — match-count quotas

Owner decision: remove fixed daily, weekly and consecutive FACEIT/official map count restrictions for every physical person, including the playable career and athlete identities.

- Availability still depends on the existing clock, commitments, sleep, breaks, fatigue, injury, energy (player), matchmaking, voluntary queue intent and account restrictions.
- Daily/weekly counts and consecutive streaks remain historical statistics. Do not reset these ledgers in existing saves.
- Alternate accounts continue to share physical-person activity and recovery; they cannot bypass busy time or fatigue.
- Planned match counts are requested targets, not permissions to play. The plan's input guard is based on the number of minutes in a day, not the former five-map limit.
- DARKNET forecasts use free calendar windows and shift time rather than remaining match quotas. Actual completion still depends on real games and availability.
- Separate AIM duel/training limits and engine concurrency limits are unchanged; those are not FACEIT/official match-count restrictions.
- No simulations, Godot runs or tests were launched for this change by request. Regression expectations were updated for the new rule. Actual match-volume distribution and performance remain unmeasured.
- Follow-up: audit full-day professional commitments, personal scheduling, queue intent and fatigue using existing saves before changing further balance parameters.

## Clocked obligations — first implementation

- Official group-stage matchdays are determined by actual pairings; only finalists are booked for the final when standings are known. Upcoming matches reserve preparation time, then recorded map durations take over. Each map occupies ten setup minutes plus the engine's round duration; BO3 maps are sequential, not a fixed 60-minute block.
- Actual intervals are stored on the physical person and survive save/load and midnight. FACEIT/AIM/DM and paid-work forecasts respect the same intervals. Team sessions use the existing 90-minute training duration and real scrim duration.
- Clocked careers schedule ordinary mix fixtures at 18:00 rather than awarding maps at midnight. Unpaired mixes and cup participants are excluded from this fixture. Individual NPC practice is scheduled for a real 30-minute slot; it may be missed when the person is occupied.
- Sleep recovery is applied at scheduled wake time, with actual elapsed available minutes reduced by late matches, AIM and DM. Sports duties and travel have time windows; free evenings remain possible.
- The previous day's non-clocked compatibility paths remain conservative where no intra-day time exists. Existing saves on their already-settled current day do not replay legacy training or mix results. Full retroactive reconstruction is not attempted.
- Manual official, trial and legacy amateur actions now select an available lineup before advancing the actual map duration, with refused actions refunded. Scheduled official lineups exclude physical players already busy in another mode; incomplete lineups forfeit without invented map results. The old NPC activity test expectations now describe group off-days and overnight occupation.
- Remaining: full event-by-event settlement at each individual map finish, detailed travel/meal/social scheduling, legacy compatibility callers, and regression execution still need verification. No gameplay, compilation, tests or simulation was run.

## Follow-up — personal timetable and completion boundaries

- Work/school and identity-specific 15–30 minute commutes share one window across ranked, DM, AIM, forecasts and fixture admission. Two short deterministic meals (15–30 minutes) yield to actual recorded practice and match intervals; errands carry over midnight correctly. No meal grants free energy or progression.
- Paid-work forecasts subtract known sleep, practice, errands, meals, cooldown and work windows. Future attendance remains a forecast, not a guarantee.
- Individual training now reserves the actual slot and settles progression at its end, with persistent idempotent finish slots. An interrupted start can retry at most twice, one hour apart, before 20:30. Old already-settled practice is not replayed.
- Team planning no longer rejects the entire evening because someone is tired or in a game at midnight. Actual lineup checks still enforce occupied time and fatigue. Active human FACEIT participants cannot be selected into another fixture; presence gives active FACEIT matches priority over upcoming reservations. AIM/DM departures feed the common recovery clock.
- No additional FACEIT map quotas, match-result formula changes or test/simulation execution. The original official-series settlement still needs per-map chronological event refactoring, including cross-midnight publication; do not claim this is finished or tested.

- Actual live FACEIT start/end timestamps (including player-driven rooms), timed AIM duels and recorded DM departures now feed the same physical-person interval ledger. Missing legacy start timestamps are not fabricated. Forecasts also exclude existing AIM holds; overnight errands are placed on the actual following day. Meals can move after a completed recorded session instead of being lost or blocking an ongoing match.

- Clock-driven team training and scrims now settle at their actual finish boundary, with persistent pending sessions and compact real match evidence. The calendar stops at each pending finish and applies skills, fatigue, reports and chemistry once. Existing non-clocked callers retain immediate settlement for compatibility. NPC retirement also respects recorded activity intervals and active AIM cup holds across midnight. This does not yet convert official BO3 tournaments into a persistent per-map event queue.

## Individual preferences and seasonal phases

- Stable identity-specific affinities for FACEIT, DM, AIM and individual practice, plus discipline affecting practice intent and post-match break length. Preferences multiply voluntary intent, never create quotas or bypass physical availability. Existing native ranked-intent shortcut is retained for day-one compatibility; subsequent decisions use the shared script path so the new mutable phase cannot be ignored.
- Persistent fictional phases: competition day, season, offseason, bench (actual selected lineup), free agent after club career, voluntary holiday, and recovery based on sustained overload. They change optional activity motivation, not Elo/skills or the outcomes of a match. Existing started tournaments remain intact.
- Calendar assumption for this fictional game: winter competition break December 23–January 7 and summer break July 8–21. Regular club fixtures pause and new cup starts move to the next valid Thursday; amateur events and FACEIT remain available. No real-person private habits are asserted. The exact dates and intent multipliers are design defaults, not measured balance results.

## Professional team timetable

- Clocked careers plan individual appointments at 12:00 (60-minute demo, tactics, opponent analysis or 90-minute bootcamp practice), plus separate real scrim maps at 14:30 and 18:00 on available training days. Club fixtures override scrim plans; each subsequent map revalidates the roster, injury, fatigue, actual occupied time and work/school. Amateur/legacy planning keeps the previous evening format.
- Bootcamp is currently a concentrated three-day club training block on a staggered six-week cadence, not a travel/hotel economy. All scheduled starts and actual finishes use the shared clock, including the human club. The new group practice chemistry bonus uses real completed practice minutes, decays, and does not invent maps/wins/trade evidence. Demo/tactics use the existing growth budget and mental attribute group. The chosen appointment times, cadence and small chemistry bonus are design defaults subject to measurement.
- Old settled plans do not replay. Existing plan readers can use next_session, appointment, boundaries and session_spans. The full official BO3 result publication refactor and dedicated graphical schedule still remain. No test or simulation execution.

- Session reservation lookup is indexed by physical participant, avoiding a scan of every team's appointments on every NPC queue decision. Bench players are not automatically reserved for the starting lineup, but may be selected if available. A second scrim is chosen by collective team appetite and bootcamp context; individual rest preference changes post-match recovery choices. Before a team activity, the actual elapsed rest is applied to the lineup snapshot. Seasonal projections also respect shifted future cup dates.

## Official series chronology

- Scheduled clocked club fixtures now persist one real engine result at a time. The calendar stops at actual map finish, applies the existing official settlement code once, updates fatigue/skills/HLTV/club stats and only then starts the next BO3 map. Tournament standings, awards and prizes are settled after the series ends. The same authoritative settlement helper is reused by legacy immediate callers.
- The current map's physical participants are reserved through the finish boundary, including the main player. Pending evidence and RNG state survive JSON save/load; player map energy/counters are charged at actual starts. Pending contracts/transfers are protected at midnight. Unavailable rosters still forfeit instead of inventing results. The legacy amateur and manual official paths are not converted to this persistent queue.
- No compilation, gameplay, tests or simulations have been run. In particular save/load of a pending official series, exceptional multi-day overtimes, human contract transitions, and numerical/performance regression require explicit verification before release.

- The early world-calendar plan now receives the actual clocked mode, so DARKNET forecasting sees the same new pro schedule. Club overview and team details list today's real appointments and estimated scrim times instead of fixed Tuesday/Thursday 18:00 labels. The existing card layout is retained; no graphical verification was run. Official roster selection excludes the other team's physical IDs; live queue admission also waits for pending training/scrim settlement at the precise completion boundary. For clocked official matches the hero needs enough energy to begin one map, not the theoretical maximum BO3; each next map rechecks condition and energy.

## Non-robotic activity rhythms (v2)

- FACEIT appetite is independent of skill, club tier and official performance. The fictional identity distribution includes very low ranked interest (0.03–0.18 multiplier) and strong grinders (up to 2.4). Optional authored life_preferences can override traits without altering skills. No personal biography is asserted. The former 3% floor per queue tick is removed after the introductory day; voluntary intent uses 10,000-point resolution. Paid work still uses its own intent and availability.
- Identity-specific 9–32-day activity focus periods with gradual transitions, daily mood variation and independently weighted ranked, team, individual practice, DM, AIM, rest and outside hobbies. The current daily factors are persisted; pure date/identity fallback gives consistent future forecasts and old-save behavior. The phase changes voluntary desire, not competitive results or guaranteed match counts.
- Rare urgent outside obligations, social plans and other-game evenings consume finite calendar windows. Voluntary off-platform activities never create fake match/training history. A real existing match takes precedence; urgent obligations can make a future roster unavailable, with the existing substitute/forfeit logic. Forecasts use the same event window. No real external game is simulated.
- Pro teams have identity-specific intensity, varying optional rest days, variable practice focus/start/length and mutually agreed scrim start jitter. Official preparation is still booked, and actual availability/condition remain authoritative. New probabilities and duration ranges are design defaults, not measured balance results. No tests, builds or simulations executed.
