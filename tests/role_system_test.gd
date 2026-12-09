extends SceneTree
const Roles = preload("res://scripts/role_system.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Sim = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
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
	print("PASS: role coverage, CT positions, choice, impact, persistence. Wins %d vs %d." % [better,worse])
	quit()
