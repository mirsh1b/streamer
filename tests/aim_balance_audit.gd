extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
# Isolated year of actual AIM competition: fixed population, daily rest, no
# unrelated FACEIT ladder simulation or transfers. Run with --headless --script.
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Aim = preload("res://scripts/aim_hub.gd")
const Form = preload("res://scripts/player_form.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Attr = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var population := {}
	for p in c["faceit_players"]:
		var group := Aim.activity_group(c,p)
		population[group] = int(population.get(group,0))+1
	print("POPULATION ",JSON.stringify(population))
	var totals := {"events":0,"slots":0,"series_3":0,"maps":0,"rounds_final":0,"rounds_bo1":0,"prize":0,"entries":{},"titles":{},"payouts":{},"day_entries":{},"evening_entries":{},"day_titles":{},"evening_titles":{},"field":{},"signup_total":0,"signup_early":0,"duplicates":0,"invalid":0,"day_avg_power":0.0,"evening_avg_power":0.0,"day_fav_wins":0,"evening_fav_wins":0}
	var start := Time.get_ticks_msec()
	for day in range(1,366):
		c["day"] = day
		for p in c["faceit_players"]:
			Form.npc_sleep(p,day)
		Calendar.state(c)["minute"] = 480
		var events := Aim.daily_events(c)
		assert(events.size()==2)
		for index in range(events.size()):
			var event: Dictionary = events[index]
			var prefix := "day" if index==0 else "evening"
			var capacity := int(event["capacity"])
			Calendar.state(c)["minute"] = int(event["close"])%1440-1
			Aim.daily_events(c)
			totals["signup_total"] += 1
			if event["roster"].size()==capacity:
				totals["signup_early"] += 1
			Calendar.state(c)["minute"] += 1
			Aim.daily_events(c)
			if event["status"]!="FINISHED":
				totals["invalid"] += 1
				continue
			var cup: Dictionary = event["bracket"]
			var seen := {}
			var power_sum := 0.0
			var strongest := ""
			var strongest_power := -1.0
			for id in cup["roster"]:
				if seen.has(id):
					totals["duplicates"] += 1
				seen[id] = true
				var p := World.profile(c,str(id))
				var g := Aim.activity_group(c,p)
				var power := Aim.power(p,str(cup["mode"]))
				power_sum += power
				if power>strongest_power:
					strongest_power = power
					strongest = str(id)
				for bucket in ["entries",prefix+"_entries"]:
					totals[bucket][g] = int(totals[bucket].get(g,0))+1
			var winner := str(cup["champion"])
			var winner_group := Aim.activity_group(c,World.profile(c,winner))
			for bucket in ["titles",prefix+"_titles"]:
				totals[bucket][winner_group] = int(totals[bucket].get(winner_group,0))+1
			if winner==strongest:
				totals[prefix+"_fav_wins"] += 1
			totals[prefix+"_avg_power"] += power_sum/capacity
			totals["events"] += 1
			totals["slots"] += capacity
			totals["field"][str(capacity)] = int(totals["field"].get(str(capacity),0))+1
			var results: Array = cup["results"]
			for j in range(results.size()-1):
				var early: Dictionary = results[j]
				var score: PackedStringArray = str(early["score"]).split(":")
				var rounds: Array = early.get("rounds",[])
				if score.size()!=2 or maxi(int(score[0]),int(score[1]))!=13 or rounds.count(0)!=int(score[0]) or rounds.count(1)!=int(score[1]) or rounds.size()!=int(score[0])+int(score[1]) or str(early["winner"])!=str(early["a"] if int(score[0])==13 else early["b"]):
					totals["invalid"] += 1
				totals["rounds_bo1"] += rounds.size()
			var final: Dictionary = results.back()
			var maps: Array = final.get("maps",[])
			var wins := [0,0]
			if results.size()!=capacity-1 or not maps.size() in [2,3]:
				totals["invalid"] += 1
			for m in maps:
				if maxi(wins[0],wins[1])>=2 or maxi(int(m["our_score"]),int(m["enemy_score"]))!=13 or m["rounds"].size()!=int(m["our_score"])+int(m["enemy_score"]):
					totals["invalid"] += 1
				wins[0 if m["won"] else 1] += 1
				totals["rounds_final"] += m["rounds"].size()
			if maxi(wins[0],wins[1])!=2 or final["score"]!="%d:%d"%wins:
				totals["invalid"] += 1
			totals["series_3"] += int(maps.size()==3)
			totals["maps"] += capacity-2+maps.size()
			totals["prize"] += Aim.prize_for(cup,true)+Aim.prize_for(cup,false)
		if day%60==0:
			print("PROGRESS ",day," days; ",Time.get_ticks_msec()-start," ms")
		Report.day(day,365,{"maps":totals["maps"],"prize":totals["prize"],"invalid":totals["invalid"],"elapsed_ms":Time.get_ticks_msec()-start})
	var paid := 0
	for id in Aim.state(c)["npc_stats"]:
		var p := World.profile(c,str(id))
		var group := Aim.activity_group(c,p)
		var cash := int(Aim.state(c)["npc_stats"][id].get("cup_prize",0))
		totals["payouts"][group] = int(totals["payouts"].get(group,0))+cash
		paid += cash
	totals["elapsed_ms"] = Time.get_ticks_msec()-start
	print("AUDIT ",JSON.stringify(totals))
	var a := Data.fresh_career()
	var b := {"id":"probe","name":"Probe","skill":50.0}
	Attr.ensure(a)
	Attr.ensure(b)
	for gap in [0,5,10,20,30]:
		for key in Attr.MECHANICS+Attr.MENTAL:
			Attr.ensure(a)["attributes"][key] = 50.0+gap
			Attr.ensure(b)["attributes"][key] = 50.0
		for p in [a,b]:
			var form := Form.ensure(p)
			form["form"] = 55.0
			form["confidence"] = 50.0
			form["fatigue"] = 0.0
			Attr.ensure(p)["consistency"] = 60.0
		var won := 0
		var series_won := 0
		for i in range(1000):
			var wins := [0,0]
			for j in range(3):
				var m := Aim.simulate(a,b,"RIFLE",i*101+j*7919+123)
				if j==0:
					won += int(m["won"])
				wins[0 if m["won"] else 1] += 1
				if maxi(wins[0],wins[1])==2:
					break
			series_won += int(wins[0]==2)
		print("SKILL ",gap," ",won," ",series_won)
		if gap==0:
			assert(won>=450 and won<=550)
		if gap==10:
			assert(won>=750 and won<=900 and series_won>=850 and series_won<=970)
	assert(totals["events"]==730 and totals["invalid"]==0 and totals["duplicates"]==0)
	assert(paid==int(totals["prize"]))
	assert(int(totals["titles"].get("GRINDER",0))>365)
	assert(int(totals["day_titles"].get("FREE",0))>100)
	print("PASS: annual AIM tournament audit")
	quit()
