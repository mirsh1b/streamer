extends SceneTree
const Aim = preload("res://scripts/aim_hub.gd")
const UI = preload("res://scripts/aim_hub_ui.gd")
const Data = preload("res://scripts/game_data.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Codec = preload("res://scripts/career_save_codec.gd")

static func old_pool(c: Dictionary,mode: String) -> Array:
	var pool: Array = []
	var day := int(c["day"])
	var minute := int(c["calendar"]["minute"])
	var hour := floori(float(minute)/60.0)
	for p in Aim.eligible_players(c):
		var interest := float(Activity.life_roll(p,day,"aim-arrival/%d"%hour,10000))/10000.0
		if interest>=Aim.activity_weight(c,p): continue
		var preferred: String = Aim.MODES[Activity.life_roll(p,day,"aim-mode/%d"%hour,Aim.MODES.size())]
		if preferred!=mode: continue
		var arrival := Activity.life_roll(p,day,"aim-minute/%d"%hour,48)
		var patience := 5+Activity.life_roll(p,day,"aim-patience/%d"%hour,8)
		if minute%60>=arrival and minute%60<arrival+patience: pool.append(p)
	return pool

static func verify() -> void:
	var r := UI.round_report({"rounds":[0,0,1,1,1,0,1],"our_score":3,"enemy_score":4})
	assert(r["lead"]==2 and r["deficit"]==1 and r["streaks"]==[2,3])
	assert(r["points"][6]=={"a":3,"b":4,"side":1,"diff":-1})
	assert(UI.round_report({"rounds":[0,2],"our_score":1,"enemy_score":1}).is_empty())
	assert(UI.round_report({"rounds":[0,1],"our_score":13,"enemy_score":1}).is_empty())
	var c := Data.fresh_career()
	var p := {"id":"probe","name":"Probe","elo":1100,"skill":40.0,"matches":0,"history":[]}
	var s := Aim.state(c)
	for i in range(65):
		var duel := Aim.simulate(c,p,Aim.MODES[i%3],i+100)
		Aim._remember(c,duel,false)
		assert(not UI.round_report(s["history"][0]).is_empty())
	assert(s["history"].size()==65 and int(s["played"])==65)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Aim.state(restored)["history"].size()==65)
	assert(JSON.stringify(Aim.state(restored)["history"][-1])==JSON.stringify(JSON.parse_string(JSON.stringify(s["history"][-1]))))
	print("PASS: 65 retained real round-engine maps, full JSON round trip, accurate lead, deficit, streaks, invalid sequence rejection")

func _initialize() -> void:
	verify()
	var path := OS.get_environment("AIM_REVIEW_SAVE")
	if not path.is_empty():
		var c: Dictionary = JSON.parse_string(Codec.read_text(path))
		var samples := 0
		var total := 0
		for minute in [480,483,540,720,960,963,1080,1083,1140,1260,1320,1380]:
			c["calendar"]["minute"] = minute
			var pools := Aim.queue_snapshot(c)
			var seen := {}
			for mode in Aim.MODES:
				assert(pools[mode]==old_pool(c,mode))
				assert(pools[mode]==Aim.queue_pool(c,mode))
				for p in pools[mode]:
					assert(not seen.has(p["id"]))
					seen[p["id"]]=true
					total+=1
				samples+=1
			print("QUEUE ",minute," ",pools["RIFLE"].size(),"/",pools["PISTOL"].size(),"/",pools["AWP"].size())
		assert(total>0)
		print("PASS: ",samples," exact old/new queue comparisons; no duplicate NPC across disciplines")
	quit()
