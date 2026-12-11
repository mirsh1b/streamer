extends RefCounted
const MatchIdentity = preload("res://scripts/identity_match_session.gd")
const RankedPolicy = preload("res://scripts/ranked_search_policy.gd")
const CSMeta = preload("res://scripts/cs_meta.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")
const NPCParties = preload("res://scripts/npc_parties.gd")
const LFG = preload("res://scripts/underground_lfg.gd")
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
# The new-world Thread owns its career and can join independent pool tasks.
# Never enable this for an arbitrary pool worker (nested waits may deadlock).
var dedicated_coordinator := false
var round_worker_limit := 0
var simulators: Dictionary = {}

# Only independent, already initialized engines enter the worker pool. No
# scene, career, shared queue or persisted room is touched by these tasks.
# Join synchronously before publishing/settling, so UI cannot read live engines
# while they are being mutated. Settlement always keeps original room order.
# Small whole ticks retain the proven serial threshold. For larger ticks,
# distribute rooms evenly over batches, avoiding an undersized serial tail.
# Scale the target batch with the CPU budget (bounded by existing LIVE room
# capacity). Duplicate IDs may alias a Simulator, so they remain serial.
static func _round_group_plan(games: Array,workers: int) -> Array[int]:
	var count:=games.size()
	var groups: Array[int]=[]
	if count==0: return groups
	var seen: Dictionary={}
	var serial:=workers<=1 or count<MIN_PARALLEL_ROOMS
	if not serial:
		for game in games:
			var id:=str(game["id"])
			if seen.has(id):
				serial=true
				break
			seen[id]=true
	if serial:
		groups.resize(count)
		groups.fill(1)
		return groups
	var target:=clampi(maxi(ROUND_GROUP_SIZE,workers*2),ROUND_GROUP_SIZE,CLOCK_ROOM_LIMIT)
	var batches:=mini(ceili(float(count)/float(target)),maxi(1,floori(float(count)/float(MIN_PARALLEL_ROOMS))))
	var base:=floori(float(count)/float(batches))
	var extra:=count%batches
	for i in range(batches): groups.append(base+int(i<extra))
	return groups

# Compatibility for diagnostics that only ask about the first group.
static func _round_group_size(games: Array,workers: int) -> int:
	var plan:=_round_group_plan(games,workers)
	return 1 if plan.is_empty() else plan[0]

func _play_round_group(engines: Array, workers: int) -> void:
	if workers>1 and engines.size()>=MIN_PARALLEL_ROOMS and (dedicated_coordinator or OS.get_thread_caller_id()==OS.get_main_thread_id()):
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
	# Legacy entries named people, not the account originally selected.
	# Preserve the original primary account UID only; never guess aliases
	# or subscribe to whichever replacement account that person now uses.
	if not bool(s.get("following_uid_v1",false)):
		var migrated: Array=[]
		var legacy: Array=s["following"] if s["following"] is Array else []
		for raw in legacy:
			if not raw is String or not raw.begins_with("npc_") or raw.begins_with("npc_alt_"): continue
			var uid := "faceit_primary_"+str(raw)
			if not uid in migrated: migrated.append(uid)
		s["following_legacy_people"]=legacy.duplicate()
		s["following"]=migrated
		s["following_uid_v1"]=true
	if not s["following"] is Array: s["following"]=[]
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
		var profile := Accounts.background_profile(career,p,day,aliases,at) if clock_driven or contracts.has(owner) or career.get("darknet_service",{}).get("npc_helpers",{}).has(owner) else Accounts.primary_profile(p)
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
	# Do not let background rooms repeatedly take all the compatible arrivals
	# before an older registered search can poll them. Other candidates may
	# still play; nothing is added to the queue and no NPC is taken offline.
	var held := World.waiting_search_owners(career,candidates,by_id,day,at)
	if not held.is_empty():
		# Protect the entire registered duo if an older human search holds one.
		for row in LFG.locked(career).values():
			if row["members"].any(func(id): return held.has(id)):
				for id in row["members"]: held[id]=true
		candidates = candidates.filter(func(p: Dictionary) -> bool: return not held.has(Accounts.owner_id(str(p["id"]))))
		rare = rare.filter(func(p: Dictionary) -> bool: return not held.has(Accounts.owner_id(str(p["id"]))))
		duo_loans = duo_loans.filter(func(p: Dictionary) -> bool: return not held.has(Accounts.owner_id(str(p["id"]))))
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
		# candidates starts in descending Elo order. All later operations only
		# filter it or work on separate pool copies, so preserve that order
		# instead of sorting the full roster again for every spawned room.
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d/%d/%d" % [day, hour, int(s["serial"])]).hash()
		# Rotate across the rating ladder; every fourth lobby highlights elite Elo.
		var locked:=LFG.locked(career)
		var ready: Dictionary={}
		for group in LFG.ready_groups(career,candidates):
			for p in group: ready[str(p["id"])]=group
		var anchors:=candidates.filter(func(p): return not locked.has(Accounts.owner_id(str(p["id"]))) or ready.has(str(p["id"])))
		if anchors.is_empty(): break
		var anchor := rng.randi_range(0,anchors.size()-1)
		if int(s["serial"]) % 4 == 0:
			anchor = rng.randi_range(0,mini(60,anchors.size()-1))
		var urgent: Array = anchors.filter(func(p: Dictionary) -> bool: return eager_ids.has(str(p["id"])))
		var chosen: Dictionary = anchors[anchor]
		# Prefer long-waiting players from the same rating neighbourhood.
		var anchor_elo := int(chosen["elo"])
		var anchor_radius := Rules.base_search_radius(float(anchor_elo))
		var waiting_entries := Queue.entries_of(career)
		var chosen_wait := Queue.waiting_in(waiting_entries,str(chosen["id"]),absolute)
		for person in anchors:
			if absi(int(person["elo"])-anchor_elo)>anchor_radius: continue
			var wait := Queue.waiting_in(waiting_entries,str(person["id"]),absolute)
			if wait>chosen_wait:
				chosen = person
				chosen_wait = wait
		if not urgent.is_empty() and rng.randf()<0.45:
			chosen = urgent[rng.randi_range(0,urgent.size()-1)]
		var paid_pair:=DarknetDuo.pair(duo_loans+candidates) if not duo_loans.is_empty() else []
		if not paid_pair.is_empty(): chosen=paid_pair[0]
		var fixed: Array = ready.get(str(chosen["id"]),[chosen]).duplicate() if paid_pair.is_empty() else paid_pair.duplicate()
		var center := World.average(fixed)
		var candidates_without_party: Array = candidates.filter(func(p: Dictionary) -> bool: return not p in fixed)
		var stage := RankedPolicy.first_viable(candidates_without_party,center,hour,10-fixed.size())
		if stage.is_empty(): break
		var radius := int(stage["radius"])
		var pool: Array = stage["pool"]
		var eligible: Array = rare.filter(func(p: Dictionary) -> bool: return absf(float(p["elo"])-center)<=mini(radius,World.ACCOUNT_BUYER_MAX_GAP))
		var picked: Array = []
		if World.rare_account_buyer_roll(rng) and not eligible.is_empty():
			var special: Dictionary = eligible[rng.randi_range(0,eligible.size()-1)]
			picked.append(special)
			rare.erase(special)
		var assembled := World.assemble_ranked(career,fixed,pool,picked,candidates_without_party,day,at,rng,radius>=400,true)
		if assembled.is_empty(): break
		var ours: Array = []
		var theirs: Array = []
		for selected in assembled["ours"]:
			var p := World.live_snapshot(selected)
			p["potential_account_buyer"] = World.potential_account_buyer(selected)
			ours.append(p)
		for selected in assembled["theirs"]:
			var p := World.live_snapshot(selected)
			p["potential_account_buyer"] = World.potential_account_buyer(selected)
			theirs.append(p)
		var invitation := {"ours":ours,"theirs":theirs,"party_groups":assembled["party_groups"]}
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
		var lobby := {"ours": ours, "theirs": theirs, "our_avg": World.average(ours), "enemy_avg": World.average(theirs), "map": map_name, "party_groups": assembled["party_groups"], "search_range": radius, "search_center": center, "wide": radius>=400}
		var seed_value := absi(("%s:%s" % [career.get("world_seed",career.get("player_name", "")), id]).hash()) % 2147483647
		# Freeze the start-of-match roster. The assembled player arrays can
		# otherwise alias live career profiles and drift while the world advances,
		# causing a saved room to replay from different inputs.
		var frozen_lobby: Dictionary = lobby.duplicate(true)
		if clock_driven:
			frozen_lobby["auto_role_seed"] = seed_value
		frozen_lobby["match_start"] = absolute
		frozen_lobby["warmup_policy"] = Simulator.RoundV4.WARMUP_POLICY
		frozen_lobby["round_balance_model"] = Simulator.ROUND_BALANCE_VERSION
		frozen_lobby["rating_model_version"] = Simulator.RatingV2.CURRENT
		frozen_lobby["overtime_rules_version"] = Simulator.ScoreRules.CURRENT
		frozen_lobby["ranked_grief_v1"] = true
		frozen_lobby["grief_day"] = day
		MatchIdentity.freeze(career,frozen_lobby,frozen_lobby["ours"],frozen_lobby["theirs"])
		Accounts.freeze_alt_motives(career,frozen_lobby,day,[frozen_lobby["ours"],frozen_lobby["theirs"]])
		Chemistry.freeze(career,frozen_lobby,day)
		CSMeta.freeze(frozen_lobby,day)
		active.append({
			"id": id,
			"seed": seed_value,
			"rounds": 0,
			"lobby": frozen_lobby,
			# start_match consumes career inputs that are not fully represented by the
			# frozen lobby (condition, development, role history and controller state).
			# Persist a minimal immutable snapshot so a JSON-restored LIVE match replays
			# with the exact same inputs instead of silently falling back to {}.
			"career_input": _career_input_snapshot(career, day),
			"finished": false
		})
		active.back()["started_at"] = absolute
		var followed := PackedStringArray()
		var followed_accounts: Array = s["following"]
		for member in ours+theirs:
			var uid := match_follow_uid(lobby,str(member["id"]))
			if not uid.is_empty() and uid in followed_accounts:
				followed.append(str(member["name"]))
		if not followed.is_empty():
			s["follow_news"].push_front({"id":id,"day":day,"name":", ".join(followed),"map":map_name})
			while s["follow_news"].size()>30:
				s["follow_news"].pop_back()
		started += 1


# Shared constructor for ordinary viewing and private replay jobs. It owns
# its engine and never writes to the live cache or persisted room.
static func _career_input_snapshot(career: Dictionary, fallback_day: int) -> Dictionary:
	var snapshot := {
		"player_name": str(career.get("player_name", "ROOKIE")),
		"elo": int(career.get("elo", 650)),
		"skill": float(career.get("skill", 34.0)),
		"day": int(career.get("day", fallback_day)),
		"matches": int(career.get("matches", 0)),
		"preferred_role": str(career.get("preferred_role", "ENTRY"))
	}
	for key in ["calendar", "development", "condition", "role_skills", "role_matches", "dynamic_career", "ranked_psychology"]:
		var value: Variant = career.get(key, {})
		snapshot[key] = value.duplicate(true) if value is Dictionary else {}
	return snapshot

static func _restore_engine(game: Dictionary) -> Simulator:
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
	var career_input: Dictionary = {}
	var saved_career_input: Variant = game.get("career_input", {})
	if saved_career_input is Dictionary:
		career_input = saved_career_input.duplicate(true)
	match_engine.start_match(career_input, str(frozen["map"]), int(game["seed"]), frozen)
	for i in range(int(game["rounds"])):
		if match_engine.finished:
			break
		match_engine.play_round()
	return match_engine

func engine(game: Dictionary) -> Simulator:
	var id:=str(game["id"])
	if not simulators.has(id): simulators[id]=_restore_engine(game)
	return simulators[id]

# Restore only missing engines. Tasks use immutable room inputs while the
# coordinator is synchronously joined, then publish in original room order.
# Never schedule a duplicate room ID or enter the pool from a pool worker.
func _prepare_round_group(games: Array,offset: int,last: int,workers: int) -> Array:
	var missing: Array=[]
	var seen: Dictionary={}
	for i in range(offset,last):
		var game: Dictionary=games[i]
		var id:=str(game["id"])
		if seen.has(id): return []
		seen[id]=true
		if not simulators.has(id): missing.append(game)
	if workers>1 and missing.size()>=2 and (dedicated_coordinator or OS.get_thread_caller_id()==OS.get_main_thread_id()):
		Simulator.RoleSystem.warm_cache()
		var restored: Array=[]
		restored.resize(missing.size())
		var lock:=Mutex.new()
		var replay:=func(i: int):
			var sim:=_restore_engine(missing[i])
			lock.lock()
			restored[i]=sim
			lock.unlock()
		var task:=WorkerThreadPool.add_group_task(replay,missing.size(),mini(workers,missing.size()),true,"Restore independent LIVE matches")
		WorkerThreadPool.wait_for_group_task_completion(task)
		for i in range(missing.size()):
			if restored[i] is Simulator: simulators[str(missing[i]["id"])]=restored[i]
	var engines: Array=[]
	for i in range(offset,last): engines.append(engine(games[i]))
	return engines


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
		var workers := RoundBatch.worker_budget(OS.get_processor_count(),round_games.size(),int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)),round_worker_limit) if parallel_rounds and (dedicated_coordinator or OS.get_thread_caller_id()==OS.get_main_thread_id()) else 1
		var group_plan := _round_group_plan(round_games,workers)
		# Reuse the lazy roster index between synchronous groups. Discard it
		# before every yield, where the UI/controller could replace roster rows.
		var settlement_index: Dictionary = {}
		var cursor:=0
		for group_size in group_plan:
			var offset:=cursor
			cursor+=group_size
			if tree != null and Time.get_ticks_usec()-slice_started >= 8000:
				settlement_index.clear()
				await tree.process_frame
				slice_started = Time.get_ticks_usec()
			var last := cursor
			var engines: Array = []
			if workers>1 and last-offset>=MIN_PARALLEL_ROOMS:
				engines=_prepare_round_group(round_games,offset,last,workers)
				if not engines.is_empty(): _play_round_group(engines,workers)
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
					if settlement_index.is_empty():
						for person in career["faceit_players"]:
							settlement_index[person["id"]]=person
					if not World.settle_live(career,match_engine.result,played_day,end_minute,settlement_index,int(game.get("started_at",Activity.LifeTime.NONE))):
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


# Frozen account UID, never the operator or current slot owner. Old
# rooms without an authenticated snapshot remain watchable but cannot
# manufacture a cross-account subscription.
static func match_follow_uid(lobby: Dictionary,id: String) -> String:
	if id=="you" or id.is_empty(): return ""
	var stamps: Variant=lobby.get("_identity_at_start")
	if not stamps is Dictionary: return ""
	var row: Variant=stamps.get(id)
	if not row is Dictionary or row.get("slot")!=id or not row.get("account_uid") is String: return ""
	var uid: String=row["account_uid"]
	if uid.is_empty() or uid!=uid.strip_edges(): return ""
	return uid

static func current_follow_uid(career: Dictionary,id: String) -> String:
	if id=="you" or id.is_empty(): return ""
	var profile := World.profile(career,id)
	if profile.is_empty() or profile.has("retired_day"): return ""
	var stamp := MatchIdentity.capture(career,profile)
	return str(stamp.get("account_uid",""))

func is_following(career: Dictionary,id: String,lobby: Dictionary={}) -> bool:
	var uid := current_follow_uid(career,id) if lobby.is_empty() else match_follow_uid(lobby,id)
	return not uid.is_empty() and uid in state(career)["following"]

func toggle_follow(career: Dictionary,id: String,lobby: Dictionary={}) -> void:
	var uid := current_follow_uid(career,id) if lobby.is_empty() else match_follow_uid(lobby,id)
	if uid.is_empty(): return
	var followed: Array=state(career)["following"]
	if uid in followed:
		followed.erase(uid)
	elif followed.size()<40:
		followed.append(uid)

func feed(career: Dictionary, filter: String) -> Array:
	if filter=="RECENT":
		return state(career)["recent"].duplicate()
	var games := all_games(career)
	if filter=="ALL":
		return games.slice(0,LIMIT)
	var rows: Array = []
	var followed: Array = state(career)["following"] if filter=="FOLLOWING" else []
	# Preserve the order produced by all_games(). For read-only filters,
	# nothing past the last visible match can affect the feed.
	for game in games:
		var lobby: Dictionary = game["lobby"]
		var include := false
		match filter:
			"TOP ELO":
				include = (float(lobby["our_avg"])+float(lobby["enemy_avg"]))/2.0>=2500.0
			"PROFESSIONALS","FOLLOWING":
				for side in ["ours","theirs"]:
					for p in lobby[side]:
						var id := str(p["id"])
						var uid := match_follow_uid(lobby,id)
						if uid.is_empty(): continue
						if filter=="FOLLOWING":
							include=uid in followed
						else:
							# Frozen public recognition, not the operator's private club.
							var chat: Variant=lobby.get("_faceit_chat_v1",{}).get(id,{})
							include=chat is Dictionary and bool(chat.get("pro",false)) and bool(chat.get("public_pro",false))
						if include: break
					if include: break
			"FRIENDS":
				# is_friend resolves due social requests as well as reading them.
				# Retain its complete original traversal and side effects.
				for p in lobby["ours"]+lobby["theirs"]:
					var id := str(p["id"])
					var friend := Rules.is_friend(career,id)
					var uid := match_follow_uid(lobby,id)
					if friend and not uid.is_empty() and current_follow_uid(career,id)==uid: include=true
		if include and rows.size()<LIMIT: rows.append(game)
		if filter!="FRIENDS" and rows.size()>=LIMIT: break
	return rows


func find_game(career: Dictionary, id: String) -> Dictionary:
	var s := state(career)
	for game in s["active"] + s["recent"]:
		if str(game["id"]) == id:
			return game
	return {}
