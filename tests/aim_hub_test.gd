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
	var events := Aim.daily_events(c)
	assert(events.size()==2)
	var reg: Dictionary = events[0]
	var evening: Dictionary = events[1]
	var id := str(reg["id"])
	var evening_id := str(evening["id"])
	var capacity := int(reg["capacity"])
	assert(reg["status"]=="OPEN" and reg["roster"].size()<capacity)
	assert(evening["status"]=="PENDING" and int(evening["first_prize"])>int(reg["first_prize"]))
	assert(Aim.enter_cup(c,str(reg["mode"]),50,id))
	assert(reg["roster"].has("you") and not Aim.enter_cup(c,str(reg["mode"]),51,id))
	assert(Aim.leave_cup(c,id) and not reg["roster"].has("you"))
	assert(Aim.enter_cup(c,str(reg["mode"]),50,id))
	var projected := Aim.preview_bracket(reg)
	assert(projected["roster"].size()==capacity)
	var own_slot: int = projected["roster"].find("you")
	assert(own_slot>=0 and not projected["projected"].has("you"))
	var preview := AimSkin.cup_pairs(projected)
	assert(preview.size()==Aim.rounds_for(capacity) and preview[0].size()==(capacity>>1))
	var save := Save.new()
	save.save_path = "user://aim_test_%d.json" % Time.get_ticks_usec()
	assert(save.save_career(c))
	var restored := save.load_career()
	assert(Aim.sync_cups(restored,id)["roster"]==reg["roster"])
	c = restored
	Calendar.state(c)["minute"] = 720
	reg = Aim.sync_cups(c,id)
	assert(Aim.state(c)["cup"]["status"]=="ACTIVE")
	assert(Aim.state(c)["cup"]["roster"].size()==capacity)
	assert(Aim.state(c)["cup"]["roster"].find("you")==own_slot,"Confirmed draw position changed")
	assert(not Aim.next_opponent(Aim.state(c)["cup"]).is_empty())
	while Aim.state(c)["cup"]["status"]=="ACTIVE":
		assert(not Aim.cup_match(c).is_empty())
	var cup: Dictionary = Aim.state(c)["cup"]
	assert(cup["results"].size()==capacity-1 and cup.has("champion"))
	assert(reg["status"]=="FINISHED" and Aim.entry_reason(c,id)=="COMPLETED")
	var stages := AimSkin.cup_pairs(cup)
	assert(stages.size()==Aim.rounds_for(capacity))
	for stage in range(stages.size()):
		assert(stages[stage].size()==(capacity>>(stage+1)))
		for match_row in stages[stage]:
			assert(not str(match_row["winner"]).is_empty())
	var balance := int(Pro.state(c)["balance"])
	Calendar.state(c)["minute"] = 840
	evening = Aim.sync_cups(c,evening_id)
	assert(Aim.enter_cup(c,str(evening["mode"]),60,evening_id))
	Calendar.state(c)["minute"] = 1140
	Aim.sync_cups(c,evening_id)
	assert(Aim.state(c)["cup"]["status"]=="ACTIVE")
	Calendar.state(c)["minute"] = 1380
	Aim.expire(c)
	assert(Aim.state(c)["cup"]["status"]=="EXPIRED")
	assert(int(Pro.state(c)["balance"])==balance)
	c["day"] = 2
	Calendar.state(c)["minute"] = 719
	var third: Dictionary = Aim.daily_events(c)[0]
	assert(third["roster"].size()==int(third["capacity"]) and Aim.entry_reason(c,str(third["id"]))=="FULL")
	assert(not Aim.enter_cup(c,str(third["mode"]),70,str(third["id"])))
	Calendar.state(c)["minute"] = 720
	Aim.daily_events(c)
	assert(third["status"]=="FINISHED" and third["bracket"]["results"].size()==int(third["capacity"])-1)
	var npc_champion := str(third["bracket"]["champion"])
	var prize_before := int(Aim.state(c)["npc_stats"][npc_champion]["cup_prize"])
	assert(prize_before>=Aim.prize_for(third,true))
	Aim._award_npc_cup(c,third["bracket"])
	assert(int(Aim.state(c)["npc_stats"][npc_champion]["cup_prize"])==prize_before)
	assert(int(Pro.state(c)["balance"])==balance)
	# Full sixteen-player bracket, no duplicate entrants and all fifteen matches.
	var large: Dictionary = Aim.daily_events(c)[1]
	assert(int(large["capacity"])==16)
	Calendar.state(c)["minute"] = 1140
	Aim.daily_events(c)
	assert(large["status"]=="FINISHED" and large["bracket"]["results"].size()==15)
	assert(large["bracket"]["roster"].size()==16)
	var unique := {}
	for contestant in large["bracket"]["roster"]:
		assert(not unique.has(contestant))
		unique[contestant] = true
	for size in [4,8,16]:
		var bracket := AimSkin.cup_pairs({"capacity":size,"roster":[],"results":[]})
		assert(bracket.size()==Aim.rounds_for(size) and bracket[0].size()==(size>>1))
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
