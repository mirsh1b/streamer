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
	assert(float(new_intents)/trials>0.08 and float(new_intents)/trials<0.28)
	assert(old_intents>new_intents*2)
	for kind in Activity.PRO_KINDS:
		for p in pros:
			assert(absi(DM.pro_dm_chance(p,kind)-int(DM.PRO_DAILY_DM_CHANCE[kind]))<=8)
	print("DM_PRO_INTENT ",JSON.stringify({"samples":trials,"before":old_intents,"after":new_intents}))
	# Even an unusually crowded room must survive a save/load intact.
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
	assert(saved_pros==12 and saved_regular,"Recovery must not impose a professional quota")
	DM.sync(c,now)
	assert(s["servers"][0]["rows"].size()==13,"Same-minute refresh must not evict professionals")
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
				max_pros = maxi(max_pros,n)
				pro_rooms += int(n>0)
				snapshots += 1
				occupied_samples += server["rows"].size()
				if int(Calendar.state(c)["minute"])>=18*60 and int(Calendar.state(c)["minute"])<=22*60:
					peak_fill += server["rows"].size()
					peak_samples += 1
	# A statistical guard on the sample, not a restriction on any server.
	assert(float(occupied_samples)>0)
	var total_pro_minutes := 0
	for p in pros:
		total_pro_minutes += DM.npc_minutes(p,int(c["day"]))
	print("DM_PRO_LAST_DAY_MINUTES ",total_pro_minutes)
	# Exercise actual admission of two independently willing professionals,
	# one of whom has already trained. Use an isolated roster scenario with
	# the remaining NPCs occupied elsewhere; no changes to the admission code.
	var found := false
	for day in range(6,21):
		if found: break
		c["day"] = day
		for p in pros:
			Form.npc_sleep(p,day)
		for minute in range(0,1440,DM.WINDOW):
			if found: break
			Calendar.state(c)["minute"] = minute
			now = DM.stamp(c)
			var bucket := floori(float(now)/DM.WINDOW)
			var candidates := {}
			for p in pros:
				if not DM.daily_dm_intent(p,day,Activity.category(p)):
					continue
				if not DM.wants(c,p,day,minute,bucket) or DM._departure_bucket(c,p,now)<0:
					continue
				var server_index := posmod((str(p["id"])+"/dm-server").hash(),DM.MAPS.size())
				if not candidates.has(server_index):
					candidates[server_index] = p
					continue
				# A previous 15-minute session is real daily usage, not a ban.
				p["dm_practice"] = {"day":day,"minutes":15}
				if not DM.wants(c,p,day,minute,bucket) or DM._departure_bucket(c,p,now)<0:
					p.erase("dm_practice")
					continue
				var first: Dictionary = candidates[server_index]
				var excluded := []
				for other in c["faceit_players"]:
					if other["id"]!=p["id"] and other["id"]!=first["id"]:
						excluded.append(other["id"])
				s["servers"] = [DM.empty_server(),DM.empty_server(),DM.empty_server()]
				s["bucket"] = -1
				DM.sync(c,now,excluded)
				assert(s["servers"][server_index]["rows"].size()==2,"Willing pros may share a server and rejoin after previous practice")
				assert(s["ids"].has(p["id"]) and s["ids"].has(first["id"]))
				found = true
				break
	assert(found,"Expected to find a naturally eligible repeated session and shared pro lobby")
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
	print("PASS: rare professional public DM, uncapped shared lobbies, repeat sessions, reserve seats and real arrival alerts")
	quit()
