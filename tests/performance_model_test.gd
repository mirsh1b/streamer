extends SceneTree
const P = preload("res://scripts/match_performance.gd")
const A = preload("res://scripts/player_attributes.gd")
const S = preload("res://scripts/match_simulator.gd")
const D = preload("res://scripts/game_data.gd")

func _initialize() -> void:
	var a := {"aim":50.0,"reaction":50.0,"crosshair":50.0,"movement":50.0,"spray":50.0}
	var b := a.duplicate()
	b["reaction"] = 90.0
	assert(P.mechanical(b,"AWP")-P.mechanical(a,"AWP")>P.mechanical(b,"RIFLE")-P.mechanical(a,"RIFLE"))
	b = a.duplicate()
	b["spray"] = 90.0
	assert(P.mechanical(b,"RIFLE")-P.mechanical(a,"RIFLE")>P.mechanical(b,"AWP")-P.mechanical(a,"AWP"))
	assert(P.contact_weight("ENTRY",0,false,"FAST")>P.contact_weight("SUPPORT",0,false,"FAST"))
	assert(P.trade_chance(0.8,90.0,4)>P.trade_chance(0.8,20.0,4))
	assert(P.duel_chance(1000.0,0.0,0.0)<1.0)
	var c := D.fresh_career()
	var data := A.ensure(c)
	var sim := S.new()
	sim.start_match(c,"MIRAGE",123)
	var baseline := sim._power(0,0,false,"BALANCED")
	data["attributes"]["aim"] = 99.0
	assert(sim._power(0,0,false,"BALANCED")==baseline)
	var repaired := A.ensure({"skill":42.0,"development":{"attributes":{"aim":80.0},"maps":{}}})
	assert(repaired["attributes"]["aim"]==80.0 and repaired["attributes"].size()==10)
	assert(repaired["maps"].size()==5)
	c["preferred_role"] = "AWP"
	c["role_skills"] = {"ENTRY":20.0,"AWP":91.0,"RIFLER":40.0,"SUPPORT":35.0,"IGL":30.0}
	var probe := S.new().start_match(c,"MIRAGE",42)
	assert(probe["scoreboard"][0]["role"] == "AWP")
	assert(float(probe["scoreboard"][0]["role_skill"]) == 91.0)
	var unique := {}
	for i in range(5):
		unique[probe["scoreboard"][i]["role"]] = true
	assert(unique.size() == 5)
	var one := S.new().simulate_match(c,"MIRAGE",42)
	var two := S.new().simulate_match(c,"MIRAGE",42)
	assert(one["rounds"]==two["rounds"] and one["scoreboard"]==two["scoreboard"])
	print("PASS: weapon weights, role contacts, snapshot isolation, migration, deterministic matches")
	quit()
