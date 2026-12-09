extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Aim = preload("res://scripts/aim_hub.gd")
const AimSkin = preload("res://scripts/aim_hub_ui.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Save = preload("res://scripts/save_manager.gd")
const Pro = preload("res://scripts/career_contract_data.gd")

func _initialize() -> void:
	assert(AimSkin._localized({"ui_language":"ru"}, "Duels", "Дуэли") == "Дуэли")
	assert(AimSkin._localized({"ui_language":"en"}, "Duels", "Дуэли") == "Duels")
	var c := Data.fresh_career()
	World.ensure_world(c)
	# Actual club affiliation changes activity immediately; high Elo alone
	# never turns a free agent into a professional.
	var grinder := {"id":"activity_probe","elo":2500,"matches":900,"career_life":{"club":""},"condition":{"fatigue":0.0}}
	var probe := {"day":1,"club_market":{"clubs":{"TEST":{"tier":2,"roster":[{"id":"activity_probe","daily":300}]}}},"living_world":{}}
	var free_ranked := Aim.activity_weight(probe,grinder)
	var free_cup := Aim.activity_weight(probe,grinder,true)
	assert(Aim.activity_group(probe,grinder)=="GRINDER")
	grinder["career_life"]["club"] = "TEST"
	assert(Aim.activity_group(probe,grinder)=="T1")
	assert(Aim.activity_weight(probe,grinder)<free_ranked*0.03)
	assert(Aim.activity_weight(probe,grinder,true)<free_cup*0.01)
	probe["club_market"]["clubs"]["TEST"]["tier"] = 0
	assert(Aim.activity_group(probe,grinder)=="T3")
	assert(Aim.activity_weight(probe,grinder)>free_ranked*0.05)
	grinder["career_life"]["club"] = ""
	assert(is_equal_approx(Aim.activity_weight(probe,grinder,true),free_cup))
	# Compare repeated weighted cup draws with equal-sized pro and grinder groups.
	var population := []
	for i in range(40):
		population.append({"id":"g%d"%i,"elo":2500,"matches":900,"career_life":{"club":""}})
		population.append({"id":"p%d"%i,"elo":2500,"matches":900,"career_life":{"club":"TEST"}})
	probe["club_market"]["clubs"]["TEST"]["tier"] = 2
	probe["faceit_players"] = population
	var rng := RandomNumberGenerator.new()
	rng.seed = 19231
	var pro_entries := 0
	for week in range(50):
		var picked := Aim._cup_candidates(probe,rng,8)
		assert(picked.size()==8)
		for id in picked:
			pro_entries += int(str(id).begins_with("p"))
	assert(pro_entries<20,"Tier 1 entered too many small cups")
	var ids := Aim.opponents(c,7,42)
	assert(ids.size()==7)
	var p := World.profile(c,str(ids[0]))
	var strong := c.duplicate(true)
	var weak := c.duplicate(true)
	for key in Attr.MECHANICS:
		Attr.ensure(strong)["attributes"][key] = 90.0
		Attr.ensure(weak)["attributes"][key] = 10.0
	for mode in Aim.MODES:
		assert(Aim.power(strong,mode)>Aim.power(weak,mode))
		var wins := 0
		for i in range(100):
			var result := Aim.simulate(strong,weak,mode,i)
			assert(maxi(result["our_score"],result["enemy_score"])==13)
			assert(result["rounds"].size()==int(result["our_score"])+int(result["enemy_score"]))
			wins += int(result["won"])
		assert(wins>90)
	var elo := int(c["elo"])
	for i in range(5):
		assert(not Aim.ranked(c,str(p["id"]),"RIFLE",i).is_empty())
	assert(int(c["elo"])==elo and int(c["matches"])==0)
	var reg := Aim.sync_cups(c)
	assert(reg["status"]=="OPEN" and reg["roster"].size()<8)
	assert(Aim.enter_cup(c,str(reg["mode"]),50))
	assert(reg["roster"].has("you") and not Aim.enter_cup(c,str(reg["mode"]),51))
	assert(Aim.leave_cup(c) and not reg["roster"].has("you"))
	assert(Aim.enter_cup(c,str(reg["mode"]),50))
	var save := Save.new()
	save.save_path = "user://aim_test_%d.json" % Time.get_ticks_usec()
	assert(save.save_career(c))
	var restored := save.load_career()
	assert(restored["aim_hub"]["registration"]["roster"] == reg["roster"])
	c = restored
	c["day"] = 3
	Calendar.state(c)["minute"] = 1080
	Aim.sync_cups(c)
	assert(Aim.state(c)["cup"]["status"]=="ACTIVE")
	assert(Aim.state(c)["cup"]["roster"].size()==8)
	assert(Aim.state(c)["cup"]["roster"][0]=="you")
	while Aim.state(c)["cup"]["status"]=="ACTIVE":
		assert(not Aim.cup_match(c).is_empty())
	var cup: Dictionary = Aim.state(c)["cup"]
	assert(cup["results"].size()==7 and cup.has("champion"))
	assert(Aim.state(c)["registration"]["status"]=="FINISHED")
	assert(Aim.entry_reason(c)=="COMPLETED")
	var stages := AimSkin.cup_pairs(cup)
	assert(stages[0].size()==4 and stages[1].size()==2 and stages[2].size()==1)
	assert(stages[2][0]["winner"] == cup["champion"])
	for stage in stages:
		for match_row in stage:
			assert(not str(match_row["winner"]).is_empty())
	assert(not Aim.enter_cup(c,str(reg["mode"]),51))
	var balance := int(Pro.state(c)["balance"])
	assert(Aim.cup_match(c).is_empty() and int(Pro.state(c)["balance"]) == balance)
	c["day"] = 8
	Calendar.state(c)["minute"] = 480
	var second := Aim.sync_cups(c)
	assert(Aim.enter_cup(c,str(second["mode"]),60))
	c["day"] = 10
	Calendar.state(c)["minute"] = 1080
	Aim.sync_cups(c)
	c["day"] = int(Aim.state(c)["cup"]["deadline"])+1
	Aim.expire(c)
	assert(Aim.state(c)["cup"]["status"] == "EXPIRED")
	assert(Aim.state(c)["cup"]["results"].size() == 7 and Aim.state(c)["cup"]["champion"] != "you")
	assert(int(Pro.state(c)["balance"]) == balance)
	# NPC-only cup fills before closing and completes without player rewards.
	c["day"] = 15
	Calendar.state(c)["minute"] = 480
	var third := Aim.sync_cups(c)
	assert(third["roster"].size()<8)
	c["day"] = 17
	Calendar.state(c)["minute"] = 1079
	Aim.sync_cups(c)
	assert(third["roster"].size()==8 and Aim.entry_reason(c)=="FULL")
	assert(not Aim.enter_cup(c,str(third["mode"]),70))
	Calendar.state(c)["minute"] = 1080
	Aim.sync_cups(c)
	assert(third["status"]=="FINISHED" and third["bracket"]["results"].size()==7)
	var npc_champion := str(third["bracket"]["champion"])
	var prize_before := int(Aim.state(c)["npc_stats"][npc_champion]["cup_prize"])
	assert(prize_before>=Aim.PRIZES[3])
	Aim._award_npc_cup(c,third["bracket"])
	assert(int(Aim.state(c)["npc_stats"][npc_champion]["cup_prize"])==prize_before,"Duplicate prize payout")
	assert(Aim.state(c)["npc_cups"].size()>=1)
	assert(Aim.entry_reason(c)=="CLOSED" and int(Pro.state(c)["balance"])==balance)
	var own_matches := int(Aim.state(c)["played"])
	var own_elo := int(Aim.state(c)["elo"])
	var before_energy := int(Calendar.state(c)["energy"])
	var completed := Aim.advance_npc_duels(c,17)
	assert(completed>0 and completed<=20)
	assert(Aim.advance_npc_duels(c,17)==0)
	assert(int(Aim.state(c)["played"])==own_matches and int(Aim.state(c)["elo"])==own_elo)
	assert(int(c["elo"])==elo and int(Calendar.state(c)["energy"])==before_energy)
	var latest: Dictionary = Aim.state(c)["npc_history"][0]
	assert(latest["a"]!=latest["b"] and latest["a"]!="you" and latest["b"]!="you")
	assert(Aim.state(c)["npc_stats"][latest["a"]]["played"]>=1)
	assert(Aim.state(c)["npc_stats"][latest["b"]]["played"]>=1)
	# Integration: the calendar triggers daily community activity exactly once.
	c["day"] = 18
	Calendar.state(c)["minute"] = Aim.NPC_DUEL_HOUR*60-1
	Calendar.advance(c,1,true)
	assert(int(Aim.state(c)["npc_last_day"])==18)
	var history_count: int = Aim.state(c)["npc_history"].size()
	Calendar.advance(c,1,true)
	assert(Aim.state(c)["npc_history"].size()==history_count)
	Calendar.state(c)["minute"] = 480
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
	save.free()
	for i in range(6):
		assert(Calendar.begin(c,"AIM_DUEL"))
	assert(not Calendar.begin(c,"AIM_DUEL"))
	assert(int(Calendar.state(c)["energy"])==52)
	print("PASS: stat weighting, 300 duels, independent Elo, eight-player bracket and calendar limits.")
	quit()
