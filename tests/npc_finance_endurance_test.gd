extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
const Market = preload("res://scripts/skin_market.gd")
const Peer = preload("res://scripts/skin_peer_market.gd")
const Catalog = preload("res://scripts/skin_catalog.gd")

func _player(i: int,day: int) -> Dictionary:
	return {"id":"npc_endurance_%d"%i,"name":"NPC %d"%i,"elo":650+i%2500,"development":{"age":18+i%15},"preferred_role":"AWP" if i%4==0 else "ENTRY","career_life":{"club":"T1" if i%1030<150 else ("T2" if i%1030<350 else ("T3" if i%1030<550 else ""))},"career_chronicle":{"wages":0,"prizes":0},"joined":day}

func _audit(c: Dictionary,initial: Dictionary,day: int) -> void:
	var s := Market.state(c)
	var count := {}
	var cash := 0
	var assets := 0
	var changes := 0
	var styles := {}
	for owner in s["npc"]:
		var f: Dictionary = s["npc"][owner]
		var expected := int(f["opening"])+int(f["salary"])+int(f["prizes"])+int(f["other_income"])+int(f["sold_skin"])-int(f["living"])-int(f["goals_spent"])-int(f["spent_skin"])-int(f.get("faceit_registration_spent",0))+int(f.get("faceit_accounts_sold",0))-int(f.get("faceit_accounts_bought",0))-int(f.get("darknet_service_spent",0))+int(f.get("darknet_service_earned",0))-int(f.get("dm_spent_whole",0))-int(f.get("dm_coach_spent",0))
		assert(int(f["balance"])==expected and expected>=0)
		assert(f["ids"].size()<=100)
		assert(f["ids"].size()==Market.clean(f["ids"]).size())
		for key in f["ids"]: count[key]=int(count.get(key,0))+1
		cash+=expected
		assets+=Market.value(f["ids"],c)
		changes+=int(f.get("style_changes",0))
		styles[str(f["style"])]=true
	for key in s["own"]: count[key]=int(count.get(key,0))+1
	var sold_out := 0
	for key in initial:
		assert(int(s["stock"][key])>=0)
		assert(int(s["stock"][key])+int(count.get(key,0))==int(initial[key])+int(s["case_minted"].get(key,0)))
		if int(s["stock"][key])==0: sold_out+=1
	for row in Catalog.ITEMS:
		var price := Market.price(c,str(row["id"]))
		assert(price>=maxi(1,roundi(float(row["price"])*0.5)) and price<=int(row["price"])*3)
	assert(int(s["treasury"])>=0 and s["recent"].size()<=40 and s["listings"].size()<=1030)
	assert(styles.size()==6)
	print("ECONOMY DAY %d cash=%d assets=%d trades=%d peer=%d sold_out=%d listings=%d style_changes=%d records=%d bytes=%d liquidity_sales=%d" % [day,cash,assets,s["transactions"],s["direct_count"],sold_out,s["listings"].size(),changes,s["npc"].size(),JSON.stringify(s).length(),s["liquidity_sales"]])
	if day>=3650:
		assert(int(s["case_npc"])>0)
		assert(changes>100 and int(s["direct_count"])>100)
		assert(int(s["liquidity_sales"])>100)
		assert(sold_out<Catalog.ITEMS.size()*0.40)

func _initialize() -> void:
	var c := {"day":1,"pro_career":{"balance":0},"faceit_players":[],"npc_generations":{"retired":{}}}
	var players: Array = c["faceit_players"]
	for i in range(1030): players.append(_player(i,1))
	Market.bootstrap(c,1)
	var s := Market.state(c)
	var initial: Dictionary = s["stock"].duplicate()
	for f in s["npc"].values():
		for key in f["ids"]: initial[key]=int(initial.get(key,0))+1
	var next_id := 1030
	var start := Time.get_ticks_usec()
	var samples: Array = []
	for day in range(2,3651):
		c["day"]=day
		# Synthetic career income and periodic roster churn. No match engine.
		for i in range(players.size()):
			var p: Dictionary = players[i]
			var tag := str(p["career_life"]["club"])
			var wage := 300 if tag=="T1" else (100 if tag=="T2" else (20 if tag=="T3" else 0))
			p["career_chronicle"]["wages"]=int(p["career_chronicle"]["wages"])+wage
			if day%90==0 and wage>0: p["career_chronicle"]["prizes"]=int(p["career_chronicle"]["prizes"])+wage*10
			if day%365==0: p["development"]["age"]=int(p["development"]["age"])+1
		var tick := Time.get_ticks_usec()
		Market.advance(c,day)
		samples.append(float(Time.get_ticks_usec()-tick)/1000.0)
		if day%365==0:
			for i in range(5):
				var slot := (day+i*173)%players.size()
				var old: Dictionary = players[slot]
				c["npc_generations"]["retired"][old["id"]]={"retired_day":day}
				players[slot]=_player(next_id,day)
				next_id+=1
			Market.bootstrap(c,day)
		if day in [180,360,500,730,1825,3650]: _audit(c,initial,day)
		if day%730==0:
			var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
			var snapshot := JSON.stringify(restored)
			Market.advance(restored,day)
			assert(JSON.stringify(restored)==snapshot)
			c=restored
			players=c["faceit_players"]
			s=Market.state(c)
		Report.day(day-1,3649,{"calendar_day":day,"population":players.size(),"transactions":s["transactions"],"peer_trades":s["direct_count"],"market_day_ms":samples[-1]})
	samples.sort()
	var elapsed := float(Time.get_ticks_usec()-start)/1000.0
	var sum := 0.0
	for sample in samples: sum+=float(sample)
	print("ENDURANCE BENCH population=1030 days=3649 average_ms=%.3f p95_ms=%.3f max_ms=%.3f full_ms=%.2f" % [sum/samples.size(),samples[floori(float(samples.size()-1)*0.95)],samples[-1],elapsed])
	print("PASS: ten-year economy conservation, retirement, dynamic prices, personality evolution, reload and liquidity")
	quit()
