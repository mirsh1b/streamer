extends SceneTree

const Attributes = preload("res://scripts/player_attributes.gd")
const Roles = preload("res://scripts/role_system.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const LEVELS := [34.0,45.0,55.0,60.0,70.0,80.0,90.0,99.0]
const TEAM_GAMES := 100
const INDIVIDUAL_GAMES := 120
const ROLE_ORDER := ["ENTRY","AWP","SUPPORT","RIFLER","IGL"]

func profile(id: String, ovr: float, role: String) -> Dictionary:
	var p := {"id":id,"name":id,"skill":ovr,"elo":1800,"preferred_role":role,"role":role}
	var data := Attributes.ensure(p)
	for key in Attributes.MECHANICS + Attributes.MENTAL:
		data["attributes"][key] = ovr
	for key in Attributes.MAPS:
		data["maps"][key] = ovr
	var caps := {}
	for key in Attributes.MECHANICS + Attributes.MENTAL:
		caps[key] = 99.0
	data["talent_class"] = "PLAYER"
	data["potential"] = 99.0
	data["attribute_caps"] = caps
	data["talent_version"] = Attributes.TALENT_VERSION
	data["consistency"] = 75.0
	p["skill"] = ovr
	p["development"] = data
	p["condition"] = {"form":55.0,"fatigue":0.0,"confidence":50.0,"trend":0.0,"steps":0,"strain":0.0,"history":[]}
	var mastery := {}
	for role_name in Roles.ROLES:
		mastery[role_name] = ovr
	p["role_skills"] = mastery
	p["role_matches"] = {}
	assert(is_equal_approx(Attributes.overall(data),ovr))
	return p

func roster(prefix: String, values: Array) -> Array:
	var team: Array = []
	for i in range(5):
		team.append(profile(prefix+str(i),float(values[i]),ROLE_ORDER[i]))
	return team

func _initialize() -> void:
	var team_rows: Array = []
	for level in LEVELS:
		var ours := roster("team_a_",[level,level,level,level,level])
		var theirs := roster("team_b_",[60.0,60.0,60.0,60.0,60.0])
		var jobs: Array = []
		for i in range(TEAM_GAMES):
			jobs.append(Batch.job(ours,theirs,"MIRAGE",920000+i))
		var results := Batch.new().run(jobs,true)
		assert(results.size()==TEAM_GAMES)
		var wins := 0
		var kill_diff := 0.0
		for result in results:
			wins += int(result["won"])
			var ours_kills := 0
			var theirs_kills := 0
			for player in result["scoreboard"]:
				if int(player["team"]) == 0:
					ours_kills += int(player["kills"])
				else:
					theirs_kills += int(player["kills"])
			kill_diff += float(ours_kills-theirs_kills)
		var row := {"ovr":level,"matches":TEAM_GAMES,"win_pct":100.0*float(wins)/TEAM_GAMES,"kill_diff_per_map":kill_diff/TEAM_GAMES}
		team_rows.append(row)
		print("OVR_TEAM ",JSON.stringify(row))
	var individual_rows: Array = []
	for level in [34.0,60.0,80.0,99.0]:
		var values := [60.0,60.0,60.0,60.0,60.0]
		values[3] = level
		var ours := roster("individual_a_",values)
		var theirs := roster("individual_b_",[60.0,60.0,60.0,60.0,60.0])
		var jobs: Array = []
		for i in range(INDIVIDUAL_GAMES):
			jobs.append(Batch.job(ours,theirs,"MIRAGE",910000+i))
		var results := Batch.new().run(jobs,true)
		assert(results.size()==INDIVIDUAL_GAMES)
		var kills := 0.0
		var deaths := 0.0
		var rating := 0.0
		var rounds := 0.0
		var maps_below_11 := 0
		var wins := 0
		for result in results:
			wins += int(result["won"])
			rounds += float(result["round_count"])
			for player in result["scoreboard"]:
				if player["id"] == "individual_a_3":
					kills += float(player["kills"])
					deaths += float(player["deaths"])
					rating += float(player["rating"])
					maps_below_11 += int(int(player["kills"]) <= 10)
		var row := {"ovr":level,"matches":INDIVIDUAL_GAMES,"kills_per_map":kills/INDIVIDUAL_GAMES,"kills_per_round":kills/maxf(1.0,rounds),"deaths_per_map":deaths/INDIVIDUAL_GAMES,"kd":kills/maxf(1.0,deaths),"rating":rating/INDIVIDUAL_GAMES,"maps_10_kills_or_less":maps_below_11,"team_win_pct":100.0*float(wins)/INDIVIDUAL_GAMES}
		individual_rows.append(row)
		print("OVR_INDIVIDUAL ",JSON.stringify(row))
	var low_team := float(team_rows[0]["win_pct"])
	var high_team := float(team_rows[team_rows.size()-1]["win_pct"])
	var low_player: Dictionary = individual_rows[0]
	var high_player: Dictionary = individual_rows[individual_rows.size()-1]
	assert(low_team <= 25.0 and high_team >= 80.0 and high_team-low_team >= 55.0,"Full-team OVR gap must decide most maps.")
	assert(float(high_player["kills_per_map"]) >= float(low_player["kills_per_map"])*1.4,"A 99 OVR player must materially outperform a 34 OVR player.")
	assert(float(high_player["rating"])-float(low_player["rating"]) >= 0.30,"Individual rating must clearly reflect OVR.")
	print("PASS: OVR materially controls individual output and team win rate across 1,280 seeded match simulations")
	quit()
