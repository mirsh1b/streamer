extends SceneTree
# Real Godot simulation audit: fixed cohorts, seeded windows, actual DM code.
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const World = preload("res://scripts/faceit_world.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const SAMPLES := 72

func _initialize() -> void:
	call_deferred("_run")

func _profile(slot: int,skill: float,style: String,stability: float,weapon: String) -> Dictionary:
	var p := {"id":"dm_audit_%d"%slot,"name":"Probe %d"%slot,"skill":skill,"elo":1500,"population_slot":slot,"preferred_role":"RIFLER"}
	var d := Attr.ensure(p)
	for key in Attr.MECHANICS+Attr.MENTAL:
		d["attributes"][key] = skill
	d["playing_style"] = style
	d["consistency"] = stability
	var f := Form.ensure(p)
	f["form"] = 55.0
	f["confidence"] = 50.0
	f["fatigue"] = 0.0
	f["strain"] = 0.0
	p["audit_weapon"] = weapon
	return p

func _measure(skill: float, style: String, stability: float, weapon: String, population: int, fatigue: float = 0.0, opponent_skill: float = 65.0) -> Dictionary:
	var kills: Array[float] = []
	var deaths: Array[float] = []
	var heads := 0
	var sum_k := 0
	var sum_d := 0
	var start := Time.get_ticks_msec()
	for trial in range(SAMPLES):
		var c := Data.fresh_career()
		var rows := []
		var roster := []
		for i in range(population):
			var p := _profile(i,skill if i==0 else opponent_skill,style if i==0 else "COMPLETE",stability if i==0 else 70.0,weapon if i==0 else "AK-47")
			if i==0:
				Form.ensure(p)["fatigue"] = fatigue
			roster.append(p)
			rows.append(DM.row(p,str(p["audit_weapon"])))
		c["faceit_players"] = roster
		DM.state(c)["servers"][0]["rows"] = rows
		# Five live updates, exactly 15 minutes.
		for step in range(5):
			DM._simulate(c,0,3,1440+trial*30+(step+1)*3)
		var total_k := 0
		var total_d := 0
		for r in rows:
			total_k += int(r["k"])
			total_d += int(r["d"])
			assert(int(r["hs"])<=int(r["k"]))
		assert(total_k==total_d)
		var own: Dictionary = rows[0]
		var k := int(own["k"])
		var d := int(own["d"])
		kills.append(float(k))
		deaths.append(float(d))
		sum_k += k
		sum_d += d
		heads += int(own["hs"])
	kills.sort()
	deaths.sort()
	return {"skill":skill,"opponent_skill":opponent_skill,"style":style,"stability":stability,"weapon":weapon,"population":population,"fatigue":fatigue,"sessions":SAMPLES,"kills":float(sum_k)/SAMPLES,"deaths":float(sum_d)/SAMPLES,"kd":float(sum_k)/maxf(1.0,float(sum_d)),"hs":100.0*heads/maxf(1.0,float(sum_k)),"k10":kills[int(SAMPLES*0.1)],"k90":kills[int(SAMPLES*0.9)],"ms":Time.get_ticks_msec()-start}

func _run() -> void:
	for n in [2,3,6,20]:
		var results := []
		for matchup in [[35.0,85.0],[85.0,35.0],[95.0,65.0],[75.0,65.0],[65.0,65.0]]:
			var r := _measure(matchup[0],"COMPLETE",70.0,"AK-47",n,0.0,matchup[1])
			print("KD_PROBE ",JSON.stringify(r))
			results.append(float(r["kd"]))
		assert(results[0]>0.20 and results[0]<0.55)
		assert(results[1]>2.0 and results[1]<4.5)
		assert(results[2]>results[3] and results[2]<3.2)
		assert(results[3]>1.05 and results[3]<1.7)
		assert(results[4]>0.8 and results[4]<1.2)
		assert(absf(DM.hit_chance(85.0,35.0,n)+DM.hit_chance(35.0,85.0,n)-1.0)<0.00001)
	print("PASS: sparse and full-server K/D; 1440 actual sessions")
	quit()
