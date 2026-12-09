extends SceneTree
const H = preload("res://scripts/npc_career_history.gd")
const Market = preload("res://scripts/club_market.gd")
const W = preload("res://scripts/faceit_world.gd")
const Data = preload("res://scripts/game_data.gd")
const Tours = preload("res://scripts/tournaments.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var p := {"id":"npc_test","elo":1000,"skill":35.0,"career_life":{"club":"A","mix":""},"history":[]}
	H.observe(p,1,true)
	for day in range(2,731):
		p["elo"]=1000+day
		p["skill"]=35.0+day/100.0
		H.observe(p,day)
		H.salary(p,day,10)
		H.salary(p,day,10)
		H.match_result(p,{"rating":day/500.0,"kills":20,"deaths":10,"assists":5,"map":"MIRAGE"},day,"FACEIT")
		if day==100: H.team(p,day,"B"); p["career_life"]["club"]="B"
		if day==200: H.phase(p,day,"SETBACK")
		if day==300: H.phase(p,day,"FOCUSED")
	assert(H.prize(p,730,"cup",400))
	assert(not H.prize(p,730,"cup",400))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(p))
	var report := H.report({"day":730},saved)
	assert(report["samples"].size()>=104 and int(report["samples"][0][0])==1)
	assert(report["best"].size()==10 and is_equal_approx(float(report["best"][0]["rating"]),1.46))
	assert(report["wages"]==7290 and report["prizes"]==400)
	assert(report["teams"].size()==2 and report["phases"].size()==2)
	var legacy := {"id":"old","elo":900,"skill":50.0,"history":[{"rating":1.8,"kills":29,"deaths":10}]}
	var old := H.report({"day":50,"world_prehistory":{"maps":[{"day":-2,"rows":[{"id":"old","day":-2,"elo_before":800,"elo_after":850,"rating":1.4,"kills":20}]}]}},legacy)
	assert(old["samples"].size()==3 and old["samples"][0][2]==-1 and old["wages"]==0)
	assert(old["best"].size()==2 and not legacy.has("career_chronicle"))
	var old_teams := H.report({"day":50,"club_market":{"news":[{"day":20,"kind":"RELEASE","id":"old","to":"FREE"},{"day":10,"kind":"SIGN","id":"old","to":"ABC"}]}},legacy)
	assert(old_teams["teams"].size()==2 and old_teams["teams"][0][1]=="ABC")
	var c := Data.fresh_career()
	c["day"]=12
	W.ensure_world(c)
	var market := Market.state(c)
	var tag := str(market["clubs"].keys()[0])
	var deal: Dictionary = market["clubs"][tag]["roster"][0]
	var npc := W.profile(c,str(deal["id"]))
	var prior := int(H.state(npc,12)["wages"])
	Market.advance(c,13)
	assert(int(H.state(npc,13)["wages"])==prior+int(deal["daily"]))
	Market.advance(c,13)
	assert(int(H.state(npc,13)["wages"])==prior+int(deal["daily"]))
	var before := int(H.state(npc,13)["prizes"])
	var event := {"tier":"T3","edition":99,"start":13,"award_players":{npc["id"]:{"clubs":{tag:2}}}}
	Tours._pay_npc_prizes(c,event,tag,1000)
	Tours._pay_npc_prizes(c,event,tag,1000)
	assert(int(H.state(npc,13)["prizes"])==before+150)
	print("PASS: 730 days, weekly samples, top 10, teams, phase history, JSON, legacy prehistory, wage and prize idempotence")
	quit()
