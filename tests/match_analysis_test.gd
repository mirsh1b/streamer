extends SceneTree
const Analysis = preload("res://scripts/match_analysis.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Data = preload("res://scripts/game_data.gd")
const Attributes = preload("res://scripts/player_attributes.gd")

func kill(a: int,v: int,trade: bool=false) -> Dictionary:
	return {"type":"kill","actor":a,"target":v,"trade":trade}

func fixture(events: Array,won: bool=false) -> Dictionary:
	var e := events.duplicate(true)
	e.append({"type":"round_end","actor":-1,"target":-1})
	return {"events":e,"winner":"YOU" if won else "OPPONENT"}

func sample(r: Dictionary,n: int=13) -> Dictionary:
	var board: Array=[]
	for i in range(10):
		board.append({"id":"you" if i==0 else "npc_%d"%i})
	var rounds: Array=[]
	for i in range(n): rounds.append(r.duplicate(true))
	return {"scoreboard":board,"rounds":rounds}

func _initialize() -> void:
	var bad := fixture([kill(5,0),kill(5,1)])
	var good := fixture([kill(0,5),kill(6,1),kill(0,6,true)],true)
	var b := Analysis.analyze(sample(bad))
	var g := Analysis.analyze(sample(good))
	assert(b["metrics"]["opening_loss"]==13 and b["metrics"]["tradeable_deaths"]==13 and b["metrics"]["traded_deaths"]==0)
	assert(b["recommendations"].size()==2 and b["recommendations"][0]["focus"]=="AIM" and b["recommendations"][1]["focus"]=="TEAM PLAY")
	assert(g["metrics"]["opening_win"]==13 and g["metrics"]["opening_converted"]==13 and g["metrics"]["trade_kills"]==13 and g["recommendations"].is_empty())
	var revenge := Analysis.round_metrics(fixture([kill(5,0),kill(1,5,true)]),0)
	assert(revenge["traded_deaths"]==1)
	assert(Analysis.round_metrics(fixture([kill(5,0),kill(1,6,true)]),0).is_empty())
	assert(Analysis.round_metrics(fixture([kill(0,5),kill(5,1)]),0).is_empty())
	assert(Analysis.round_metrics(fixture([{"type":"kill","actor":{},"target":0}]),0).is_empty())
	assert(Analysis.round_metrics(fixture([{"type":"kill","actor":5.5,"target":0}]),0).is_empty())
	assert(Analysis.round_metrics(fixture([{"type":"flash","actor":0,"target":5},kill(1,6)]),0).is_empty())
	assert(Analysis.round_metrics(fixture([{"type":"flash","actor":0,"target":5},kill(1,5)]),0)["flash_assists"]==1)
	assert(Analysis.round_metrics(fixture([kill(5,0)]),10).is_empty())
	var alone := [kill(5,1),kill(5,2),kill(5,3),kill(5,4)]
	var saved := Analysis.round_metrics(fixture(alone+[{"type":"save","actor":0}]),0)
	assert(saved["clutch_size"]==5 and saved["clutch_save"]==1 and saved["clutch_win"]==0)
	var clutch := Analysis.round_metrics(fixture(alone+[kill(0,5),kill(0,6),kill(0,7),kill(0,8),kill(0,9)],true),0)
	assert(clutch["clutch_size"]==5 and clutch["clutch_win"]==1 and clutch["close_clutch"]==0)
	var hard_loss := Analysis.analyze(sample(fixture(alone+[kill(5,0)])))
	for rec in hard_loss["recommendations"]:
		assert(rec["focus"]!="CLUTCH", "Repeated 1v5 losses must not diagnose weak clutch skill")
	var close_setup := [kill(1,5),kill(2,6),kill(3,7),kill(4,8),kill(9,1),kill(9,2),kill(9,3),kill(9,4)]
	var close_win := Analysis.round_metrics(fixture(close_setup+[kill(0,9)],true),0)
	assert(close_win["clutch_size"]==1 and close_win["one_on_one_win"]==1 and close_win["close_win"]==1)
	var close_loss := Analysis.analyze(sample(fixture(close_setup+[kill(9,0)])))
	assert(close_loss["metrics"]["close_clutch"]==13 and close_loss["metrics"]["close_win"]==0)
	assert(close_loss["recommendations"].size()==1 and close_loss["recommendations"][0]["focus"]=="CLUTCH")
	var equalized := Analysis.round_metrics(fixture([kill(1,5),kill(6,0)]),0)
	assert(equalized["advantage_deaths"]==1 and equalized["advantage_equalized"]==1)
	var still_ahead := Analysis.round_metrics(fixture([kill(1,5),kill(1,6),kill(7,0)]),0)
	assert(still_ahead["advantage_deaths"]==1 and still_ahead["advantage_equalized"]==0)
	assert(Analysis.analyze(sample(bad,3))["recommendations"].is_empty())
	assert(Analysis.analyze(sample({"winner":"YOU"}))["valid"]==0)
	assert(Analysis.analyze(sample(fixture(alone+[{"type":"save","actor":0}])))["recommendations"].is_empty())
	var c := Data.fresh_career()
	var rounds := 0
	var recs := 0
	for seed in range(100):
		var result := Sim.new().simulate_match(c,"MIRAGE",seed)
		var original := JSON.stringify(result)
		var report := Analysis.analyze(result)
		assert(JSON.stringify(result)==original)
		assert(report["valid"]==result["rounds"].size(),"Invalid genuine ledger: seed %d"%seed)
		var m: Dictionary=report["metrics"]
		var p: Dictionary=result["scoreboard"][0]
		assert(m["kills"]==p["kills"] and m["deaths"]==p["deaths"])
		assert(m["traded_deaths"]<=m["tradeable_deaths"] and m["trade_kills"]<=m["kills"])
		assert(m["clutch_win"]+m["clutch_save"]<=m["clutch_size"])
		assert(m["close_win"]+m["close_save"]<=m["close_clutch"] and m["close_clutch"]<=m["clutch_size"])
		assert(m["opening_converted"]<=m["opening_win"] and m["opening_recovered"]<=m["opening_loss"])
		assert(m["advantage_equalized"]<=m["advantage_deaths"])
		assert(m["utility_assists"]<=p["assists"])
		for rec in report["recommendations"]:
			assert(Attributes.FOCUS.has(rec["focus"]))
			assert(rec["count"]==report["evidence"][rec["reason"]].size())
		rounds+=int(report["valid"])
		recs+=report["recommendations"].size()
	print("PASS: opposite fixtures, trade validation, clutch/save distinction, missing data, 100 simulated matches, ",rounds," audited rounds, ",recs," grounded recommendations")
	quit()
