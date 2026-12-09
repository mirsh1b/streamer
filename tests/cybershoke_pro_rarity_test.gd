extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")
const Mail = preload("res://scripts/player_mail.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var pros: Array = []
	var ordinary: Array = []
	for p in c["faceit_players"]:
		if Activity.category(p) in Activity.PRO_KINDS:
			pros.append(p)
		else:
			ordinary.append(p)
	assert(pros.size()>=12 and ordinary.size()>=10)
	# Count actual deterministic daily intentions across all professional NPCs.
	var old_intents := 0
	var new_intents := 0
	var trials := 0
	for day in range(2,32):
		for p in pros:
			var kind := Activity.category(p)
			var old_chance := int({"T1":83,"T2":88,"T3":89}[kind])
			if DM.specialist_bonus(p)>0.0:
				old_chance = maxi(old_chance,94)
			old_intents += int(DM._personal_choice(p,"dm-day/%d"%day,100)<old_chance)
			var willing := DM.daily_dm_intent(p,day,kind)
			new_intents += int(willing)
			trials += 1
			assert(willing==DM.daily_dm_intent(p,day,kind))
	assert(new_intents>0 and float(new_intents)/trials<0.08)
	assert(old_intents>new_intents*10)
	print("DM_PRO_INTENT ",JSON.stringify({"samples":trials,"before":old_intents,"after":new_intents}))
	# Deliberately reproduce an old save with twelve professionals in one room.
	c["day"] = 2
	Calendar.state(c)["minute"] = 19*60
	var s := DM.state(c)
	var now := DM.stamp(c)
	for i in range(12):
		s["servers"][0]["rows"].append(DM.row(pros[i],"AK-47"))
	var regular: Dictionary = DM.row(ordinary[0],"AK-47")
	regular["k"] = 42
	regular["d"] = 17
	s["servers"][0]["rows"].append(regular)
	s["bucket"] = floori(float(now)/DM.WINDOW)
	s["pro_roster_version"] = 0
	DM.recover(c)
	var saved_pros := 0
	var saved_regular := false
	for member in s["servers"][0]["rows"]:
		saved_pros += int(member["pro"])
		if member["id"]==regular["id"]:
			saved_regular = true
			assert(member["k"]==42 and member["d"]==17)
	assert(saved_pros<=DM.MAX_PUBLIC_PROS and saved_regular)
	DM.sync(c,now)
	var occupied_samples := 0
	var snapshots := 0
	var pro_rooms := 0
	var max_pros := 0
	var peak_fill := 0
	var peak_samples := 0
	# Actual roster and combat progression during three evenings, with no
	# subscription-dependent admission of professional NPCs.
	for day in range(3,6):
		c["day"] = day
		for p in c["faceit_players"]:
			Form.npc_sleep(p,day)
		Calendar.state(c)["minute"] = 16*60
		for step in range(28):
			now = DM.stamp(c)
			DM.advance(c,now,15)
			Calendar.state(c)["minute"] += 15
			var seen := {}
			for server in DM.state(c)["servers"]:
				var n := 0
				assert(server["rows"].size()<=DM.CAPACITY)
				for member in server["rows"]:
					assert(not seen.has(member["id"]))
					seen[member["id"]] = true
					n += int(member["pro"] and member["id"]!="you")
				assert(n<=DM.MAX_PUBLIC_PROS)
				max_pros = maxi(max_pros,n)
				pro_rooms += int(n>0)
				snapshots += 1
				occupied_samples += server["rows"].size()
				if int(Calendar.state(c)["minute"])>=18*60 and int(Calendar.state(c)["minute"])<=22*60:
					peak_fill += server["rows"].size()
					peak_samples += 1
	assert(float(pro_rooms)/snapshots<0.35,"Professional encounters should be occasional")
	print("DM_PRO_ROSTERS ",JSON.stringify({"snapshots":snapshots,"pro_rooms":pro_rooms,"max_pros":max_pros,"mean_fill":float(occupied_samples)/snapshots,"peak_mean":float(peak_fill)/maxi(1,peak_samples)}))
	# Existing subscription rules: public vs reserve slots, actual pro alerts.
	var notice := Data.fresh_career()
	var ns := DM.state(notice)
	ns["servers"][0]["rows"] = [DM.row(pros[0],"AK-47")]
	DM._notify_pro(notice,ns,480)
	assert(Mail.state(notice)["messages"].is_empty())
	ns["subscription"] = "ELITE"
	ns["expires"] = 43200
	DM._notify_pro(notice,ns,480)
	DM._notify_pro(notice,ns,495)
	assert(Mail.state(notice)["messages"].size()==1)
	for i in range(17):
		ns["servers"][0]["rows"].append(DM.row(ordinary[i%ordinary.size()],"AK-47"))
	assert(DM.can_join(notice,0))
	ns["subscription"] = "FREE"
	assert(not DM.can_join(notice,0))
	ns["subscription"] = "ELITE"
	ns["servers"][0]["rows"].append(DM.row(ordinary[0],"AK-47"))
	ns["servers"][0]["rows"].append(DM.row(ordinary[1],"AK-47"))
	assert(not DM.can_join(notice,0))
	print("PASS: rare professional public DM, legacy roster cleanup, reserve seats and real arrival alerts")
	quit()
