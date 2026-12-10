extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const World = preload("res://scripts/faceit_world.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Save = preload("res://scripts/save_manager.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Rules = preload("res://scripts/faceit_rules.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	Cups.state(c)
	var s := Clock.state(c)
	assert(Clock.stamp(c) == "05.01.2026  08:00")
	assert(Clock.begin(c, "TRAINING"))
	Clock.advance(c, 90, true)
	assert(c["day"] == 1 and s["minute"] == 570 and s["energy"] == 72)
	assert(Clock.begin(c, "FACEIT"))
	Clock.advance(c, 60, true)
	assert(c["day"] == 1 and s["minute"] == 630 and s["energy"] == 52)
	var npc: Dictionary = c["faceit_players"][0]
	var before := int(npc["matches"])
	Clock.advance(c, 60)
	assert(int(npc["matches"]) == before)
	s["energy"] = 0
	assert(not Clock.begin(c, "FACEIT"))
	assert(not Clock.begin(c, "TRAINING"))
	assert(Clock.begin(c, "REST"))
	Clock.add_energy(c, 18)
	assert(s["energy"] == 18)
	Clock.advance(c, 680)
	assert(not Clock.begin(c, "FACEIT"))
	Clock.advance(c, Clock.minutes_to_morning(c))
	assert(c["day"] == 2 and s["minute"] == 480)
	assert(s["training"] == 0 and s["matches"] == 0)
	assert(int(npc["matches"]) in [before,before+1], "NPC may play or recover on a new day.")
	assert(int(npc["condition"]["steps"]) == 1)
	Clock.add_energy(c, 100)
	assert(s["energy"] == 100)
	s["training"] = Clock.MAX_TRAINING
	assert(not Clock.begin(c, "TRAINING"))
	Clock.advance(c, 1440)
	assert(c["day"] == 3 and Cups.state(c)["events"].is_empty())
	Clock.advance(c, 600)
	assert(Cups.state(c)["events"].size() == 3)
	assert(int(Cups.state(c)["last_day"]) == 3)
	var before_events: int = Cups.state(c)["events"][0]["matches"].size()
	Clock.advance(c, 60)
	assert(Cups.state(c)["events"][0]["matches"].size() == before_events)
	var club_player := Data.fresh_career()
	var ps := Pro.state(club_player)
	ps["contract"] = {"tag":"POL","tier":"T3","start":1,"end":100,"daily":20}
	ps["confidence"] = 100
	Cups.state(club_player)
	club_player["day"] = 3
	var club_clock := Clock.state(club_player)
	club_clock["minute"] = 990
	assert(Cups.player_reserve(club_player, 3) == 1)
	assert(not Clock.begin(club_player, "TRAINING"), "An activity ending at fixture time must not occupy the player.")
	var occupied_player: Dictionary = club_player.duplicate(true)
	Clock.advance(occupied_player, 90, true)
	assert(int(Pro.state(occupied_player)["matches"]) == 0)
	assert(Clock.state(occupied_player)["history"][0]["activity"] == "MISSED CLUB MATCH")
	Clock.advance(club_player, 90, false)
	assert(int(ps["matches"]) == 1 and club_clock["minute"] == 1140 and club_clock["energy"] == 80)
	var seasonal := Data.fresh_career()
	seasonal["day"] = Rules.SEASON_DAYS
	World.ensure_world(seasonal)
	seasonal["elo"] = 3150
	seasonal["peak_elo"] = 3200
	Rules.sync_season(seasonal)
	Clock.state(seasonal)["minute"] = 1439
	Clock.advance(seasonal, 1)
	assert(int(seasonal["day"]) == Rules.SEASON_DAYS + 1)
	assert(int(seasonal["elo"]) == 3000 and int(seasonal["peak_elo"]) == 3200)
	assert(int(seasonal["faceit_season_clock"]["resets"]) == 1)
	assert(int(seasonal["faceit_season"]["own_start"]) == 3000)
	var legacy := {"day": 7}
	assert(Clock.state(legacy)["minute"] == Clock.MORNING and legacy["day"] == 7)
	var save := Save.new()
	save.save_path = "user://calendar_test_%d.json" % Time.get_ticks_usec()
	Clock.record(c, "TEST", Clock.stamp(c))
	assert(save.save_career(c))
	var loaded := save.load_career()
	assert(Clock.state(loaded)["minute"] == s["minute"])
	assert(Clock.state(loaded)["history"].size() == 1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
	save.free()
	await _check_frame_budget()
	await _check_midnight_sleep()
	print("PASS: elapsed minutes, activity limits, NPC daily rollover, scheduled cups and save round trip.")
	quit()


# A sequence of individually cheap LIVE segments must still yield collectively.
func _check_frame_budget() -> void:
	var c := Data.fresh_career()
	var counters := {"frames":0,"minutes":0,"segments":0}
	var count_frame := func(): counters["frames"] += 1
	process_frame.connect(count_frame)
	var simulate := func(_start: int, minutes: int, _excluded: Array) -> void:
		OS.delay_usec(2000)
		counters["minutes"] += minutes
		counters["segments"] += 1
	await Clock.advance(c,180,false,[],self,simulate)
	process_frame.disconnect(count_frame)
	assert(int(counters["frames"])>0,"Small LIVE steps starved rendering")
	assert(int(counters["minutes"])==180 and int(counters["segments"])==12)
	assert(int(c["day"])==1 and int(Clock.state(c)["minute"])==660)
	print("PASS: cumulative frame budget preserves all twelve LIVE segments.")


# The sleep-debt calculation used to normalize 1440 to 1439, losing midnight.
func _check_midnight_sleep() -> void:
	var c := Data.fresh_career()
	c["day"] = 3
	World.ensure_world(c)
	c["living_world"]["last_day"] = 3
	Cups.state(c)["last_day"] = 3
	var s := Clock.state(c)
	s["minute"] = 1439
	s["energy"] = 35
	s["training"] = 2
	s["matches"] = 1
	var cursor := {"next": 2*1440+1439}
	var simulate := func(start: int, minutes: int, _excluded: Array) -> void:
		assert(start == int(cursor["next"]), "LIVE time repeated or skipped at midnight")
		cursor["next"] += minutes
	var duration := Clock.minutes_to_morning(c)
	var remaining := duration
	while remaining > 0:
		var step := mini(60, remaining)
		var before := int(c["day"])*1440+int(Clock.state(c)["minute"])
		await Clock.advance(c,step,true,[],self,simulate)
		var after := int(c["day"])*1440+int(Clock.state(c)["minute"])
		assert(after-before == step, "Sleep must advance actual calendar time")
		if remaining == duration:
			assert(c["day"] == 4 and s["training"] == 0 and s["matches"] == 0)
		remaining -= step
	assert(c["day"] == 4 and s["minute"] == Clock.MORNING)
	assert(int(c["living_world"]["last_day"]) == 4)
	assert(int(s["energy"]) == 35, "Midnight alone must not restore energy")
	Clock.complete_sleep(c,duration)
	assert(s["energy"] == 100 and s["last_sleep_minutes"] == duration and s["awake_minutes"] == 0)
	print("PASS: midnight, uninterrupted LIVE timeline, full sleep to 08:00, daily counters and recovery.")
