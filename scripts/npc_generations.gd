extends RefCounted
const Injuries = preload("res://scripts/player_injuries.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")
const Special = preload("res://scripts/special_npc.gd")

const Attributes = preload("res://scripts/player_attributes.gd")
const Roles = preload("res://scripts/role_system.gd")
const Form = preload("res://scripts/player_form.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Market = preload("res://scripts/club_market.gd")
const Schema = preload("res://scripts/save_schema.gd")
const REVIEW_INTERVAL := 28
const MAX_REPLACEMENTS := 12
const FIRST_ID := 1000
const Blueprint = preload("res://scripts/generation_blueprint.gd")

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("npc_generations", {}) if c.get("npc_generations", {}) is Dictionary else {}
	Schema.fill(s, {"next_id": FIRST_ID, "last_review": 0, "retired": {}, "retired_aliases": {}, "retired_count": 0, "newcomers": 0, "elo_removed": 0, "elo_added": 0, "elo_recycled": 0, "news": [], "schema": 1})
	if int(s["next_id"]) < FIRST_ID:
		s["next_id"] = FIRST_ID
	c["npc_generations"] = s
	return s

static func retired(c: Dictionary, id: String) -> bool:
	var s: Dictionary = c.get("npc_generations", {})
	return s.get("retired", {}).has(Accounts.owner_id(id))

static func archived(c: Dictionary, id: String) -> Dictionary:
	var s: Dictionary = c.get("npc_generations", {})
	return s.get("retired", {}).get(id, {})

static func ledger_adjustment(c: Dictionary) -> int:
	var s: Dictionary = c.get("npc_generations", {})
	return int(s.get("elo_removed", 0)) - int(s.get("elo_added", 0)) - int(s.get("elo_recycled", 0))

# Return retired rating to active competition gradually, only through earned wins.
# Never create more rating than the net amount removed by generation turnover.
static func recycle_win(c: Dictionary, deltas: Dictionary, winners: Array) -> void:
	var s := state(c)
	var available := maxi(0, ledger_adjustment(c))
	for p in winners:
		if available <= 0: break
		var id := str(p["id"])
		if Accounts.owner_id(id) != id or int(deltas.get(id,0)) <= 0: continue
		deltas[id] = int(deltas[id]) + 1
		s["elo_recycled"] = int(s["elo_recycled"]) + 1
		available -= 1

static func retirement_probability(age: int, professional: bool, skill: float) -> float:
	var minimum := 33 if professional else 28
	if age < minimum:
		return 0.0
	if age >= 45:
		return 1.0
	var chance := 0.008 + float(age - minimum) * 0.007
	if age >= 36:
		chance += float(age - 35) * 0.018
	if professional and skill >= 75.0:
		chance *= 0.55
	elif skill < 40.0:
		chance *= 1.35
	return clampf(chance, 0.0, 0.50)

static func _reserved(c: Dictionary, external: Array) -> Dictionary:
	var result := {}
	var client := str(c.get("darknet_service",{}).get("active",{}).get("client",""))
	if not client.is_empty(): result[client]=true
	var helper:=str(c.get("darknet_service",{}).get("active",{}).get("helper",""))
	if not helper.is_empty(): result[helper]=true
	for owner in c.get("darknet_service",{}).get("posted_clients",{}): result[str(owner)]=true
	for active in c.get("darknet_service",{}).get("npc_active",{}).values():
		result[str(active["executor"])]=true
		result[str(active["client"])]=true
		var partner:=str(active.get("helper",""))
		if not partner.is_empty(): result[partner]=true
	for id in external:
		result[Accounts.owner_id(str(id))] = true
	# Do not retire a person in an active DM session, human match or duel.
	var dm: Dictionary = c.get("cybershoke",{})
	for id in dm.get("ids",{}):
		if str(id)!="you": result[Accounts.owner_id(str(id))] = true
	var human: Dictionary = c.get("shared_faceit_queue",{}).get("human",{})
	for id in human.get("ids",[])+human.get("party",[]):
		result[Accounts.owner_id(str(id))] = true
	var now := (int(c.get("day",1))-1)*1440+int(c.get("calendar",{}).get("minute",0))
	for person in c.get("faceit_players",[]):
		if int(person.get("npc_activity",{}).get("aim_until",-1))>now:
			result[str(person["id"])] = true
	var cup: Dictionary = c.get("aim_hub", {}).get("cup", {})
	if cup.get("status", "") == "ACTIVE":
		for id in cup.get("remaining", []):
			result[Accounts.owner_id(str(id))] = true
	# Preserve existing player-run amateur lineups until that legacy feature is
	# replaced by joining NPC mixes. Do not silently break their roster.
	var pro: Dictionary = c.get("pro_career", {})
	if pro.get("contract", {}).is_empty() and not bool(pro.get("amateur",{}).get("recruitment_v1",false)):
		for id in pro.get("amateur", {}).get("roster", []):
			result[Accounts.owner_id(str(id))] = true
	return result

static func _unique_id(c: Dictionary) -> String:
	var s := state(c)
	var taken := {}
	for p in c.get("faceit_players", []):
		taken[str(p["id"])] = true
	var id := "npc_%04d" % int(s["next_id"])
	while taken.has(id) or s["retired"].has(id):
		s["next_id"] = int(s["next_id"]) + 1
		id = "npc_%04d" % int(s["next_id"])
	s["next_id"] = int(s["next_id"]) + 1
	return id

# Bind once to this career's unique prehistory seed. Legacy saves get their
# own persisted random seed without changing any existing player's identity.
static func _birth_seed(c: Dictionary,s: Dictionary) -> String:
	var seed := str(s.get("birth_seed_v2",""))
	if not seed.is_empty(): return seed
	seed=str(c.get("world_prehistory",{}).get("generation_seed",""))
	if seed.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		seed=str(rng.seed)
	s["birth_seed_v2"]=seed
	return seed

static func newcomer(c: Dictionary, slot: int, day: int) -> Dictionary:
	var id := _unique_id(c)
	var s := state(c)
	var serial := maxi(int(s.get("birth_serial_v2",0)),int(s["newcomers"]))
	var spec := Blueprint.make(_birth_seed(c,s),serial)
	s["birth_serial_v2"]=serial+1
	var age := int(spec["age"])
	var birth := day - ceili(float(age) * Attributes.YEAR_DAYS) - int(spec["birthday_offset"])
	# Same initial account rating as the human; real wins/losses earn all changes.
	var elo := Accounts.START_ELO
	var name := str(spec["name"])
	if not Accounts.valid_name(c,name):
		var stem := name.left(9)
		var suffix := id.trim_prefix("npc_")
		name=stem+suffix
		var attempt := 0
		while not Accounts.valid_name(c,name):
			attempt+=1
			name=stem.left(6)+suffix+"_"+str(attempt)
	var p := {"id":id,"name":name,"country":"EU","elo":elo,"skill":float(spec["start"]),"matches":0,"history":[],"population_slot":slot,"debut_day":day,"day":day,"career_life":{"birth_day":birth},"generation_v2":spec,"preferred_role":str(spec["role"]),"npc_category":"FACEIT","elo_calibrated_v2":true}
	var development := Attributes.ensure(p)
	Attributes.sync_age(p,day,false)
	Roles.init_profile(p)
	Form.ensure(p)
	p.erase("day")
	p["career_life"]={"birth_day":int(development["birth_day"]),"talent":Attributes.talent_rate(development),"form":0.0,"club":"","mix":"","relations":{},"training":0,"pro_maps":0,"pro_wins":0,"pro_rating_sum":0.0,"peak_elo":elo,"events":[],"joined":day,"offer":{},"released_day":0}
	return p

static func _news(c: Dictionary, p: Dictionary, day: int, text: String, kind: String) -> void:
	var event := {"day": day, "id": p["id"], "name": p["name"], "text": text, "kind": kind}
	var s := state(c)
	s["news"].push_front(event)
	while s["news"].size() > 100:
		s["news"].pop_back()
	var life: Dictionary = c.get("living_world", {})
	if life.get("events", []) is Array and life.has("events"):
		life["events"].push_front(event.duplicate())
		while life["events"].size() > 80:
			life["events"].pop_back()
	p["career_life"]["events"].push_front(event.duplicate())
	while p["career_life"]["events"].size() > 12:
		p["career_life"]["events"].pop_back()

# One atomic replacement between completed matches. No identity is ever reused.
static func replace(c: Dictionary, slot: int, day: int) -> bool:
	var players: Array = c.get("faceit_players", [])
	if slot < 0 or slot >= players.size():
		return false
	var p: Dictionary = players[slot]
	var id := str(p["id"])
	var s := state(c)
	if s["retired"].has(id):
		return false
	var former_club := str(p["career_life"].get("club", ""))
	if not Market.replace_retiree(c, id, day):
		return false
	# Dissolve a five-person NPC mix instead of leaving a dangling roster.
	var life: Dictionary = c["living_world"]
	var mix_id := str(p["career_life"].get("mix", ""))
	if life["mixes"].has(mix_id):
		var members: Array = life["mixes"][mix_id]["roster"]
		for member in players:
			if member["id"] in members:
				member["career_life"]["mix"] = ""
		life["mixes"].erase(mix_id)
		life["disbanded"] = int(life["disbanded"]) + 1
	p["career_life"]["club"] = ""
	p["career_life"]["mix"] = ""
	p["career_life"]["offer"] = {}
	p["career_life"]["peak_elo"] = maxi(int(p["career_life"]["peak_elo"]), int(p["elo"]))
	p["retired_day"] = day
	Chronicle.observe(p,day,true)
	p["last_club"] = former_club
	var injury := Injuries.episode(Injuries.condition(p))
	var medical := not injury.is_empty() and bool(injury.get("career_ending",false)) and int(injury["severity"]) == 3
	_news(c,p,day,("%s завершил карьеру после тяжёлой травмы." if medical else "%s завершил карьеру.") % p["name"],"RETIREMENT")
	s["retired"][id] = p.duplicate(true)
	s["retired_count"] = int(s["retired_count"]) + 1
	s["elo_removed"] = int(s["elo_removed"]) + (0 if bool(p.get("faceit_no_account",false)) else int(p["elo"]))
	var accounts := Accounts.state(c)
	for alias_id in accounts["npc"].keys():
		var alias: Dictionary = accounts["npc"][alias_id]
		if alias["owner"] != id:
			continue
		s["retired_aliases"][alias_id] = alias.duplicate(true)
		s["elo_removed"] = int(s["elo_removed"]) + int(alias["elo"])
		accounts["npc"].erase(alias_id)
	var fresh := newcomer(c, slot, day)
	Chronicle.observe(fresh,day,true)
	players[slot] = fresh
	s["newcomers"] = int(s["newcomers"]) + 1
	s["elo_added"] = int(s["elo_added"]) + int(fresh["elo"])
	_news(c, fresh, day, "%s зарегистрировался на FACEIT." % fresh["name"], "DEBUT")
	return true

static func review(c: Dictionary, day: int, excluded: Array = []) -> int:
	var s := state(c)
	if day % REVIEW_INTERVAL != 0 or day <= int(s["last_review"]):
		return 0
	s["last_review"] = day
	var reserved := _reserved(c, excluded)
	var players: Array = c.get("faceit_players", [])
	var candidates: Array = []
	for i in range(players.size()):
		var p: Dictionary = players[i]
		var id := str(p["id"])
		if reserved.has(id):
			continue
		# Keep the authored three-year storyline reachable; normal retirement resumes afterwards.
		if Special.is_identity(id) and Special.arc_elapsed(p,day)<=Special.ARC_DAYS:
			continue
		var age := int(Attributes.ensure(p)["age"])
		var professional := not str(p["career_life"].get("club", "")).is_empty()
		var chance := retirement_probability(age, professional, float(p["skill"]))
		if str(p.get("npc_category",""))=="ATHLETE" and age<55: chance=0.0
		var injury := Injuries.episode(Injuries.condition(p))
		if not injury.is_empty() and bool(injury.get("career_ending",false)) and int(injury["severity"]) == 3 and day >= int(injury["start"])+28 and day < int(injury["end"]):
			candidates.append({"slot":i,"age":100+age})
			continue
		if chance <= 0.0:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%s/retire/%d" % [id, day]).hash()
		if rng.randf() < chance:
			candidates.append({"slot": i, "age": age})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["age"]) > int(b["age"]) if a["age"] != b["age"] else int(a["slot"]) < int(b["slot"]))
	var count := 0
	for candidate in candidates:
		if count >= MAX_REPLACEMENTS:
			break
		if replace(c, int(candidate["slot"]), day):
			count += 1
	return count
