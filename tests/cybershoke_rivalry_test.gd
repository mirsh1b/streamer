extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Habits = preload("res://scripts/dm_habits.gd")
const Stats = preload("res://scripts/dm_duel_stats.gd")
const Data = preload("res://scripts/game_data.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")
const Attr = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var counts := {}
	var changed := 0
	for i in range(600):
		var p := {"id":"habit_%d"%i,"skill":65.0}
		var h := DM.npc_habit(p,20)
		counts[h]=int(counts.get(h,0))+1
		changed+=int(h!=DM.npc_habit(p,380))
		assert(h==DM.npc_habit(p,20))
		if h=="HARDWORKER":
			var duration := DM.session_duration(p,19*1440+600)
			assert(duration>=60 and duration<=90)
	assert(counts.size()==6 and changed>30)
	assert(Habits.habit({"id":"you"},20)=="REGULAR")
	var sniper_trials := 0
	var awp_trials := 0
	for i in range(120):
		var person := {"id":"sniper_%d"%i,"skill":65.0}
		if DM.npc_habit(person,20)=="SNIPER":
			sniper_trials+=1
			awp_trials+=int(DM.npc_weapon(person,20)=="AWP")
	assert(sniper_trials>5 and float(awp_trials)/sniper_trials>=0.65)
	print("DM_SNIPERS ",awp_trials," / ",sniper_trials)
	var tilt := {"id":"tilt_probe","habit":"TILT","joined_at":600,"k":2,"d":28,"worst_streak":14}
	var exits := 0
	for i in range(20): exits+=int(Habits.tilt_exit(tilt,630+i*15,15))
	assert(exits>0 and exits<20)
	tilt["worst_streak"]=2
	assert(not Habits.tilt_exit(tilt,630,15))
	assert(Habits.wants_record({"habit":"RECORD_HUNTER","sample_minutes":12,"sample_k":40},{"k":45}))
	assert(not Habits.wants_record({"habit":"RECORD_HUNTER","sample_minutes":12,"sample_k":2},{"k":45}))
	var c := Data.fresh_career()
	c["day"]=20
	Calendar.state(c)["minute"]=600
	var people := []
	for i in range(6):
		var p := {"id":"duel_%d"%i,"name":"Duel %d"%i,"elo":int(c["elo"])+100,"skill":60.0,"population_slot":i}
		Attr.ensure(p)
		Form.ensure(p)["fatigue"]=0.0
		people.append(p)
	c["faceit_players"]=people
	var s := DM.state(c)
	var expected := [0,0]
	for session in range(12):
		c["day"]=20+session
		Calendar.state(c)["minute"]=600
		Calendar.state(c)["energy"]=100
		Form.ensure(c)["fatigue"]=0.0
		var rows := []
		for p in people:
			Form.ensure(p)["fatigue"]=0.0
			rows.append(DM.row(p,"AWP"))
		s["servers"][0]["rows"]=rows
		s["servers"][0]["last"]=DM.stamp(c)
		assert(DM.join(c,0,"AK-47","TAP"))
		for step in range(10):
			assert(DM.train_step(c))
			DM._simulate(c,0,3,DM.stamp(c)+3)
			Calendar.state(c)["minute"]+=3
		var active: Dictionary = s["session"]
		assert(active["classified_duels"]==[active["k"],active["d"]])
		assert(active["opponent_types"]["SNIPER"]==active["classified_duels"])
		assert(active["opponent_types"]["PEER"]==active["classified_duels"])
		expected[0]+=int(active["k"])
		expected[1]+=int(active["d"])
		DM.finish(c)
		assert(DM.opponent_analysis(c)["ALL"]==expected)
		assert(DM.finish(c).is_empty())
	var totals := [0,0]
	var repeated := 0
	for r in DM.rivalries(c).values():
		totals[0]+=int(r["k"])
		totals[1]+=int(r["d"])
		assert(r["early"].size()<=5 and r["recent"].size()<=5)
		if int(r["meetings"])>=10:
			repeated+=1
			assert(int(r["early"][-1][2])<int(r["recent"][0][2]))
	assert(totals==expected and repeated>0)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	DM.recover(restored)
	assert(int(DM.opponent_analysis(restored)["ALL"][0])==expected[0])
	assert(DM.rivalries(restored).size()==6)
	print("DM_HABITS ",JSON.stringify(counts)," changed ",changed)
	print("DM_RIVALS ",JSON.stringify({"duels":expected,"repeat_rivals":repeated,"groups":DM.opponent_analysis(c)}))
	print("PASS: individual habits, true streak exit, direct duels, exact categories and bounded rivalry history")
	quit()
