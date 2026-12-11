extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Life = preload("res://scripts/living_world.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Balance = preload("res://scripts/elo_balance.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Generations = preload("res://scripts/npc_generations.gd")

func _rating_ledger(c: Dictionary) -> int:
	var total := int(Balance.snapshot(c["faceit_players"])["total_elo"])
	for a in Accounts.state(c)["npc"].values():
		total += int(a["elo"])
	return total - int(Accounts.state(c)["minted_elo"]) + int(c.get("faceit_season_clock", {}).get("npc_removed", 0)) + Generations.ledger_adjustment(c)
const Save = preload("res://scripts/save_manager.gd")

func _require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _check(c: Dictionary) -> bool:
	var state := Life.ensure(c)
	var index := Life.index(c)
	if not _require(index.size() == World.POPULATION, "NPC population changed"):
		return false
	var assigned := {}
	for kind in ["clubs", "mixes"]:
		for tag in state[kind]:
			var roster: Array = state[kind][tag]["roster"]
			if not _require((roster.size() >= 5 and roster.size() <= 7) if kind=="clubs" else roster.size()==5, "Invalid roster size"):
				return false
			for id in roster:
				if not _require(index.has(id) and not assigned.has(id), "Missing or duplicate roster identity"):
					return false
				assigned[id] = true
	for p in index.values():
		if not _require(int(p["elo"]) >= 400 and p["history"].size() <= 20 and p["career_life"]["relations"].size() <= 12, "Invalid NPC bounds"):
			return false
	var cups := Cups.state(c)
	if not _require(cups["archive"].size() <= 30 and cups["events"].size() <= 3, "Unbounded tournament archive"):
		return false
	for event in cups["archive"]:
		if not _require(bool(event["finished"]) and event["matches"].size() == 4 and event["champion"] in event["teams"] and event["runner_up"] != event["champion"], "Invalid tournament final"):
			return false
	return true

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	Calendar.state(c)
	Rules.sync_season(c)
	var initial_ledger := _rating_ledger(c)
	var save := Save.new()
	save.save_path = "user://release_soak_%d.json" % Time.get_ticks_usec()
	var start := Time.get_ticks_msec()
	for day in range(1, 3654):
		Calendar.advance(c, 1440)
		if day % 30 == 0 or day == 3653:
			if not _check(c):
				save.free()
				return
		if day % 30 == 0 or day == 3653:
			if not _require(_rating_ledger(c) == initial_ledger, "Unexplained NPC Elo creation or loss"):
				save.free()
				return
			print("BALANCE day ", int(c["day"]), " season ", Rules.season_number(c), ": ", JSON.stringify(Balance.snapshot(c["faceit_players"])))
		if day % 365 == 0:
			if not _require(save.save_career(c), "Annual save failed"):
				save.free()
				return
			var loaded := save.load_career()
			if not _require(int(loaded["day"]) == int(c["day"]) and loaded["faceit_players"].size() == World.POPULATION, "Annual save reload mismatch"):
				save.free()
				return
			c = loaded
			print("SOAK day %d; static memory %d bytes; elapsed %d ms" % [int(c["day"]), OS.get_static_memory_usage(), Time.get_ticks_msec()-start])
		Report.day(day,3653,{"calendar_day":c["day"],"population":c["faceit_players"].size(),"elapsed_ms":Time.get_ticks_msec()-start,"memory_bytes":OS.get_static_memory_usage()})
	if not _require(int(c["day"]) >= 3654 and int(Cups.state(c)["edition"]) >= 250, "Ten-year progression incomplete"):
		save.free()
		return
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save.save_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path + suffix))
	save.free()
	print("PASS: 3653 career days with annual save/reload and tournament invariants.")
	quit(0)
