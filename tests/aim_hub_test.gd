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
	assert(Aim.enter_cup(c,"AWP",50))
	var save := Save.new()
	save.save_path = "user://aim_test_%d.json" % Time.get_ticks_usec()
	assert(save.save_career(c))
	var restored := save.load_career()
	assert(restored["aim_hub"]["cup"]["roster"] == c["aim_hub"]["cup"]["roster"])
	c = restored
	while Aim.state(c)["cup"]["status"]=="ACTIVE":
		assert(not Aim.cup_match(c).is_empty())
	var cup: Dictionary = Aim.state(c)["cup"]
	assert(cup["results"].size()==7 and cup.has("champion"))
	var stages := AimSkin.cup_pairs(cup)
	assert(stages[0].size()==4 and stages[1].size()==2 and stages[2].size()==1)
	assert(stages[2][0]["winner"] == cup["champion"])
	for stage in stages:
		for match_row in stage:
			assert(not str(match_row["winner"]).is_empty())
	assert(not Aim.enter_cup(c,"AWP",51))
	var balance := int(Pro.state(c)["balance"])
	assert(Aim.cup_match(c).is_empty() and int(Pro.state(c)["balance"]) == balance)
	c["day"] = int(Aim.state(c)["next_cup_day"])
	assert(Aim.enter_cup(c,"PISTOL",60))
	c["day"] = int(Aim.state(c)["cup"]["deadline"]) + 1
	Aim.expire(c)
	assert(Aim.state(c)["cup"]["status"] == "EXPIRED")
	assert(Aim.state(c)["cup"]["results"].size() == 7 and Aim.state(c)["cup"]["champion"] != "you")
	assert(int(Pro.state(c)["balance"]) == balance)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
	save.free()
	for i in range(6):
		assert(Calendar.begin(c,"AIM_DUEL"))
	assert(not Calendar.begin(c,"AIM_DUEL"))
	assert(int(Calendar.state(c)["energy"])==52)
	print("PASS: stat weighting, 300 duels, independent Elo, eight-player bracket and calendar limits.")
	quit()
