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
	assert(g["metrics"]["opening_win"]==13 and g["metrics"]["trade_kills"]==13 and g["recommendations"].is_empty())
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
	assert(clutch["clutch_size"]==5 and clutch["clutch_win"]==1)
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
		assert(m["utility_assists"]<=p["assists"])
		for rec in report["recommendations"]:
			assert(Attributes.FOCUS.has(rec["focus"]))
			assert(rec["count"]==report["evidence"][rec["reason"]].size())
		rounds+=int(report["valid"])
		recs+=report["recommendations"].size()
	print("PASS: opposite fixtures, trade validation, clutch/save distinction, missing data, 100 simulated matches, ",rounds," audited rounds, ",recs," grounded recommendations")
	quit()
