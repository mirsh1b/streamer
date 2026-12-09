extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Balance = preload("res://scripts/elo_balance.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

func _rating_total(c: Dictionary) -> int:
	var total := int(Balance.snapshot(c["faceit_players"])["total_elo"])
	for a in Accounts.state(c)["npc"].values():
		total += int(a["elo"])
	return total - int(Accounts.state(c)["minted_elo"])
const Life = preload("res://scripts/living_world.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Save = preload("res://scripts/save_manager.gd")

func _check(c: Dictionary) -> void:
	var s := Life.ensure(c)
	var ids := {}
	for tag in s["clubs"]:
		var roster: Array = s["clubs"][tag]["roster"]
		assert(roster.size() >= 5 and roster.size() <= 7)
		for id in roster:
			assert(not ids.has(id), "One player cannot start for two clubs.")
			ids[id] = true
			assert(World.profile(c, id)["career_life"]["club"] == tag)
		var lineup := Pro.lineup(c, Pro.team(tag, c), false)
		for p in lineup:
			assert(World.profile(c, p["id"])["name"] == p["name"])
	for id in s["mixes"]:
		var roster: Array = s["mixes"][id]["roster"]
		assert(roster.size() == 5)
		for member in roster:
			assert(not ids.has(member))
			ids[member] = true
			assert(World.profile(c, member)["career_life"]["mix"] == id)

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var s := Life.ensure(c)
	_check(c)
	var p: Dictionary = World.profile(c, "npc_0000")
	var before := int(p["matches"])
	var initial := _rating_total(c)
	c["day"] = 2
	World.advance_world(c)
	var daily := Balance.snapshot(c["faceit_players"])
	assert(initial == _rating_total(c), "Daily background Elo must be conserved.")
	print("BALANCE day 2: ", daily)
	assert(int(p["matches"]) in [before,before+1])
	assert(int(p["condition"]["steps"]) == 1)
	var after := int(p["matches"])
	World.advance_world(c)
	assert(int(p["matches"]) == after, "Day cannot be processed twice.")
	assert(int(c["matches"]) == 0)
	# A formerly low-rated NPC becomes eligible; actual offers and signings
	# use the same persistent identity rather than a synthetic professional.
	p["elo"] = 4500
	p["skill"] = 100.0
	for key in p["development"]["attributes"]:
		p["development"]["attributes"][key] = 100.0
	p["development"]["potential"] = 100.0
	p["career_life"]["birth_day"] = -17 * 365
	p["development"]["birth_day"] = -17 * 365
	for role in p["role_skills"]:
		p["role_skills"][role] = 100.0
	for tag in s["clubs"]:
		for id in s["clubs"][tag]["roster"]:
			var veteran := World.profile(c, id)
			veteran["career_life"]["joined"] = -100
			veteran["career_life"]["birth_day"] = -35 * 365
			veteran["development"]["birth_day"] = -35 * 365
			for role in veteran["role_skills"]:
				veteran["role_skills"][role] = 35.0
			veteran["skill"] = 35.0
			for key in veteran["development"]["attributes"]:
				veteran["development"]["attributes"][key] = 35.0
	for day in range(3, 71):
		Life.daily(c, day)
		c["day"] = day
		if day % 7 == 0:
			_check(c)
	assert(int(s["created"]) > 0 and int(s["transfers"]) > 0)
	assert(int(p["career_life"]["training"]) > 0)
	assert(not str(p["career_life"]["club"]).is_empty(), "A talented FACEIT player should receive a pro roster spot.")
	var tag := str(p["career_life"]["club"])
	var team := Pro.lineup(c, Pro.team(tag, c), false)
	var pro_before := int(p["career_life"]["pro_maps"])
	Life.record_pro(c, tag, team, true)
	assert(int(p["career_life"]["pro_maps"]) == pro_before + 1)
	assert(int(p["matches"]) == after)
	var save := Save.new()
	save.save_path = "user://living_world_test_%d.json" % Time.get_ticks_usec()
	assert(save.save_career(c))
	var restored := save.load_career()
	World.ensure_world(restored)
	_check(restored)
	assert(World.profile(restored, "npc_0000")["career_life"]["club"] == tag)
	assert(int(restored["living_world"]["last_day"]) == 70)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
	save.free()
	# Migration preserves existing FACEIT identity and historical statistics.
	var legacy := c.duplicate(true)
	legacy.erase("living_world")
	legacy.erase("club_market")
	for npc in legacy["faceit_players"]:
		npc.erase("career_life")
	World.ensure_world(legacy)
	assert(World.profile(legacy, "npc_0000")["matches"] == after)
	_check(legacy)
	print("PASS: unique club identities, autonomous days, youth scouting, transfers, amateur teams, professional records and save migration.")
	quit()
