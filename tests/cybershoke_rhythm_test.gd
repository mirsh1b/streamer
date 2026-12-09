extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const Form = preload("res://scripts/player_form.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Schema = preload("res://scripts/save_schema.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var identities := {}
	var peaks := {}
	for i in range(100):
		var p := {"id":"rhythm_%d"%i,"skill":65.0}
		var traits := DM.rhythm_traits(p)
		identities[str(traits["warm"])] = true
		peaks[str(traits["peak_end"])] = true
		var cold := DM.rhythm_preview(p,0.0)
		var peak := DM.rhythm_preview(p,float(traits["warm"])+1.0)
		var late := DM.rhythm_preview(p,120.0)
		assert(cold["phase"]=="COLD" and peak["phase"]=="PEAK" and late["phase"]=="FADING")
		assert(float(cold["modifier"])<float(peak["modifier"]) and float(late["modifier"])<float(peak["modifier"]))
	assert(identities.size()>10 and peaks.size()>10)
	var c := Data.fresh_career()
	Calendar.state(c)["minute"] = 600
	var roster := []
	var rows := []
	for i in range(12):
		var p := {"id":"rhythm_roster_%d"%i,"name":"Probe %d"%i,"elo":1500,"skill":65.0,"population_slot":i}
		Attr.ensure(p)
		Form.ensure(p)["fatigue"] = 0.0
		roster.append(p)
		rows.append(DM.row(p,"AK-47"))
	c["faceit_players"] = roster
	var s := DM.state(c)
	s["servers"][0]["rows"] = rows
	s["servers"][0]["last"] = DM.stamp(c)
	assert(DM.join(c,0,"AK-47","SPRAY"))
	var phases := {}
	for step in range(30):
		assert(DM.train_step(c))
		DM._simulate(c,0,3,DM.stamp(c)+3)
		Calendar.state(c)["minute"] += 3
		var active: Dictionary = s["session"]
		phases[str(active["rhythm"]["phase"])] = true
		if step==5:
			assert(DM.change_loadout(c,"M4A1-S","SPRAY"))
		if step==10:
			var copy := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
			DM.recover(copy)
			assert(DM.state(copy)["last_session"]["timeline"].size()==6)
			assert(DM.personal(copy)["sessions"]==1)
			DM.recover(copy)
			assert(DM.personal(copy)["sessions"]==1)
	assert(phases.has("COLD") and phases.has("WARMING") and phases.has("PEAK") and phases.has("FADING"))
	var result := DM.finish(c)
	var totals := [0,0,0,0]
	for part in result["timeline"]:
		for i in range(4):
			totals[i] += int(part[["k","d","hs","minutes"][i]])
		assert(int(part["minutes"])==6 and int(part["hs"])<=int(part["k"]))
	assert(totals==[result["k"],result["d"],result["hs"],90])
	assert(result["timeline"].size()==15)
	print("RHYTHM_SESSION ",JSON.stringify(result["timeline"]))
	var last := float(c["dm_rhythm"]["exposure"])
	assert(last>=89.0)
	assert(DM.join(c,0,"AK-47","SPRAY"))
	assert(DM.train_step(c))
	DM._simulate(c,0,3,DM.stamp(c)+3)
	Calendar.state(c)["minute"] += 3
	assert(float(c["dm_rhythm"]["exposure"])>last and s["session"]["rhythm"]["phase"]=="FADING")
	DM.finish(c)
	var cooled := DM._rhythm_step(c,3,DM.stamp(c)+360,true)
	assert(cooled["phase"]=="COLD")
	var empty := Data.fresh_career()
	Calendar.state(empty)["minute"]=600
	assert(DM.join(empty,0,"AK-47","SPRAY"))
	assert(DM.train_step(empty))
	DM._simulate(empty,0,3,DM.stamp(empty)+3)
	var idle: Dictionary = DM.state(empty)["session"]
	assert(idle["rhythm"]["phase"]=="IDLE" and idle["timeline"][0]["k"]==0 and idle["timeline"][0]["combat_minutes"]==0)
	print("PASS: real session rhythm, actual event totals, individual traits, reconnect, empty servers and save recovery")
	quit()
