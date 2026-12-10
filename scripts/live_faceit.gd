extends RefCounted
const CSMeta = preload("res://scripts/cs_meta.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")
const NPCParties = preload("res://scripts/npc_parties.gd")
const DarknetDuo = preload("res://scripts/darknet_duo.gd")
const DarknetWork = preload("res://scripts/darknet_work_history.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")

const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Simulator = preload("res://scripts/match_simulator.gd")
const LIMIT := 8
const CLOCK_ROOM_LIMIT := 24
const RECENT_LIMIT := 20
const SPAWN_INTERVAL := 15
const ROUND_MINUTES := Simulator.ScoreRules.ROUND_MINUTES
const RoundBatch = preload("res://scripts/npc_match_batch.gd")
const ROUND_GROUP_SIZE := 12
const MIN_PARALLEL_ROOMS := 8
var parallel_rounds := true
var round_worker_limit := 0
var simulators: Dictionary = {}

# Only independent, already initialized engines enter the worker pool. No
# scene, career, shared queue or persisted room is touched by these tasks.
# Join synchronously before publishing/settling, so UI cannot read live engines
# while they are being mutated. Settlement always keeps original room order.
# Retain the proven group size/threshold. A malformed restored snapshot may
# contain duplicate room IDs, which alias a Simulator. Fall back to the exact
# serial path rather than advancing one engine on two workers.
static func _round_group_size(games: Array, workers: int) -> int:
	if workers<=1 or games.size()<MIN_PARALLEL_ROOMS: return 1
	var seen := {}
	for game in games:
		var id := str(game["id"])
		if seen.has(id): return 1
		seen[id]=true
	return ROUND_GROUP_SIZE

func _play_round_group(engines: Array, workers: int) -> void:
	if workers>1 and engines.size()>=MIN_PARALLEL_ROOMS:
		var play := func(i: int):
			var sim: Simulator = engines[i]
			if not sim.finished: sim.play_round()
		var task := WorkerThreadPool.add_group_task(play,engines.size(),mini(workers,engines.size()),true,"LIVE independent rounds")
		WorkerThreadPool.wait_for_group_task_completion(task)
	else:
		for sim in engines:
			if not sim.finished: sim.play_round()



func state(career: Dictionary) -> Dictionary:
	var s: Dictionary = career.get("live_faceit", {}) if career.get("live_faceit", {}) is Dictionary else {}
	Schema.fill(s, {"active": [], "recent": [], "serial": 0, "carry": 0, "last_spawn": -1, "daily_completed": {}, "completed_maps": 0, "completed_rounds": 0, "following": [], "follow_news": []})
	s["carry"] = clampi(int(s["carry"]),0,ROUND_MINUTES-1)
	career["live_faceit"] = s
	return s


# Continuous population, with a much smaller overnight queue.
static func concurrency_target(hour: int) -> int:
	if hour<3:
		return 3
	if hour<6:
		return 1
	if hour<10:
		return 2
	if hour<16:
		return 3
	if hour<18:
		return 5
	if hour<23:
		return LIMIT
	return 4

# After population migration, abandon only unfinished rooms whose participants
# no longer exist. Keep their snapshots for diagnostics; never award partial Elo.
func reconcile_restored_rooms(career: Dictionary) -> void:
	var s := state(career)
	var ids := {}
	for p in career.get("faceit_players",[]):
		ids[str(p["id"])] = true
	var valid: Array = []
	var abandoned: Array = Schema.dictionary_rows(s.get("recovery_rooms",[]))
	for game in Schema.dictionary_rows(s["active"]):
		var complete := Schema.valid_live_game(game)
		if complete:
			for p in game["lobby"]["ours"]+game["lobby"]["theirs"]:
				var identity := str(p["id"])
				if not ids.has(Accounts.owner_id(identity)) or (identity.begins_with("npc_alt_") and Accounts.alias_record(career,identity).is_empty()):
					complete = false
					break
		if complete:
			valid.append(game)
		else:
			abandoned.append(game)
			simulators.erase(str(game.get("id","")))
	s["active"] = valid
	s["recovery_rooms"] = abandoned.slice(maxi(0,abandoned.size()-20))
	var daily: Dictionary = s["daily_completed"]
	for key in daily.keys():
		if not daily[key] is Dictionary:
			daily.erase(key)
			continue
		var row: Dictionary = daily[key]
		Schema.fill(row,{"maps":0,"rounds":0})
		row["maps"] = maxi(0,int(row["maps"]))
		row["rounds"] = maxi(0,int(row["rounds"]))

func ensure(career: Dictionary, day: int, hour: int, excluded: Array = [], minute: int = -1, tree: SceneTree = null) -> void:
	var s := state(career)
	var active: Array = s["active"]
	var at := hour*60 if minute < 0 else minute
	var absolute := (day-1)*1440+at
	# Update arrivals even when all live slots are occupied.
	if career.get("faceit_players",[]).size()!=World.POPULATION: World.ensure_world(career)
	var live_ids := World.live_ids(career)
	if tree != null:
		await Queue.refresh(career,day,at,live_ids,excluded,tree)
	else:
		Queue.refresh(career,day,at,live_ids,excluded)
	var clock_driven := bool(career.get("clock_faceit_v2",false))
	var room_limit := CLOCK_ROOM_LIMIT if clock_driven else LIMIT
	if Activity.weekend(day): room_limit = room_limit*2
	var target := room_limit
	if int(s["last_spawn"])>absolute:
		s["last_spawn"] = -1
	if active.size() >= target or (int(s["last_spawn"]) >= 0 and absolute-int(s["last_spawn"]) < SPAWN_INTERVAL):
		return
	s["last_spawn"] = absolute
	var busy := {}
	for id in live_ids:
		busy[id] = true
	var excluded_owners := {}
	for id in excluded+Queue.reserved(career):
		excluded_owners[Accounts.owner_id(str(id))] = true
	var candidates: Array = []
	var rare: Array = []
	var contracts: Dictionary=career.get("darknet_service",{}).get("npc_active",{})
	var contract_helpers: Dictionary=career.get("darknet_service",{}).get("npc_helpers",{})
	var aliases := Accounts.aliases_by_owner(career) if clock_driven or not contracts.is_empty() else {}
	var by_id := {}
	var duo_loans: Array=[]
	for p in career["faceit_players"]: by_id[str(p["id"])] = p
	for owner in Queue.entries_of(career):
		if busy.has(owner) or excluded_owners.has(owner): continue
		var p: Dictionary = by_id.get(owner,{})
		if p.is_empty() or Moderation.banned(career,str(owner),day) or not Activity.can_play(career,p,day,at): continue
		var profile := Accounts.background_profile(career,p,day,aliases) if clock_driven or contracts.has(owner) or career.get("darknet_service",{}).get("npc_helpers",{}).has(owner) else Accounts.primary_profile(p)
		if profile.is_empty() or Moderation.banned(career,str(profile["id"]),day): continue
		if DarknetDuo.loan(profile):
			duo_loans.append(profile)
			continue
		var lead:=str(contract_helpers.get(owner,""))
		if not lead.is_empty():
			var contract: Dictionary=contracts.get(lead,{})
			var lead_person: Dictionary=by_id.get(lead,{})
			if not lead_person.is_empty() and not busy.has(lead) and not excluded_owners.has(lead) and not Moderation.banned(career,lead,day) and Activity.can_play(career,lead_person,day,at):
				if DarknetDuo.wait_for_partner(contract.get("work_shift",{}),day,at,Queue.waiting(career,str(owner),absolute),Queue.queued(career,lead)):
					DarknetWork.observe(contract,str(owner),absolute,"WAIT_FOR_PARTNER","duo")
					continue
		if World.potential_account_buyer(profile) and not contract_helpers.has(owner):
			rare.append(profile)
		else:
			candidates.append(profile)
	target = mini(room_limit,active.size()+floori(float(candidates.size()+DarknetDuo.ready_loan_count(duo_loans,candidates))/10.0))
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["elo"]) > int(b["elo"]))
	# The daily urgency classification is deterministic within this spawn batch.
	var eager_ids := {}
	for candidate in candidates:
		if Activity.day_type(candidate,day) in ["DAY LEAVE","MARATHON","LATE NIGHT"]:
			eager_ids[str(candidate["id"])] = true
	var started := 0
	var attempts := 0
	var spawn_limit := 4 if clock_driven else 2
	if Activity.weekend(day): spawn_limit *= 2
	while active.size() < target and candidates.size() >= 9 and started < spawn_limit and attempts<spawn_limit+3:
		if candidates.size()==9 and DarknetDuo.ready_loan_count(duo_loans,candidates)==0: break
		attempts += 1
		# Previous iteration sorts by distance; restore rank ordering before choosing an elite anchor.
		candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a["elo"])>int(b["elo"]))
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d/%d/%d" % [day, hour, int(s["serial"])]).hash()
		# Rotate across the rating ladder; every fourth lobby highlights elite Elo.
		var anchor := rng.randi_range(0,candidates.size()-1)
		if int(s["serial"]) % 4 == 0:
			anchor = rng.randi_range(0,mini(60,candidates.size()-1))
		var urgent: Array = candidates.filter(func(p: Dictionary) -> bool: return eager_ids.has(str(p["id"])))
		var chosen: Dictionary = candidates[anchor]
		# Prefer long-waiting players from the same rating neighbourhood.
		var anchor_elo := int(chosen["elo"])
		var anchor_radius := Rules.base_search_radius(float(anchor_elo))
		var chosen_wait := Queue.waiting(career,str(chosen["id"]),absolute)
		for person in candidates:
			if absi(int(person["elo"])-anchor_elo)>anchor_radius: continue
			var wait := Queue.waiting(career,str(person["id"]),absolute)
			if wait>chosen_wait:
				chosen = person
				chosen_wait = wait
		if not urgent.is_empty() and rng.randf()<0.45:
			chosen = urgent[rng.randi_range(0,urgent.size()-1)]
		var paid_pair:=DarknetDuo.pair(duo_loans+candidates) if not duo_loans.is_empty() else []
		if not paid_pair.is_empty(): chosen=paid_pair[0]
		var center := float(chosen["elo"])
		candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return absf(float(a["elo"])-center)<absf(float(b["elo"])-center))
		var global_queue := Rules.night_queue(hour) or rng.randf() < 0.15
		var elite_radius := Rules.base_search_radius(center)
		var wide_queue := global_queue or center >= 2000.0
		var pool: Array = candidates.duplicate() if global_queue else candidates.slice(0,mini(30,candidates.size()))
		if not global_queue and center >= 2000.0:
			var preferred: Array = candidates.filter(func(p: Dictionary) -> bool: return absf(float(p["elo"])-center) <= elite_radius)
			if preferred.size() >= 10:
				pool = preferred
		if not chosen in pool:
			if not paid_pair.is_empty(): pool.append(chosen)
			else: pool[pool.size()-1] = chosen
		if not paid_pair.is_empty() and not paid_pair[1] in pool: pool.append(paid_pair[1])
		var eligible: Array = rare.filter(func(p: Dictionary) -> bool: return absf(float(p["elo"]) - center) <= World.ACCOUNT_BUYER_MAX_GAP)
		var special: Dictionary = {}
		if World.rare_account_buyer_roll(rng) and not eligible.is_empty():
			special = eligible[rng.randi_range(0, eligible.size() - 1)]
			rare.erase(special)
		var npc_group: Array = []
		if not paid_pair.is_empty():
			npc_group=[paid_pair[1]]
			pool.erase(paid_pair[1])
		elif rng.randf()<0.75:
			var social_groups := NPCParties.form(candidates,day,at,career).filter(func(group: Array) -> bool: return not chosen in group)
			npc_group = NPCParties.take(social_groups,pool,3,rng)
		var ours: Array = []
		var theirs: Array = []
		for i in range(10):
			var selected: Dictionary
			if i==0:
				selected = chosen
				pool.erase(chosen)
			elif i<=npc_group.size():
				selected = npc_group[i-1]
			elif i==9 and not special.is_empty():
				selected = special
			else:
				var eager: Array = pool.filter(func(p: Dictionary) -> bool: return eager_ids.has(str(p["id"]))) if i<=2 else []
				if not eager.is_empty() and rng.randf()<0.6:
					selected = eager[rng.randi_range(0,eager.size()-1)]
					pool.erase(selected)
				else:
					selected = pool.pop_at(rng.randi_range(0,pool.size()-1))
			# Do not remove accepted participants until all ten agree.
			# Omit historical rows before copying the lobby snapshot.
			var p := World.live_snapshot(selected)
			p["potential_account_buyer"] = World.potential_account_buyer(selected)
			if i % 2 == 0:
				ours.append(p)
			else:
				theirs.append(p)
		var party_members: Array=NPCParties.ids(paid_pair) if not paid_pair.is_empty() else NPCParties.ids(npc_group)
		if not npc_group.is_empty():
			var balanced := NPCParties.balance(ours+theirs,party_members)
			ours = balanced[0]
			theirs = balanced[1]
		elif wide_queue:
			# Keep broad individual ratings while balancing the two teams.
			var mixed_players := ours + theirs
			mixed_players.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a["elo"]) > int(b["elo"]))
			ours.clear()
			theirs.clear()
			for member in mixed_players:
				if theirs.size() >= 5 or (ours.size() < 5 and World.average(ours)*ours.size() <= World.average(theirs)*theirs.size()):
					ours.append(member)
				else:
					theirs.append(member)
		var invitation := {"ours":ours,"theirs":theirs}
		var rejected := Queue.invite(career,invitation,day,at)
		if not rejected.is_empty():
			candidates = candidates.filter(func(person: Dictionary) -> bool: return Queue.queued(career,str(person["id"])))
			duo_loans = duo_loans.filter(func(person: Dictionary) -> bool: return Queue.queued(career,str(person["id"])))
			continue
		Queue.consume(career,invitation)
		var owners := {}
		for person in ours+theirs:
			var owner := Accounts.owner_id(str(person["id"]))
			owners[owner] = true
			Activity.recover_break(by_id[owner],day,at)
		candidates = candidates.filter(func(person: Dictionary) -> bool: return not owners.has(Accounts.owner_id(str(person["id"]))))
		duo_loans = duo_loans.filter(func(person: Dictionary) -> bool: return not owners.has(Accounts.owner_id(str(person["id"]))))
		s["serial"] = int(s["serial"]) + 1
		var id := str(int(s["serial"]))
		var map_name: String = Rules.MAPS[(int(s["serial"]) - 1) % Rules.MAPS.size()]
		var lobby := {"ours": ours, "theirs": theirs, "our_avg": World.average(ours), "enemy_avg": World.average(theirs), "map": map_name, "party_groups": [] if party_members.is_empty() else [party_members]}
		var seed_value := absi(("%s:%s" % [career.get("player_name", ""), id]).hash()) % 2147483647
		if clock_driven:
			lobby["auto_role_seed"] = seed_value
		lobby["match_start"] = absolute
		lobby["round_balance_model"] = Simulator.ROUND_BALANCE_VERSION
		lobby["rating_model_version"] = Simulator.RatingV2.CURRENT
		lobby["overtime_rules_version"] = Simulator.ScoreRules.CURRENT
		lobby["ranked_grief_v1"]=true
		lobby["grief_day"]=day
		Chemistry.freeze(career,lobby,day)
		CSMeta.freeze(lobby,day)
		active.append({"id": id, "seed": seed_value, "rounds": 0, "lobby": lobby, "finished": false})
		active.back()["started_at"] = absolute
		var followed := PackedStringArray()
		for member in ours+theirs:
			if is_following(career,str(member["id"])):
				followed.append(str(member["name"]))
		if not followed.is_empty():
			s["follow_news"].push_front({"id":id,"day":day,"name":", ".join(followed),"map":map_name})
			while s["follow_news"].size()>30:
				s["follow_news"].pop_back()
		started += 1


func engine(game: Dictionary) -> Simulator:
	var id := str(game["id"])
	if not simulators.has(id):
		var match_engine := Simulator.new()
		var frozen: Dictionary = game["lobby"]
		# Missing versions belong to rooms saved before those rule changes.
		# Never mutate the persisted lobby during deterministic replay.
		if not frozen.has("round_balance_model") or not frozen.has("overtime_rules_version") or not frozen.has("rating_model_version"):
			frozen = frozen.duplicate()
			if not frozen.has("rating_model_version"):
				frozen["rating_model_version"] = Simulator.RatingV2.LEGACY
			if not frozen.has("round_balance_model"):
				frozen["round_balance_model"] = 1
			if not frozen.has("overtime_rules_version"):
				frozen["overtime_rules_version"] = Simulator.ScoreRules.LEGACY
		match_engine.start_match({}, str(frozen["map"]), int(game["seed"]), frozen)
		for i in range(int(game["rounds"])):
			if match_engine.finished:
				break
			match_engine.play_round()
		simulators[id] = match_engine
	return simulators[id]


func match_result(game: Dictionary) -> Dictionary:
	return engine(game).result


func advance(career: Dictionary, start: int, minutes: int, excluded: Array = [], tree: SceneTree = null) -> void:
	var s := state(career)
	var elapsed := 0
	if tree != null:
		await ensure(career, floori(float(start) / 1440.0) + 1, floori(float(start % 1440) / 60.0), excluded,start%1440,tree)
	else:
		ensure(career, floori(float(start) / 1440.0) + 1, floori(float(start % 1440) / 60.0), excluded,start%1440)
	var slice_started := Time.get_ticks_usec()
	while elapsed < maxi(0, minutes):
		var step := mini(minutes - elapsed, ROUND_MINUTES - int(s["carry"]))
		s["carry"] = int(s["carry"]) + step
		elapsed += step
		if int(s["carry"]) < ROUND_MINUTES:
			break
		s["carry"] = 0
		var active: Array = s["active"]
		var recent: Array = s["recent"]
		var round_games := active.duplicate()
		var workers := RoundBatch.worker_budget(OS.get_processor_count(),round_games.size(),int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)),round_worker_limit) if parallel_rounds and OS.get_thread_caller_id()==OS.get_main_thread_id() else 1
		var group_size := _round_group_size(round_games,workers)
		for offset in range(0,round_games.size(),group_size):
			if tree != null and Time.get_ticks_usec()-slice_started >= 8000:
				await tree.process_frame
				slice_started = Time.get_ticks_usec()
			var last := mini(offset+group_size,round_games.size())
			var engines: Array = []
			if workers>1 and last-offset>=MIN_PARALLEL_ROOMS:
				for i in range(offset,last): engines.append(engine(round_games[i]))
				_play_round_group(engines,workers)
			# No room slice or populated engine array is needed on the serial path.
			for index in range(offset,last):
				var game: Dictionary = round_games[index]
				var match_engine: Simulator = engine(game) if engines.is_empty() else engines[index-offset]
				if engines.is_empty() and not match_engine.finished: match_engine.play_round()
				game["rounds"] = match_engine.result["rounds"].size()
				if match_engine.finished:
					var ended := start+elapsed
					var began := int(game.get("started_at",ended-1))
					var played_day := floori(float(began)/1440.0)+1
					var end_minute := ended-(played_day-1)*1440
					if not World.settle_live(career,match_engine.result,played_day,end_minute):
						# Preserve the room for diagnosis rather than count an unapplied result.
						var recovery: Array = Schema.dictionary_rows(s.get("recovery_rooms",[]))
						recovery.append(game)
						s["recovery_rooms"] = recovery.slice(maxi(0,recovery.size()-20))
						active.erase(game)
						simulators.erase(str(game["id"]))
						continue
					_record_completion(s,floori(float(ended)/1440.0)+1,int(game["rounds"]))
					game["ended_at"] = ended
					game["finished"] = true
					active.erase(game)
					recent.push_front(game)
					while recent.size() > RECENT_LIMIT:
						var old: Dictionary = recent.pop_back()
						simulators.erase(str(old["id"]))
		var now := start + elapsed
		if tree != null:
			await ensure(career, floori(float(now) / 1440.0) + 1, floori(float(now % 1440) / 60.0), excluded,now%1440,tree)
		else:
			ensure(career, floori(float(now) / 1440.0) + 1, floori(float(now % 1440) / 60.0), excluded,now%1440)


# Count only actually completed maps, never queued or replayed matches.
func _record_completion(s: Dictionary, day: int, rounds: int) -> void:
	var days: Dictionary = s["daily_completed"]
	var key := str(day)
	var entry: Dictionary = days.get(key,{"maps":0,"rounds":0}) if days.get(key,{}) is Dictionary else {"maps":0,"rounds":0}
	entry["maps"] = int(entry.get("maps",0))+1
	entry["rounds"] = int(entry.get("rounds",0))+rounds
	days[key] = entry
	s["completed_maps"] = int(s["completed_maps"])+1
	s["completed_rounds"] = int(s["completed_rounds"])+rounds
	for old_day in days.keys():
		if str(old_day).is_valid_int() and int(old_day)<day-30:
			days.erase(old_day)

func daily_counts(career: Dictionary, day: int) -> Dictionary:
	var s := state(career)
	var entry = s["daily_completed"].get(str(day),{})
	return entry if entry is Dictionary else {}

func all_games(career: Dictionary) -> Array:
	var games: Array = state(career)["active"].duplicate()
	games.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["lobby"]["our_avg"]) + float(a["lobby"]["enemy_avg"]) > float(b["lobby"]["our_avg"]) + float(b["lobby"]["enemy_avg"]))
	return games

func top_games(career: Dictionary) -> Array:
	return all_games(career).slice(0,LIMIT)


func is_following(career: Dictionary, id: String) -> bool:
	return Accounts.owner_id(id) in state(career)["following"]

func toggle_follow(career: Dictionary, id: String) -> void:
	var owner := Accounts.owner_id(id)
	var p := Accounts.owner(career,owner)
	if p.is_empty() or owner=="you" or p.has("retired_day"):
		return
	var followed: Array = state(career)["following"]
	if owner in followed:
		followed.erase(owner)
	elif followed.size()<40:
		followed.append(owner)

func feed(career: Dictionary, filter: String) -> Array:
	if filter=="RECENT":
		return state(career)["recent"].duplicate()
	var games := all_games(career)
	if filter=="ALL":
		return games.slice(0,LIMIT)
	var rows: Array = []
	for game in games:
		var lobby: Dictionary = game["lobby"]
		var include := filter=="TOP ELO" and (float(lobby["our_avg"])+float(lobby["enemy_avg"]))/2.0>=2500.0
		for p in lobby["ours"]+lobby["theirs"]:
			if filter=="FRIENDS" and Rules.is_friend(career,str(p["id"])):
				include = true
			if filter=="PROFESSIONALS" and not str(p.get("career_life",{}).get("club","")).is_empty():
				include = true
			if filter=="FOLLOWING" and is_following(career,str(p["id"])):
				include = true
		if include:
			rows.append(game)
	return rows.slice(0,LIMIT)


func find_game(career: Dictionary, id: String) -> Dictionary:
	var s := state(career)
	for game in s["active"] + s["recent"]:
		if str(game["id"]) == id:
			return game
	return {}
