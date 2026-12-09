extends RefCounted

const Calendar = preload("res://scripts/career_calendar.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Dynamic = preload("res://scripts/dynamic_career.gd")
const Progress = preload("res://scripts/career_progress.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Simulator = preload("res://scripts/match_simulator.gd")
const Roles = preload("res://scripts/role_system.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Contract = preload("res://scripts/career_contract_data.gd")
const MAX_DAYS := 3650
const FOCUSES := ["AIM","UTILITY","GAME SENSE","MOVEMENT","CLUTCH","TEAM PLAY"]

static func default_plan(weekday: int) -> Dictionary:
	return {"training": [FOCUSES[weekday % 4]] if weekday < 5 else [], "matches": 1 if weekday < 5 else 0, "map": "AUTO"}

static func clean_plan(value: Variant) -> Dictionary:
	var p: Dictionary = value if value is Dictionary else {}
	var training: Array = []
	if p.get("training") is Array:
		for focus in p["training"]:
			if focus in FOCUSES and training.size() < Calendar.MAX_TRAINING:
				training.append(str(focus))
	var count = p.get("matches",0)
	var map_name := str(p.get("map","AUTO"))
	return {"training":training,"matches":int(clampf(float(count),0.0,float(Calendar.MAX_MATCHES))) if (count is int or count is float) and is_finite(float(count)) else 0,"map":map_name if map_name in Attributes.MAPS or map_name=="AUTO" else "AUTO"}

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("career_planner",{}) if c.get("career_planner",{}) is Dictionary else {}
	if not s.get("week") is Array or s["week"].size()!=7:
		var week: Array = []
		for i in range(7):
			week.append(default_plan(i))
		s["week"] = week
	if not s.get("dates") is Dictionary:
		s["dates"] = {}
	if not s.get("last_run") is Dictionary:
		s["last_run"] = {}
	c["career_planner"] = s
	return s

static func plan(c: Dictionary, day: int) -> Dictionary:
	var s := state(c)
	var key := str(maxi(1,day))
	return clean_plan(s["dates"].get(key,s["week"][(maxi(1,day)-1)%7]))

static func set_plan(c: Dictionary, day: int, value: Dictionary, weekly: bool) -> void:
	var s := state(c)
	if weekly:
		s["week"][(maxi(1,day)-1)%7] = clean_plan(value)
		s["dates"].erase(str(day))
	elif day >= int(c.get("day",1)):
		s["dates"][str(day)] = clean_plan(value)

static func clear_date(c: Dictionary, day: int) -> void:
	state(c)["dates"].erase(str(day))

static func prune(c: Dictionary) -> void:
	var dates: Dictionary = state(c)["dates"]
	for key in dates.keys():
		if str(key).is_valid_int() and int(key) < int(c.get("day",1)):
			dates.erase(key)

static func _faceit_today(c: Dictionary) -> int:
	var count := 0
	for entry in Calendar.state(c)["history"]:
		if entry is Dictionary and int(entry.get("day",0)) == int(c["day"]) and entry.get("activity","")=="FACEIT":
			count += 1
	return count

static func _rest(c: Dictionary, advance: Callable) -> void:
	var start := Calendar.stamp(c)
	await advance.call(Calendar.REST_MINUTES,true,[])
	Calendar.complete_rest(c)
	Dynamic.activity(c,"REST")
	Calendar.record(c,"REST",start)

# Advance one bounded activity or wait. All mutations run on the main thread.
# The same calendar, match engine, settlement and training paths are used manually.
static func step(c: Dictionary, advance: Callable) -> String:
	var s := Calendar.state(c)
	var day := int(c["day"])
	var minute := int(s["minute"])
	if minute < Calendar.MORNING or minute >= Calendar.NIGHT:
		var start := Calendar.stamp(c)
		var slept := Calendar.minutes_to_morning(c)
		await advance.call(slept,true,[])
		Calendar.complete_sleep(c,slept)
		Dynamic.activity(c,"SLEEP")
		Calendar.record(c,"SLEEP",start)
		prune(c)
		return "SLEEP"
	var p := plan(c,day)
	var training_index := int(s["training"])
	var faceit_count := _faceit_today(c)
	var kind := ""
	if training_index < p["training"].size() and Attributes.remaining_practice(c) > 0.00001:
		kind = "TRAINING"
	elif faceit_count < int(p["matches"]) and int(s["matches"]) < Calendar.MAX_MATCHES and Accounts.signed_in(c):
		kind = "FACEIT"
	var reserve := Cups.player_reserve(c,day) if minute < Calendar.CUP_TIME else 0
	if reserve>0 and kind.is_empty() and (int(s["energy"])<reserve*Calendar.MATCH_ENERGY or int(s["matches_since_break"])+reserve>Calendar.MAX_STRAIGHT_MATCHES or float(Form.ensure(c)["fatigue"])+12.0*float(maxi(0,reserve-1))>=Calendar.FATIGUE_LIMIT) and minute+Calendar.REST_MINUTES<Calendar.CUP_TIME:
		await _rest(c,advance)
		return "REST"
	if not kind.is_empty():
		var cost := Calendar.TRAIN_ENERGY if kind=="TRAINING" else Calendar.MATCH_ENERGY
		var duration := Calendar.TRAIN_MINUTES if kind=="TRAINING" else Calendar.MATCH_RESERVE
		var reason := Calendar.reason(c,kind)
		var enough := int(s["energy"]) >= cost + reserve * Calendar.MATCH_ENERGY
		var is_match := kind=="FACEIT"
		var fatigue := float(Form.ensure(c)["fatigue"])
		var fatigue_after := fatigue + (15.0 if is_match else 12.0)
		var protects_fixture := reserve==0 or (int(s["matches"])+int(is_match)+reserve<=Calendar.MAX_MATCHES and int(s["matches_since_break"])+int(is_match)+reserve<=Calendar.MAX_STRAIGHT_MATCHES and fatigue_after+12.0*float(maxi(0,reserve-1))<Calendar.FATIGUE_LIMIT)
		if reason.is_empty() and enough and protects_fixture:
			var start := Calendar.stamp(c)
			if kind=="TRAINING" and Calendar.begin(c,kind):
				await advance.call(duration,true,[])
				Progress.apply_training(c,str(p["training"][training_index]))
				Calendar.record(c,"TRAINING",start,str(p["training"][training_index]))
				return "TRAINING"
			if kind=="FACEIT":
				var rng := RandomNumberGenerator.new()
				rng.randomize()
				var seed_value := rng.randi()
				var map_name := str(p["map"])
				if map_name=="AUTO":
					map_name = str(Attributes.MAPS[rng.randi_range(0,Attributes.MAPS.size()-1)])
				var lobby: Dictionary = {}
				var social := Rules.social(c)
				var previous_hour := int(social["queue_hour"])
				social["queue_hour"] = floori(float(minute)/60.0)
				for radius in Rules.search_ranges(c):
					lobby = World.search_shared(c,[],map_name,seed_value,int(radius))
					if lobby.get("ours",[]).size()==5 and lobby.get("theirs",[]).size()==5:
						break
				social["queue_hour"] = previous_hour
				if lobby.get("ours",[]).size()==5 and lobby.get("theirs",[]).size()==5 and Calendar.begin(c,kind):
					World.claim_shared(c,lobby)
					Roles.prepare(lobby,str(c.get("preferred_role","ENTRY")),false,"",map_name)
					var result := Simulator.new().simulate_match(c,map_name,seed_value,lobby)
					var excluded: Array = []
					for side in ["ours","theirs"]:
						for member in lobby[side]:
							if member["id"]!="you":
								excluded.append(str(member["id"]))
					# Same game-time reservation used by the manual calendar. Long
					# overtime is compressed into its reserved 90-minute slot.
					await advance.call(mini(duration,10+2*result["rounds"].size()),true,excluded)
					Progress.apply_faceit_result(c,lobby,result)
					Calendar.record(c,"FACEIT",start,"%s  %d:%d" % [result["map"],result["our_score"],result["enemy_score"]])
					return "FACEIT"
				# No viable lobby: don't charge energy or invent a result.
				await advance.call(mini(30,Calendar.NIGHT-minute),false,[])
				return "WAIT"
		elif Calendar.reason(c,"REST").is_empty() and (not enough or fatigue>=Calendar.FATIGUE_LIMIT or (is_match and int(s["matches_since_break"])>=Calendar.MAX_STRAIGHT_MATCHES) or (reserve>0 and not protects_fixture and (fatigue>0.0 or int(s["matches_since_break"])>0) and int(s["matches"])+int(is_match)+reserve<=Calendar.MAX_MATCHES)):
			await _rest(c,advance)
			return "REST"
		# A scheduled club fixture wins over an optional activity.
		if reserve>0 and minute<Calendar.CUP_TIME:
			await advance.call(Calendar.CUP_TIME-minute,false,[])
			return "WAIT"
	# Empty plan, unavailable account, suspension or exhausted day: idle until
	# bedtime. The ordinary calendar still settles professional fixtures.
	await advance.call(Calendar.NIGHT-minute if kind.is_empty() else mini(60,Calendar.NIGHT-minute),false,[])
	return "WAIT"

static func snapshot(c: Dictionary) -> Dictionary:
	var d := Attributes.ensure(c)
	return {"day":int(c["day"]),"elo":int(c["elo"]),"ovr":Attributes.overall(d),"training":int(d["training_sessions"]),"matches":int(c["matches"]),"wins":int(c["wins"]),"official":int(Contract.state(c)["matches"])}

static func report(c: Dictionary, before: Dictionary, target: int, stopped: bool) -> Dictionary:
	var after := snapshot(c)
	var result := {"days":after["day"]-before["day"],"target":target,"stopped":stopped,"elo":after["elo"]-before["elo"],"ovr":snappedf(float(after["ovr"])-float(before["ovr"]),0.1),"training":after["training"]-before["training"],"matches":after["matches"]-before["matches"],"wins":after["wins"]-before["wins"],"official":after["official"]-before["official"]}
	state(c)["last_run"] = result
	return result
