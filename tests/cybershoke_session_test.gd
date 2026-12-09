extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")
const Schema = preload("res://scripts/save_schema.gd")

func _initialize() -> void:
	call_deferred("_run")

func snapshot(c: Dictionary) -> Dictionary:
	var result := {}
	for server in DM.state(c)["servers"]:
		assert(server["rows"].size()<=DM.CAPACITY)
		for p in server["rows"]:
			assert(not result.has(p["id"]))
			result[p["id"]]=p
	return result

func _run() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	c["day"]=2
	Calendar.state(c)["minute"]=19*60+59
	var now := DM.stamp(c)
	DM.sync(c,now)
	var initial := snapshot(c)
	assert(initial.size()>6)
	for p in initial.values():
		var length := int(p["departure_bucket"])*DM.WINDOW-int(p["joined_at"])
		assert(length>=15 and length<=DM.NPC_DM_LIMIT)
	DM.sync(c,now)
	assert(snapshot(c)==initial,"Same-minute refresh changed roster")
	# A forced exit cannot reconnect at the next roster boundary.
	var id := str(initial.keys()[0])
	DM.sync(c,now,[id])
	assert(not snapshot(c).has(id))
	DM.advance(c,now,1)
	Calendar.state(c)["minute"]+=1
	assert(not snapshot(c).has(id),"Immediate rejoin after exclusion")
	# Real sessions across two evenings. Check actual retained identities,
	# not only the target-duration helper.
	var durations: Array[int]=[]
	var plans := {}
	var departures := 0
	var shorter := 0
	var total := 0
	for day in [2,3]:
		c["day"]=day
		if day==3:
			for p in c["faceit_players"]: Form.npc_sleep(p,day)
			Calendar.state(c)["minute"]=12*60+13
			DM.sync(c,DM.stamp(c))
		for tick in range(0,240,3):
			now=DM.stamp(c)
			var before := snapshot(c)
			DM.advance(c,now,3)
			Calendar.state(c)["minute"]+=3
			var after := snapshot(c)
			for key in before:
				if not after.has(key):
					var played := DM.stamp(c)-int(before[key]["joined_at"])
					durations.append(played)
					departures+=1
					total+=played
					shorter+=int(played<10)
					assert(int(World.profile(c,str(key)).get("dm_rest_until",-1))>floori(float(DM.stamp(c))/DM.WINDOW))
			for key in after:
				var p: Dictionary=after[key]
				var planned := int(p["departure_bucket"])*DM.WINDOW-int(p["joined_at"])
				assert(planned>=15 and planned<=DM.NPC_DM_LIMIT)
				plans[planned]=true
				if before.has(key):
					assert(int(p["joined_at"])==int(before[key]["joined_at"]))
					assert(int(p["k"])>=int(before[key]["k"]))
	assert(departures>20 and plans.size()>=3)
	assert(float(total)/departures>=25.0,"Sessions too short on average")
	assert(float(shorter)/departures<=0.10,"Too many sub-ten-minute sessions")
	var restored := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	DM.recover(restored)
	for key in snapshot(restored):
		var p: Dictionary=snapshot(restored)[key]
		assert(int(p["joined_at"])==int(snapshot(c)[key]["joined_at"]))
	print("DM_SESSION_AUDIT ",JSON.stringify({"departures":departures,"mean_minutes":float(total)/departures,"under_10":shorter,"planned_lengths":plans.keys()}))
	print("PASS: varied sustained DM sessions, forced-exit cooldown and saved session timing")
	quit()
