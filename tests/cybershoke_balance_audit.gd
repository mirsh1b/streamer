extends SceneTree
# Real Godot simulation audit: fixed cohorts, seeded windows, actual DM code.
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const World = preload("res://scripts/faceit_world.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const SAMPLES := 48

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

func _measure(skill: float, style: String, stability: float, weapon: String, population: int, fatigue: float = 0.0) -> Dictionary:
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
			var p := _profile(i,skill if i==0 else 65.0,style if i==0 else "COMPLETE",stability if i==0 else 70.0,weapon if i==0 else "AK-47")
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
	return {"skill":skill,"style":style,"stability":stability,"weapon":weapon,"population":population,"fatigue":fatigue,"sessions":SAMPLES,"kills":float(sum_k)/SAMPLES,"deaths":float(sum_d)/SAMPLES,"kd":float(sum_k)/maxf(1.0,float(sum_d)),"hs":100.0*heads/maxf(1.0,float(sum_k)),"k10":kills[int(SAMPLES*0.1)],"k90":kills[int(SAMPLES*0.9)],"ms":Time.get_ticks_msec()-start}

# A pair of counterfactual queues on identical career snapshots. The actual
# queue reservation and advancement code determine the wait, not a formula.
func _wait_probe(source: Dictionary,index: int,plan: String) -> int:
	var c: Dictionary = source.duplicate(true)
	var s := DM.state(c)
	s["subscription"] = plan
	s["expires"] = DM.stamp(c)+43200
	if DM.can_join(c,index):
		return 0
	if not DM.queue(c,index):
		return -1
	for elapsed in range(3,61,3):
		DM.advance(c,DM.stamp(c),3)
		Calendar.state(c)["minute"] += 3
		if DM.can_join(c,index):
			DM.cancel_queue(c)
			return elapsed
	return 63

func _world_probe() -> Dictionary:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var start := Time.get_ticks_msec()
	var people := {}
	var pro_seen := {}
	var pro_hours := [0,0,0,0]
	var fill := 0
	var snapshots := 0
	var unique := true
	var max_dm := 0
	var busy := 0
	var full := 0
	var priority_open := 0
	var peak_count := 0
	var peak_busy := 0
	var peak_full := 0
	var night_count := 0
	var night_fill := 0
	var waits := []
	var hour_sum := []
	hour_sum.resize(24)
	hour_sum.fill(0)
	# Seven days of DM-only calendar/roster activity with daily recovery.
	# This is not a full career or an official-match simulation.
	for day in range(2,9):
		c["day"] = day
		for p in c["faceit_players"]:
			Form.npc_sleep(p,day)
		for hour in range(24):
			Calendar.state(c)["minute"] = hour*60
			var stamp := DM.stamp(c)
			if hour in [13,19,21]:
				DM.sync(c,stamp)
				var sample: Dictionary = c.duplicate(true)
				var offset := posmod(day*7+hour*3,15)
				DM.advance(sample,stamp,offset)
				Calendar.state(sample)["minute"] += offset
				var index := posmod(day+hour,DM.MAPS.size())
				var free := _wait_probe(sample,index,"FREE")
				var paid := _wait_probe(sample,index,"PREMIUM")
				if free>=0 and paid>=0:
					waits.append([free,paid])
			DM.advance(c,stamp,60)
			var seen := {}
			for server in DM.state(c)["servers"]:
				assert(server["rows"].size()<=20)
				fill += server["rows"].size()
				snapshots += 1
				var occupancy: int = server["rows"].size()
				busy += int(occupancy>=DM.PUBLIC_CAPACITY)
				full += int(occupancy==DM.CAPACITY)
				priority_open += int(occupancy>=DM.PUBLIC_CAPACITY and occupancy<DM.CAPACITY)
				hour_sum[hour] += occupancy
				if hour>=12 and hour<24:
					peak_count += 1
					peak_busy += int(occupancy>=DM.PUBLIC_CAPACITY)
					peak_full += int(occupancy==DM.CAPACITY)
				if hour>=2 and hour<7:
					night_count += 1
					night_fill += occupancy
				for p in server["rows"]:
					if seen.has(p["id"]):
						unique = false
					seen[p["id"]] = true
					people[p["id"]] = true
					if bool(p.get("pro",false)):
						pro_seen[p["id"]] = true
						pro_hours[mini(3,floori(float(hour)/6.0))] += 1
		for p in c["faceit_players"]:
			max_dm = maxi(max_dm,DM.npc_minutes(p,day))
	var s := DM.state(c)
	assert(unique and max_dm<=DM.NPC_DM_LIMIT)
	var free_sum := 0
	var paid_sum := 0
	var faster := 0
	for pair in waits:
		free_sum += int(pair[0])
		paid_sum += int(pair[1])
		faster += int(pair[0]>pair[1])
	print("DM_QUEUE ",JSON.stringify({"samples":waits.size(),"free_mean":float(free_sum)/maxi(1,waits.size()),"premium_mean":float(paid_sum)/maxi(1,waits.size()),"premium_faster":faster,"pairs":waits}))
	return {"days":7,"unique":people.size(),"pro_unique":pro_seen.size(),"pro_6h_bins":pro_hours,"mean_fill":float(fill)/maxi(1,snapshots),"snapshots":snapshots,"max_npc_minutes":max_dm,"public_blocked_pct":100.0*busy/snapshots,"full_pct":100.0*full/snapshots,"premium_immediate_when_free_blocked_pct":100.0*priority_open/maxi(1,busy),"peak_public_blocked_pct":100.0*peak_busy/maxi(1,peak_count),"peak_full_pct":100.0*peak_full/maxi(1,peak_count),"night_mean":float(night_fill)/maxi(1,night_count),"hour_fill":hour_sum.map(func(v): return float(v)/21.0),"record_count":s["records"].size(),"record_scopes":s.get("record_scopes",{}).size(),"record_days":s.get("record_days",{}).size(),"ms":Time.get_ticks_msec()-start}

func _run() -> void:
	# Cheap deterministic invariants before the existing opt-in simulation.
	var kernel := preload("res://scripts/dm_combat_kernel.gd")
	for population in [2,6,20]:
		for weapon in DM.WEAPONS:
			for enemy in DM.WEAPONS:
				var p := kernel.weapon_hit_chance(65.0,65.0,population,str(weapon),str(enemy))
				var q := kernel.weapon_hit_chance(65.0,65.0,population,str(enemy),str(weapon))
				assert(p>0.0 and p<1.0 and absf(p+q-1.0)<0.000001)
				if weapon==enemy: assert(is_equal_approx(p,0.5))
		var glock := kernel.weapon_hit_chance(65.0,65.0,population,"Glock-18","AK-47")
		assert(glock>0.20 and glock<0.30)
		assert(kernel.weapon_hit_chance(95.0,35.0,population,"Glock-18","AK-47")>glock)
		assert(kernel.weapon_hit_chance(65.0,65.0,population,"Desert Eagle","AK-47")>glock)
		var awp := kernel.weapon_hit_chance(65.0,65.0,population,"AWP","AK-47")
		assert(awp>0.56 and awp<0.60)
	assert(is_equal_approx(DM._tempo_from_style("COMPLETE","AWP"),0.62))
	assert(DM._tempo_from_style("PRECISION_AWP","AWP")<0.60)
	assert(DM._tempo_from_style("AGGRESSIVE","AWP")<DM._tempo_from_style("COMPLETE","AK-47"))
	var result := []
	for skill in [35.0,55.0,65.0,75.0,95.0]:
		result.append(_measure(skill,"COMPLETE",70.0,"AK-47",20))
	for style in ["AGGRESSIVE","PRECISION_AWP","TACTICIAN"]:
		result.append(_measure(75.0,style,70.0,"AK-47",20))
	for weapon in ["M4A1-S","M4A4","AWP","Desert Eagle","USP-S","Glock-18"]:
		result.append(_measure(75.0,"COMPLETE",70.0,weapon,20))
	result.append(_measure(75.0,"COMPLETE",20.0,"AK-47",20))
	result.append(_measure(75.0,"COMPLETE",95.0,"AK-47",20))
	result.append(_measure(75.0,"COMPLETE",70.0,"AK-47",6))
	result.append(_measure(75.0,"COMPLETE",70.0,"AK-47",20,50.0))
	for r in result:
		print("DM_AUDIT ",JSON.stringify(r))
	assert(float(result[0]["kd"])<float(result[1]["kd"]) and float(result[1]["kd"])<float(result[2]["kd"]) and float(result[2]["kd"])<float(result[3]["kd"]) and float(result[3]["kd"])<float(result[4]["kd"]))
	assert(float(result[-1]["kd"])<float(result[3]["kd"]))
	# Equal skill must not erase the difference in career styles, and a
	# stable player must have a narrower observed spread than an erratic one.
	assert(float(result[5]["kills"])>float(result[6]["kills"])*1.25)
	assert(float(result[5]["deaths"])>float(result[6]["deaths"])*1.25)
	assert(float(result[10]["hs"])<float(result[3]["hs"]))
	assert(float(result[11]["kd"])<float(result[3]["kd"]))
	assert(float(result[14]["k90"])-float(result[14]["k10"])>float(result[15]["k90"])-float(result[15]["k10"])+10.0)
	var choices := {}
	var habits := {}
	for i in range(300):
		var profile := _profile(i,65.0,"COMPLETE",70.0,"AK-47")
		choices[DM.npc_weapon(profile)] = true
		habits[DM._personal_choice(profile,"dm-pro-habit",3)] = true
	assert(choices.size()==DM.WEAPONS.size() and habits.size()==3)
	for skill in [40.0,50.0,60.0,70.0,80.0,90.0,99.0]:
		var measured := _measure(skill,"COMPLETE",70.0,"AK-47",20)
		print("DM_OVR_GRID ",JSON.stringify(measured))
	var world := _world_probe()
	for count in world["pro_6h_bins"]:
		assert(int(count)>0)
	print("DM_WORLD ",JSON.stringify(world))
	var report := {"scenarios":result,"world":world}
	var f := FileAccess.open("res://test-output/dm-balance.json",FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify(report,"  "))
	print("PASS: expanded DM balance audit; sessions=",result.size()*SAMPLES)
	quit()
