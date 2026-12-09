extends SceneTree
const Roles = preload("res://scripts/role_system.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Negotiation = preload("res://scripts/role_negotiation.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	assert(Roles.Choice.needs_choice(c))
	assert(not Roles.Choice.choose(c,"INVALID"))
	assert(Roles.Choice.choose(c,"AWP"))
	var initial := Roles.player_data(c)
	assert(Roles.skill(initial,"AWP")>Roles.skill(initial,"ENTRY"))
	var skills: Dictionary = c["role_skills"].duplicate(true)
	var counts: Dictionary = c["role_matches"].duplicate(true)
	assert(Roles.Choice.choose(c,"IGL"))
	Roles.player_data(c)
	assert(c["role_skills"]==skills and c["role_matches"]==counts)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(not Roles.Choice.needs_choice(restored) and restored["preferred_role"]=="IGL")
	restored.erase("role_choice_confirmed")
	assert(Roles.Choice.needs_choice(restored))
	World.ensure_world(c)
	for p in c["faceit_players"]:
		assert(p["role_skills"].size()==5)
	var lobby := World.make_lobby(c, [], "MIRAGE", 42)
	Roles.prepare(lobby,"AWP",true,"WINDOW","MIRAGE")
	assert(lobby["role_plan_ours"]["roles"]["you"]=="AWP")
	assert(lobby["role_plan_ours"]["ct"]["you"]=="WINDOW")
	for side in ["ours","theirs"]:
		var plan: Dictionary = lobby["role_plan_"+side]
		var unique_roles := {}
		var unique_positions := {}
		for p in lobby[side]:
			unique_roles[p["role"]]=true
			unique_positions[p["ct_position"]]=true
		assert(unique_roles.size()==5 and unique_positions.size()==5)
		assert(plan["roles"].size()==5)
	var strong := lobby.duplicate(true)
	var weak := lobby.duplicate(true)
	for p in strong["ours"]:
		p["role_skills"][p["role"]]=100.0
		p["role_skill"]=100.0
	for p in weak["ours"]:
		p["role_skills"][p["role"]]=1.0
		p["role_skill"]=1.0
	assert(Roles.team_power(strong["ours"],strong["role_plan_ours"],true)>Roles.team_power(weak["ours"],weak["role_plan_ours"],true))
	var better := 0
	var worse := 0
	var sim := Sim.new()
	for seed_value in range(1,151):
		better += int(sim.simulate_match(c,"MIRAGE",seed_value,strong)["won"])
		worse += int(sim.simulate_match(c,"MIRAGE",seed_value,weak)["won"])
	assert(better>worse,"Role mastery must improve round results.")
	var result := sim.simulate_match(c,"MIRAGE",77,lobby)
	assert(result["scoreboard"][0]["role"]=="AWP")
	var profile := Roles.player_data(c)
	var previous := Roles.skill(profile,"AWP")
	Roles.experience(profile,"AWP",0.5)
	assert(Roles.skill(Roles.player_data(c),"AWP")>previous)
	assert(int(c["role_matches"]["AWP"])==1)
	var team: Array = lobby["ours"]
	var plan: Dictionary = lobby["role_plan_ours"]
	var preferred := {}
	for p in team:
		preferred[p["id"]] = Roles.preferred_ct("MIRAGE", str(plan["roles"][p["id"]]))
	var signatures := {}
	var effects := {}
	for seed_value in range(4096):
		var outcome := Negotiation.evaluate(team, plan["roles"], plan["ct"], preferred, {"seed": seed_value, "style": "BALANCED"})
		signatures[outcome["signature"]] = true
		var vector := PackedStringArray()
		for p in team:
			if p["id"] != "you":
				var reaction: Dictionary = outcome["reactions"][p["id"]]
				vector.append("%.3f/%.3f/%d" % [reaction["stress"], reaction["commitment"], reaction["relationship_delta"]])
		effects[";".join(vector)] = true
	assert(signatures.size() == 4096 and effects.size() > 2000, "Response vectors must have distinct mechanical consequences.")
	var calm := Roles.assign(team, "AWP", true, "WINDOW", "MIRAGE", {"seed": 4095, "style": "TEAM FIRST"})
	var firm := Roles.assign(team, "AWP", true, "WINDOW", "MIRAGE", {"seed": 4095, "style": "FIRM"})
	assert(calm["roles"]["you"] == "AWP" and firm["roles"]["you"] == "AWP")
	assert(float(calm["friction"]) < float(firm["friction"]))
	var replay := Roles.assign(team, "AWP", true, "WINDOW", "MIRAGE", {"seed": 4095, "style": "TEAM FIRST"})
	assert(calm == replay, "Rebuilding the screen must not reroll the negotiation.")
	print("PASS: %d response vectors; %d mechanical vectors; role coverage and impact. Wins %d vs %d." % [signatures.size(), effects.size(), better,worse])
	quit()
