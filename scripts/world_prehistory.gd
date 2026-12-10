extends RefCounted
const Special = preload("res://scripts/special_npc.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")

const Batch = preload("res://scripts/npc_match_batch.gd")
const Balance = preload("res://scripts/elo_balance.gd")
const Roles = preload("res://scripts/role_system.gd")
const Form = preload("res://scripts/player_form.gd")
const Life = preload("res://scripts/living_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const MAPS := ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
const MAIN_WAVES := 20
const ALIAS_WAVES := 10
const VERSION := 1
const BUNDLED_TEMPLATE := "res://generated/world_template.bin"
static var _cached_key := ""
static var _cached: Dictionary = {}

static func _total(records: Dictionary) -> int:
	var total := 0
	for p in records.values():
		total += int(p["elo"])
	return total

static func _mix(group: Array, rng: RandomNumberGenerator) -> void:
	for i in range(group.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Dictionary = group[i]
		group[i] = group[j]
		group[j] = tmp

static func _sort_rating(a: Dictionary, b: Dictionary) -> bool:
	return int(a["elo"]) < int(b["elo"]) if int(a["elo"]) != int(b["elo"]) else str(a["id"]) < str(b["id"])

# Select exactly the same nine opponents as sorting the entire remaining pool,
# preserving the Elo-distance / ID tie-break, with only nine ranked entries.
static func nearest_nine(pool: Array, target: int) -> Array:
	var picked: Array = []
	var gaps: Array[int] = []
	for p in pool:
		var gap := absi(int(p["elo"])-target)
		var n := picked.size()
		if n==9 and gap>gaps[8]:
			continue
		var pos := n
		while pos>0 and (gap<gaps[pos-1] or (gap==gaps[pos-1] and str(p["id"])<str(picked[pos-1]["id"]))):
			pos -= 1
		if pos>=9:
			continue
		picked.insert(pos,p)
		gaps.insert(pos,gap)
		if picked.size()>9:
			picked.pop_back()
			gaps.pop_back()
	return picked

static func _wave(groups: Array, records: Dictionary, people: Dictionary, archive: Dictionary, day: int, rng: RandomNumberGenerator) -> bool:
	var jobs: Array = []
	for group in groups:
		if group.size()!=10:
			push_error("Invalid prehistory group size.")
			return false
		_mix(group, rng)
		var map_name: String = MAPS[rng.randi_range(0, MAPS.size() - 1)]
		jobs.append(Batch.job(group.slice(0, 5), group.slice(5, 10), map_name, int(rng.randi())))
	var results: Array = Batch.new().run(jobs)
	if results.size()!=jobs.size():
		push_error("Prehistory batch incomplete; no partial history will be saved.")
		return false
	for n in range(results.size()):
		var result: Dictionary = results[n]
		var group: Array = groups[n]
		var a: Array = group.slice(0, 5)
		var b: Array = group.slice(5, 10)
		var won := bool(result["won"])
		var deltas := Balance.npc_deltas(a, b, int(result["elo_delta"]))
		var rounds := int(result["round_count"])
		var match_id := "pre_%06d" % (archive["maps"].size() + 1)
		var rows: Array = []
		for row in result["scoreboard"]:
			var id := str(row["id"])
			var p: Dictionary = records[id]
			var person: Dictionary = people[Accounts.owner_id(id)]
			var side := int(row["team"])
			var change := int(deltas[id])
			var before := int(p["elo"])
			p["elo"] = before + change
			p["matches"] = int(p["matches"]) + 1
			if p.has("career_life"):
				p["career_life"]["peak_elo"] = maxi(int(p["career_life"]["peak_elo"]), int(p["elo"]))
			if p.has("peak_elo"):
				p["peak_elo"] = maxi(int(p["peak_elo"]), int(p["elo"]))
			var entry := {"id": id, "team": side, "role": row["role"], "kills": row["kills"], "deaths": row["deaths"], "assists": row["assists"], "damage": row["damage"], "headshots": row["headshots"], "kas": row["kas"], "multi": row["multi"], "rating": row["rating"], "rounds": rounds, "won": won == (side == 0), "map": result["map"], "score": "%d:%d" % [int(result["our_score"]), int(result["enemy_score"])] if side == 0 else "%d:%d" % [int(result["enemy_score"]), int(result["our_score"])], "elo_before": before, "elo_delta": change, "elo_after": p["elo"], "engine_version": result["engine_version"], "prehistory_id": match_id, "day": day}
			p["history"].append(entry)
			while p["history"].size() > 20:
				p["history"].pop_front()
			rows.append(entry)
			Form.update(person, "MATCH", day, float(row["rating"]), bool(entry["won"]), rounds, true)
			Roles.experience(person, str(row["role"]), 0.1)
		var aa: Array = a.map(func(p: Dictionary) -> Dictionary: return people[Accounts.owner_id(str(p["id"]))])
		var bb: Array = b.map(func(p: Dictionary) -> Dictionary: return people[Accounts.owner_id(str(p["id"]))])
		Life.social_match(aa, bb, won, rng)
		archive["maps"].append({"id": match_id, "day": day, "seed": result["seed"], "map": result["map"], "a": result["our_score"], "b": result["enemy_score"], "rounds": rounds, "rows": rows})
		archive["rounds"] = int(archive["rounds"]) + rounds
	return true

static func _input_key(players: Array, aliases: Dictionary) -> String:
	return ("%d:%s:%s:%s" % [VERSION,str(Engine.get_version_info().get("hex",0)),JSON.stringify(players),JSON.stringify(aliases)]).sha256_text()

static func _cache_key(players: Array, aliases: Dictionary) -> String:
	var source := _input_key(players,aliases)
	for path in ["match_simulator", "cs_meta", "match_performance", "match_rating", "role_system", "role_negotiation", "npc_match_batch", "elo_balance", "player_form", "player_attributes", "living_world", "faceit_accounts", "world_prehistory"]:
		for extension in ["gd","gdc","gd.remap"]:
			var file := "res://scripts/%s.%s" % [path,extension]
			if FileAccess.file_exists(file): source += FileAccess.get_sha256(file)
	return source.sha256_text()

static func _valid_payload(data: Variant, key: String = "") -> Dictionary:
	if not data is Dictionary or (not key.is_empty() and str(data.get("key", "")) != key):
		return {}
	var players: Variant = data.get("players")
	var aliases: Variant = data.get("aliases")
	var archive: Variant = data.get("archive")
	if not players is Array or not aliases is Dictionary or not archive is Dictionary:
		return {}
	# Cached history stores only participating catalog identities.
	var expected_ids := {}
	for slot in range(Streamers.TOTAL):
		var id := Streamers.seed_identity(slot)
		if not Special.is_identity(id): expected_ids[id]=true
	if players.size()!=expected_ids.size(): return {}
	for p in players:
		if not p is Dictionary or not expected_ids.erase(str(p.get("id",""))): return {}
	if not expected_ids.is_empty(): return {}
	var version: Variant = archive.get("version")
	var maps: Variant = archive.get("maps")
	if not (version is int or version is float) or version != VERSION or not maps is Array:
		return {}
	if not complete(archive, players, aliases):
		return {}
	return data

static func _read_cache(key: String) -> Dictionary:
	if key == _cached_key and not _cached.is_empty():
		return _valid_payload(_cached,key).duplicate(true)
	return _read_payload("user://world_prehistory_%s.bin" % key,key)

static func _read_payload(path: String, key: String = "") -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null: return {}
	var data = file.get_var(false)
	file.close()
	return _valid_payload(data,key)

static func _read_bundled(input_key: String, source_key: String) -> Dictionary:
	# The packaged asset belongs to this exact export; a source checkout
	# additionally verifies its script fingerprint to reject a stale bake.
	var key := source_key if FileAccess.file_exists("res://scripts/world_prehistory.gd") else ""
	var data := _read_payload(BUNDLED_TEMPLATE,key)
	if str(data.get("input_key","")) != input_key: return {}
	return data

static func write_bundled_template() -> bool:
	if _valid_payload(_cached,_cached_key).is_empty() or str(_cached.get("input_key","")).is_empty(): return false
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BUNDLED_TEMPLATE.get_base_dir()))!=OK: return false
	var file := FileAccess.open_compressed(BUNDLED_TEMPLATE,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if file==null: return false
	file.store_var(_cached,false)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	return ok and not _read_bundled(str(_cached["input_key"]),_cached_key).is_empty()

static func expected_match_count(players: Array, aliases: Dictionary) -> int:
	var eligible := players.filter(func(p): return not p is Dictionary or not Special.is_identity(str(p.get("id",""))))
	return MAIN_WAVES*floori(float(eligible.size())/10.0)+ALIAS_WAVES*aliases.size()

# Rotate bye slots across the stable catalog order, then sort by Elo.
static func _main_groups(players: Array,wave: int) -> Array:
	var remaining: Array = players.duplicate()
	var remainder := remaining.size()%10
	if remainder>0:
		var omitted := {}
		for i in range(remainder):
			omitted[posmod(wave*remainder+i,remaining.size())]=true
		var eligible: Array=[]
		for i in range(remaining.size()):
			if not omitted.has(i): eligible.append(remaining[i])
		remaining=eligible
	remaining.sort_custom(_sort_rating)
	var groups: Array=[]
	for i in range(0,remaining.size(),10):
		groups.append(remaining.slice(i,i+10))
	return groups

# Reject incomplete generation and invalid cached templates before saving a slot.
static func complete(archive: Dictionary, players: Array, aliases: Dictionary) -> bool:
	var count: Variant = archive.get("match_count")
	var maps: Variant = archive.get("maps")
	var initial: Variant = archive.get("initial_total_elo")
	var final: Variant = archive.get("final_total_elo")
	var eligible := players.filter(func(p): return not p is Dictionary or not Special.is_identity(str(p.get("id",""))))
	var expected := expected_match_count(players,aliases)
	if eligible.size()<10: return false
	var minimum_matches := MAIN_WAVES-ceili(float(MAIN_WAVES*(eligible.size()%10))/float(eligible.size()))
	if not (count is int or count is float) or count != expected:
		return false
	if not maps is Array or maps.size() != expected:
		return false
	if not (initial is int or initial is float) or not (final is int or final is float) or initial != final:
		return false
	var seen := {}
	for p in eligible:
		if not p is Dictionary:
			return false
		var id := str(p.get("id",""))
		if id.is_empty() or seen.has(id): return false
		seen[id]=true
		var matches: Variant = p.get("matches")
		var history: Variant = p.get("history")
		if not (matches is int or matches is float) or not is_finite(float(matches)) or matches < minimum_matches or not history is Array or history.size() != mini(20,int(matches)):
			return false
	for p in aliases.values():
		if not p is Dictionary:
			return false
		var matches: Variant = p.get("matches")
		var history: Variant = p.get("history")
		if not (matches is int or matches is float) or matches != ALIAS_WAVES or not history is Array or history.size() != ALIAS_WAVES:
			return false
	return true

static func _write_cache(key: String, data: Dictionary) -> void:
	_cached_key = key
	_cached = data.duplicate(true)
	var path := "user://world_prehistory_%s.bin" % key
	var file := FileAccess.open_compressed(path + ".tmp", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return
	file.store_var(data, false)
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

static func generate(c: Dictionary, progress: Callable = Callable()) -> void:
	if not c.get("world_prehistory", {}).is_empty():
		return
	var late: Array=c["faceit_players"].filter(func(p: Dictionary)->bool: return Special.is_identity(str(p["id"])))
	var players: Array=c["faceit_players"].filter(func(p: Dictionary)->bool: return not Special.is_identity(str(p["id"])))
	var state := Accounts.state(c)
	var aliases: Dictionary = state["npc"]
	var total := expected_match_count(players,aliases)
	if progress.is_valid():
		progress.call("cache", 0, total, 0)
	var started := Time.get_ticks_msec()
	var input_key := _input_key(players,aliases)
	var key := _cache_key(players, aliases)
	var cached := _read_bundled(input_key,key)
	if not cached.is_empty():
		print("WORLD PREHISTORY TEMPLATE: ",cached["archive"]["match_count"]," maps in ",Time.get_ticks_msec()-started," ms.")
	else:
		cached = _read_cache(key)
	if not cached.is_empty():
		# Restore by ID in original slot order, not cached order plus late debut.
		var by_id := {}
		for p in cached["players"]: by_id[str(p["id"])]=p
		for p in late: by_id[str(p["id"])]=p
		var restored: Array=[]
		for original in c["faceit_players"]: restored.append(by_id[str(original["id"])])
		c["faceit_players"] = restored
		state["npc"] = cached["aliases"]
		c["world_prehistory"] = cached["archive"]
		if progress.is_valid():
			progress.call("cached", int(cached["archive"]["match_count"]), total, int(cached["archive"]["rounds"]))
		return
	var people := {}
	var records := {}
	var seed_ratings := {}
	for p in players:
		people[p["id"]] = p
		records[p["id"]] = p
	for p in aliases.values():
		records[p["id"]] = p
	for id in records:
		seed_ratings[id] = int(records[id]["elo"])
	var archive := {"version": VERSION, "maps": [], "rounds": 0, "seed_ratings": seed_ratings, "initial_total_elo": _total(records), "seed_bands": Balance.snapshot(players)["bands"]}
	var rng := RandomNumberGenerator.new()
	rng.seed = 871293
	if progress.is_valid():
		progress.call("main_matches", 0, total, 0)
	for wave in range(MAIN_WAVES):
		var groups := _main_groups(players,wave)
		if not _wave(groups, records, people, archive, wave - MAIN_WAVES - ALIAS_WAVES + 1, rng):
			return
		for p in players:
			Form.update(p, "REST", wave - MAIN_WAVES - ALIAS_WAVES + 1, 1.0, false, 0, true)
		if progress.is_valid():
			progress.call("main_matches", archive["maps"].size(), total, int(archive["rounds"]))
	# Additional accounts play real matches against nine real NPC opponents.
	# Exclude every alias owner from the pool to prevent duplicate identities.
	var owners := {}
	for p in aliases.values():
		owners[Accounts.owner_id(str(p["id"]))] = true
	if progress.is_valid():
		progress.call("aliases", archive["maps"].size(), total, int(archive["rounds"]))
	for wave in range(ALIAS_WAVES):
		var pool: Array = players.filter(func(p: Dictionary) -> bool: return not owners.has(p["id"]))
		var groups: Array = []
		for record in aliases.values():
			var alias := Accounts.npc_profile(c, str(record["id"]))
			if alias.is_empty() or pool.size()<9:
				push_error("Not enough distinct NPCs for initial alias match.")
				return
			var group: Array = [alias]
			for opponent in nearest_nine(pool,int(alias["elo"])):
				group.append(opponent)
				pool.erase(opponent)
			groups.append(group)
		if not _wave(groups, records, people, archive, wave - ALIAS_WAVES + 1, rng):
			return
		for p in players:
			Form.update(p, "REST", wave - ALIAS_WAVES + 1, 1.0, false, 0, true)
		if progress.is_valid():
			progress.call("aliases", archive["maps"].size(), total, int(archive["rounds"]))
	if progress.is_valid():
		progress.call("validate", archive["maps"].size(), total, int(archive["rounds"]))
	# Steps is the live-career condition counter, not a lifetime match count.
	for p in players:
		p["condition"]["steps"] = 0
		p["career_life"]["form"] = float(p["condition"]["form"]) - 55.0
	archive["final_total_elo"] = _total(records)
	archive["final_bands"] = Balance.snapshot(players)["bands"]
	archive["match_count"] = archive["maps"].size()
	if not complete(archive, players, aliases):
		push_error("Initial world simulation did not finish; refusing to cache partial history.")
		return
	c["world_prehistory"] = archive
	if progress.is_valid():
		progress.call("cache_write", archive["maps"].size(), total, int(archive["rounds"]))
	_write_cache(key, {"key": key, "input_key": input_key, "players": players, "aliases": aliases, "archive": archive})
	print("WORLD PREHISTORY: ", archive["match_count"], " real maps / ", archive["rounds"], " rounds in ", Time.get_ticks_msec() - started, " ms.")
