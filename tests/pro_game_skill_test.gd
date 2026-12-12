extends SceneTree
const Skill = preload("res://scripts/pro_game_skill.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Sim = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	call_deferred("_run")

func player(id: String, ovr: float, xp: float) -> Dictionary:
	var p := {"id":id,"name":id,"elo":2500,"skill":ovr,"matches":0}
	var d := Attr.ensure(p)
	d[Skill.KEY]=xp
	return p

func _run() -> void:
	var rookie := {"id":"npc_900123","skill":90.0,"elo":4500,"matches":5000,"career_life":{"club":"TOP","pro_maps":0}}
	var d := Attr.ensure(rookie)
	assert(Skill.level(d)==0.0,"High FACEIT rating or a contract must not grant scene skill before the first official pro map")
	var ovr := Attr.overall(d)
	var before := Skill.level(d)
	for i in range(50): Skill.record(d,"T2",24)
	assert(Skill.level(d)>40.0 and Skill.level(d)<55.0)
	assert(Attr.overall(d)==ovr)
	var saved := JSON.parse_string(JSON.stringify(rookie)) as Dictionary
	assert(Skill.level(Attr.ensure(saved))==Skill.level(d))
	var veteran := {"id":"npc_900124","skill":70.0,"career_life":{"pro_maps":200}}
	assert(Skill.level(Attr.ensure(veteran))>80.0)
	var human := {"skill":80.0,"pro_career":{"matches":100,"appearances":{"T3":50,"T2":50}}}
	assert(Skill.level(Attr.ensure(human,"you"))>60.0)
	var baseline := Skill.level(Attr.ensure({"id":"npc_0030","skill":90.0}))
	assert(baseline==89.0)
	_verify_distribution()
	assert(Skill.multiplier(before,"T1")<Skill.multiplier(before,"T3"))
	assert(Skill.multiplier(99.0,"T1")==1.0)
	assert(Skill.multiplier(before,"FACEIT")==1.0)
	assert(Skill.multiplier(before,"T3",true)>Skill.multiplier(before,"T3"))
	var unchanged := Skill.level(d)
	Attr.practice(rookie,"MIRAGE","RIFLER",1.3,true,"FACEIT",24)
	assert(Skill.level(d)==unchanged)
	Skill.record(d,"FACEIT",24)
	Skill.record(d,"T1",0)
	assert(Skill.level(d)==unchanged)
	var ours := []
	var theirs := []
	for i in range(5):
		ours.append(player("npc_900%d"%(200+i),75.0,0.0 if i==0 else 250.0))
		theirs.append(player("npc_901%d"%i,75.0,250.0))
	var lobby := {"ours":ours,"theirs":theirs,"our_avg":2500.0,"enemy_avg":2500.0}
	var experienced := lobby.duplicate(true)
	experienced["ours"][0]["development"][Skill.KEY]=250.0
	var faceit_a := Sim.new().simulate_match({},"MIRAGE",152,lobby)
	var faceit_b := Sim.new().simulate_match({},"MIRAGE",152,experienced)
	assert(faceit_a["scoreboard"]==faceit_b["scoreboard"] and faceit_a["rounds"]==faceit_b["rounds"],"Scene skill leaked into FACEIT")
	lobby["pro_tier"]="T1"
	experienced["pro_tier"]="T1"
	var rookie_rating := 0.0
	var pro_rating := 0.0
	var rookie_kills := 0
	var pro_kills := 0
	for seed in range(60):
		var a := Sim.new().simulate_match({},"MIRAGE",seed,lobby)
		var b := Sim.new().simulate_match({},"MIRAGE",seed,experienced)
		rookie_rating+=float(a["scoreboard"][0]["rating"])
		pro_rating+=float(b["scoreboard"][0]["rating"])
		rookie_kills+=int(a["scoreboard"][0]["kills"])
		pro_kills+=int(b["scoreboard"][0]["kills"])
		assert(float(a["scoreboard"][0]["pro_game_factor"])<float(b["scoreboard"][0]["pro_game_factor"]))
	assert(pro_rating>rookie_rating and pro_kills>rookie_kills,"Experience must improve actual professional results")
	print("PRO_GAME_SIM rookie rating=",rookie_rating/60.0," experienced=",pro_rating/60.0," kills=",rookie_kills,"/",pro_kills)
	print("PASS: professional adaptation, legacy migration, FACEIT invariance and seeded official performance")
	quit()

func _verify_distribution() -> void:
	var seen := {}
	for id in Skill.Background.LEVELS:
		var p := {"id":id}
		var d := {}
		Skill.ensure(p,d)
		var value := Skill.level(d)
		assert(value==float(Skill.Background.LEVELS[id]),"Incorrect seed: "+id)
		seen[value]=true
		var old := {"pro_game_xp":Skill._old_reference_xp(id)+17.5}
		Skill.ensure(p,old)
		assert(absf(float(old[Skill.KEY])-float(d[Skill.KEY])-17.5)<0.001,"Earned XP lost: "+id)
		var migrated := old.duplicate()
		Skill.ensure(p,old)
		assert(old==migrated,"Migration rerolled: "+id)
	assert(seen.size()>=30)
	for id in ["npc_0000","npc_0995","npc_1001","npc_900999"]:
		var d := {}
		Skill.ensure({"id":id,"elo":5000,"skill":98.0,"career_life":{"club":"T1"}},d)
		assert(Skill.level(d)==Skill.BASE)
	var rookie := {}
	Skill.ensure({"id":"npc_0030","debut_day":30},rookie)
	assert(Skill.level(rookie)==Skill.BASE)
	var player := {"pro_game_xp":45.5}
	Skill.ensure({"id":"you"},player)
	assert(player[Skill.KEY]==45.5)
	print("PASS: ",Skill.Background.LEVELS.size()," individual reference seeds, ",seen.size()," distinct levels, exact legacy earned XP preservation")
