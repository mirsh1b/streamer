extends SceneTree
const P = preload("res://scripts/match_performance.gd")
const A = preload("res://scripts/player_attributes.gd")
const S = preload("res://scripts/match_simulator.gd")
const D = preload("res://scripts/game_data.gd")

func _initialize() -> void:
	# V6 introduced low-variance map shock; V7 adds condition tuning on top.
	# The two version counters are related but intentionally not identical.
	assert(S.ROUND_BALANCE_VERSION>=P.LOW_VARIANCE_VERSION)
	for consistency in [0.0,50.0,100.0]:
		for style in P.STYLES:
			var legacy := RandomNumberGenerator.new()
			var frozen := RandomNumberGenerator.new()
			var current := RandomNumberGenerator.new()
			legacy.seed=451
			frozen.seed=451
			current.seed=451
			for i in range(64):
				var expected := clampf(P.match_variation(legacy,consistency)*P.style_variation(style),-42.0,42.0)
				assert(P.map_variation(frozen,consistency,style,5)==expected)
				var noise := P.map_variation(current,consistency,style,P.LOW_VARIANCE_VERSION)
				assert(absf(noise)<=P.LOW_VARIANCE_LIMIT)
				assert(absf(P.match_contact_multiplier(noise)-1.0)<=0.034)
				assert(legacy.state==frozen.state and frozen.state==current.state)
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
	# Pure weapon checks plus a real saved-rifle purchase regression.
	var elite := {"aim":100.0,"crosshair":100.0}
	assert(P.headshot_chance(elite,"AWP",35.0)<=0.08)
	assert(P.headshot_chance(a,"AWP",0.0)<P.headshot_chance(a,"RIFLE",0.0))
	assert(P.headshot_chance(a,"PISTOL",0.0)>P.headshot_chance(a,"RIFLE",0.0))
	assert(P.aggregate_headshot_chance({"skill":85.0,"role":"AWP"})<P.aggregate_headshot_chance({"skill":85.0,"role":"RIFLER"}))
	var c := D.fresh_career()
	var data := A.ensure(c)
	var sim := S.new()
	sim.start_match(c,"MIRAGE",123)
	var baseline := sim._power(0,0,false,"BALANCED")
	sim.players[0]["elo"] = 4500
	sim.players[0]["combat_elo"] = 4500
	assert(sim._power(0,0,false,"BALANCED")==baseline)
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
	var sniper := S.new()
	sniper.start_match(c,"MIRAGE",42)
	sniper.players[0].merge({"saved":true,"weapon":"RIFLE","money":6000,"armor":true},true)
	var upgrade := sniper._buy(0,"AUTO",false,true)
	assert(upgrade["weapon"]=="AWP" and int(upgrade["spent"])>=4750)
	assert(int(upgrade["cash_after_buy"])>=0)
	sniper.players[0].merge({"saved":true,"weapon":"RIFLE","money":900,"armor":true},true)
	assert(sniper._buy(0,"SAVE",false,true)["weapon"]=="RIFLE")
	var one := S.new().simulate_match(c,"MIRAGE",42)
	var two := S.new().simulate_match(c,"MIRAGE",42)
	assert(one["rounds"]==two["rounds"] and one["scoreboard"]==two["scoreboard"])
	print("PASS: weapon weights, role contacts, snapshot isolation, migration, deterministic matches")
	quit()
