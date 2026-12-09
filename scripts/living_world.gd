extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Roles = preload("res://scripts/role_system.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const YEAR := 365
const MAX_MIXES := 24
const TIERS := ["T3", "T2", "T1"]
const MIN_SKILL := [55.0, 70.0, 85.0]
const MIN_ELO := [1400, 1750, 2100]

static func index(c: Dictionary) -> Dictionary:
	var out := {}
	for p in c.get("faceit_players", []):
		out[str(p["id"])] = p
	return out

static func _rng(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(key.hash()) + 37491
	return rng

static func _init_player(p: Dictionary, day: int) -> void:
	if p.has("career_life"):
		return
	var rng := _rng(str(p["id"]))
	var development := Attributes.ensure(p)
	var age := int(development.get("age", 20))
	p["career_life"] = {"birth_day": day - age * YEAR - rng.randi_range(0, YEAR - 1), "talent": rng.randf_range(0.65, 1.65), "form": rng.randf_range(-5.0, 5.0), "club": "", "mix": "", "relations": {}, "training": 0, "pro_maps": 0, "pro_wins": 0, "pro_rating_sum": 0.0, "peak_elo": int(p["elo"]), "events": [], "joined": day, "offer": {}, "released_day": 0}

static func _note(s: Dictionary, p: Dictionary, day: int, message: String) -> void:
	var event := {"day": day, "id": str(p["id"]), "text": message}
	var history: Array = p["career_life"]["events"]
	history.push_front(event.duplicate())
	if history.size() > 12:
		history.pop_back()
	var news: Array = s["events"]
	news.push_front(event)
	if news.size() > 80:
		news.pop_back()

static func ensure(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("living_world", {})
	var day := int(c.get("day", 1))
	if not s.is_empty():
		return s
	s = {"last_day": day, "clubs": {}, "mixes": {}, "next_mix": 1, "events": [], "transfers": 0, "created": 0, "disbanded": 0, "days": 0}
	var by_id := index(c)
	var by_name := {}
	var reserved := {}
	for division in Data.scene_rosters():
		for club in division["teams"]:
			for nickname in club["players"]:
				reserved[str(nickname)] = true
	for p in by_id.values():
		_init_player(p, day)
		by_name[str(p["name"])] = p
	var assigned := {}
	var backups: Array = by_id.values().filter(func(p: Dictionary) -> bool: return not reserved.has(str(p["name"])))
	backups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["elo"]) > int(b["elo"]) if int(a["elo"]) != int(b["elo"]) else str(a["id"]) < str(b["id"]))
	for division in Data.scene_rosters():
		for club in division["teams"]:
			var tag := str(club["tag"])
			var roster: Array = []
			for nickname in club["players"]:
				var p: Dictionary = by_name.get(str(nickname), {})
				if p.is_empty() or assigned.has(str(p["id"])):
					if backups.is_empty():
						continue
					p = backups.pop_front()
				var id := str(p["id"])
				assigned[id] = true
				roster.append(id)
				p["career_life"]["club"] = tag
			s["clubs"][tag] = {"tier": str(division["tier"]), "roster": roster, "offer": {}, "maps": 0, "wins": 0}
	c["living_world"] = s
	return s

static func age(p: Dictionary, day: int) -> int:
	return maxi(16, floori(float(day - int(p["career_life"]["birth_day"])) / YEAR))

static func strength(p: Dictionary) -> float:
	return Form.effective_ovr(float(p["skill"]),Form.ensure(p)) + clampf(float(int(p["elo"]) - 1400) / 180.0,-7.0,12.0)

static func club_players(c: Dictionary, tag: String) -> Array:
	var s := ensure(c)
	var by_id := index(c)
	var out: Array = []
	for id in s["clubs"].get(tag, {}).get("roster", []):
		if by_id.has(id):
			out.append(by_id[id])
	return out

static func scene(c: Dictionary) -> Array[Dictionary]:
	var divisions := Data.scene_rosters()
	for division in divisions:
		for club in division["teams"]:
			var roster := club_players(c, str(club["tag"]))
			if roster.size() != 5:
				continue
			roster.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return strength(a) > strength(b))
			var names: Array = []
			var ids: Array = []
			var total := 0.0
			for p in roster:
				names.append(p["name"])
				ids.append(p["id"])
				total += strength(p)
			club["players"] = names
			club["player_ids"] = ids
			club["star"] = names[0]
			club["rating"] = clampi(roundi(total / 5.0), 0, 100)
	return divisions

static func _link(a: Dictionary, b: Dictionary, delta: int) -> void:
	var aid := str(a["id"])
	var bid := str(b["id"])
	if aid == bid:
		return
	var ar: Dictionary = a["career_life"]["relations"]
	var br: Dictionary = b["career_life"]["relations"]
	if (not ar.has(bid) and ar.size() >= 12) or (not br.has(aid) and br.size() >= 12):
		return
	var score := clampi(int(ar.get(bid, 0)) + delta, -10, 10)
	if score == 0:
		ar.erase(bid)
		br.erase(aid)
	else:
		ar[bid] = score
		br[aid] = score

static func social_match(a: Array, b: Array, won: bool, rng: RandomNumberGenerator) -> void:
	for team in [a, b]:
		var other: Array = b if team == a else a
		for i in range(team.size()):
			var teammate: Dictionary = team[(i + 1) % team.size()]
			if rng.randf() < 0.35:
				_link(team[i], teammate, 1 if won == (team == a) or rng.randf() < 0.55 else -1)
			if rng.randf() < 0.20:
				_link(team[i], other[rng.randi_range(0, other.size() - 1)], -1 if rng.randf() < 0.7 else 1)

static func _dissolve(s: Dictionary, by_id: Dictionary, id: String, day: int) -> void:
	if not s["mixes"].has(id):
		return
	var mix: Dictionary = s["mixes"][id]
	for member in mix["roster"]:
		var p: Dictionary = by_id[member]
		p["career_life"]["mix"] = ""
		_note(s, p, day, "%s disbanded." % mix["name"])
	s["mixes"].erase(id)
	s["disbanded"] = int(s["disbanded"]) + 1

static func _eligible(p: Dictionary, tier: int) -> bool:
	return int(p["elo"]) >= MIN_ELO[tier] and float(p["skill"]) >= MIN_SKILL[tier] and int(p["matches"]) >= 15

static func _review_clubs(s: Dictionary, by_id: Dictionary, day: int, rng: RandomNumberGenerator) -> void:
	var market: Array = by_id.values()
	market.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return strength(a) > strength(b))
	for tag in s["clubs"]:
		var club: Dictionary = s["clubs"][tag]
		var tier := TIERS.find(club["tier"])
		var offer: Dictionary = club["offer"]
		if not offer.is_empty() and day >= int(offer["expires"]):
			var candidate: Dictionary = by_id.get(offer["id"], {})
			var old_id := str(offer["replace"])
			var slot: int = club["roster"].find(old_id)
			if not candidate.is_empty():
				candidate["career_life"]["offer"] = {}
				var source := str(candidate["career_life"]["club"])
				var source_tier := -1 if source.is_empty() else TIERS.find(s["clubs"][source]["tier"])
				if slot >= 0 and source_tier < tier and _eligible(candidate, tier):
					var old: Dictionary = by_id[old_id]
					var source_slot: int = -1 if source.is_empty() else s["clubs"][source]["roster"].find(candidate["id"])
					if source.is_empty() or (source_slot >= 0 and _eligible(old, source_tier)):
						var mix_id := str(candidate["career_life"]["mix"])
						if not mix_id.is_empty():
							_dissolve(s, by_id, mix_id, day)
						old["career_life"]["club"] = source
						old["career_life"]["released_day"] = day
						old["career_life"]["joined"] = day
						if not source.is_empty():
							s["clubs"][source]["roster"][source_slot] = old_id
						candidate["career_life"]["club"] = tag
						candidate["career_life"]["joined"] = day
						club["roster"][slot] = candidate["id"]
						s["transfers"] = int(s["transfers"]) + 1
						_note(s, old, day, "%s lost the starting spot at %s%s." % [old["name"], tag, ("; moved to " + source) if not source.is_empty() else ""])
						_note(s, candidate, day, "%s signed with %s (%s)." % [candidate["name"], tag, club["tier"]])
			club["offer"] = {}
		if not club["offer"].is_empty() or club["roster"].is_empty():
			continue
		var weakest: Dictionary = by_id[club["roster"][0]]
		for id in club["roster"]:
			if strength(by_id[id]) < strength(weakest):
				weakest = by_id[id]
		if day - int(weakest["career_life"]["joined"]) < 42:
			continue
		# Stagger scouting; avoid replacing a good player every week.
		if rng.randf() > 0.40 and age(weakest, day) < 30:
			continue
		for p in market:
			var life: Dictionary = p["career_life"]
			var source := str(life["club"])
			var source_tier := -1 if source.is_empty() else TIERS.find(s["clubs"][source]["tier"])
			if source_tier >= tier or not life["offer"].is_empty() or day - int(life["released_day"]) < 28 or not _eligible(p, tier):
				continue
			if not source.is_empty() and (day - int(life["joined"]) < 42 or not _eligible(weakest, source_tier)):
				continue
			if strength(p) < strength(weakest) + 2.0 and age(weakest, day) < 32:
				continue
			club["offer"] = {"id": p["id"], "replace": weakest["id"], "expires": day + 7}
			life["offer"] = {"club": tag, "expires": day + 7}
			_note(s, p, day, "%s received a contract offer from %s." % [p["name"], tag])
			break

static func _review_mixes(s: Dictionary, by_id: Dictionary, day: int, rng: RandomNumberGenerator) -> void:
	for id in s["mixes"].keys():
		var mix: Dictionary = s["mixes"][id]
		var members: Array = mix["roster"]
		if members.size() != 5 or (day - int(mix["created"]) >= 21 and rng.randf() < 0.10):
			_dissolve(s, by_id, str(id), day)
	if s["mixes"].size() >= MAX_MIXES:
		return
	var free: Array = by_id.values().filter(func(p: Dictionary) -> bool: return str(p["career_life"]["club"]).is_empty() and str(p["career_life"]["mix"]).is_empty() and p["career_life"]["offer"].is_empty())
	if free.size() < 5:
		return
	for attempt in range(3):
		if s["mixes"].size() >= MAX_MIXES or free.size() < 5:
			break
		var captain: Dictionary = free[rng.randi_range(0, free.size() - 1)]
		var members: Array = [captain]
		var candidates: Array = free.filter(func(p: Dictionary) -> bool: return p["id"] != captain["id"] and absf(float(p["elo"]) - float(captain["elo"])) <= 350.0)
		var rel: Dictionary = captain["career_life"]["relations"]
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var av := float(rel.get(a["id"], 0)) * 100.0 - absf(float(a["elo"]) - float(captain["elo"]))
			var bv := float(rel.get(b["id"], 0)) * 100.0 - absf(float(b["elo"]) - float(captain["elo"]))
			return av > bv)
		if candidates.size() < 4:
			continue
		members.append_array(candidates.slice(0, 4))
		var id := "mix_%04d" % int(s["next_mix"])
		s["next_mix"] = int(s["next_mix"]) + 1
		var name := "team_%s_%d" % [captain["name"], int(s["next_mix"]) - 1]
		var roster: Array = []
		for p in members:
			free.erase(p)
			roster.append(p["id"])
			p["career_life"]["mix"] = id
			_note(s, p, day, "%s formed %s." % [captain["name"], name])
		s["mixes"][id] = {"name": name, "roster": roster, "created": day, "maps": 0, "wins": 0}
		s["created"] = int(s["created"]) + 1

static func _mix_fixtures(s: Dictionary, by_id: Dictionary, day: int, rng: RandomNumberGenerator) -> void:
	var ids: Array = s["mixes"].keys()
	for i in range(0, ids.size() - 1, 2):
		var a: Dictionary = s["mixes"][ids[i]]
		var b: Dictionary = s["mixes"][ids[i + 1]]
		var aa: Array = []
		var bb: Array = []
		var gap := 0.0
		for id in a["roster"]:
			aa.append(by_id[id])
			gap += strength(by_id[id])
		for id in b["roster"]:
			bb.append(by_id[id])
			gap -= strength(by_id[id])
		var won := rng.randf() < clampf(0.5 + gap / 500.0, 0.15, 0.85)
		a["maps"] = int(a["maps"]) + 1
		b["maps"] = int(b["maps"]) + 1
		a["wins"] = int(a["wins"]) + int(won)
		b["wins"] = int(b["wins"]) + int(not won)
		social_match(aa, bb, won, rng)

static func daily(c: Dictionary, day: int) -> void:
	var s := ensure(c)
	if day <= int(s["last_day"]):
		return
	var rng := _rng("career-day-%d" % day)
	var by_id := index(c)
	for p in by_id.values():
		var life: Dictionary = p["career_life"]
		var years := age(p, day)
		var development := Attributes.ensure(p)
		development["age"] = years
		life["peak_elo"] = maxi(int(life["peak_elo"]), int(p["elo"]))
		life["form"] = float(Form.ensure(p)["form"])-55.0
		var youth := clampf((31.0 - years) / 12.0, 0.0, 1.0)
		var gain := float(life["talent"]) * 0.20 * youth * (1.0 - float(p["skill"]) / 120.0)
		if rng.randf() < 0.65:
			life["training"] = int(life["training"]) + 1
			var role := str(p["preferred_role"]) if rng.randf() < 0.7 else str(Roles.ROLES[rng.randi_range(0, 4)])
			var keys: Array = Attributes.ROLE_KEYS.get(role, Attributes.MENTAL)
			var attr: Dictionary = development["attributes"]
			for key in keys:
				var previous := float(attr[key])
				var ceiling := maxf(previous, float(development["potential"]))
				attr[key] = snappedf(minf(ceiling, previous + gain * 3.0), 0.1)
			Roles.train(p, role, gain * 2.5)
		if years >= 29 and day % 7 == 0:
			var decline := float(years - 28) * 0.084
			for key in development["attributes"]:
				development["attributes"][key] = snappedf(clampf(float(development["attributes"][key]) - decline, 0.0, 100.0), 0.1)
			for role in Roles.ROLES:
				Roles.train(p, role, -decline)
		p["skill"] = Attributes.overall(development)
		if day % 28 == 0:
			var rel: Dictionary = life["relations"]
			for id in rel.keys():
				var score := int(rel[id])
				score -= signi(score)
				if score == 0:
					rel.erase(id)
				else:
					rel[id] = score
		if day % 28 == 0 and rng.randf() < 0.22:
			var best := str(p["preferred_role"])
			for role in Roles.ROLES:
				if Roles.skill(p, role) > Roles.skill(p, best) + 2.0:
					best = role
			if best != p["preferred_role"]:
				p["preferred_role"] = best
				_note(s, p, day, "%s switched role to %s." % [p["name"], best])
	if day % 7 == 0:
		_review_clubs(s, by_id, day, rng)
		_review_mixes(s, by_id, day, rng)
		_mix_fixtures(s, by_id, day, rng)
	s["last_day"] = day
	s["days"] = int(s["days"]) + 1

static func record_pro(c: Dictionary, tag: String, team: Array, won: bool, board: Array = []) -> void:
	var s := ensure(c)
	var by_id := index(c)
	if not s["clubs"].has(tag):
		return
	var club: Dictionary = s["clubs"][tag]
	club["maps"] = int(club["maps"]) + 1
	club["wins"] = int(club["wins"]) + int(won)
	var ratings := {}
	for row in board:
		ratings[str(row["id"])] = float(row.get("rating", 1.0))
	for entry in team:
		var id := str(entry["id"])
		if not by_id.has(id):
			continue
		var p: Dictionary = by_id[id]
		var life: Dictionary = p["career_life"]
		var rating := float(ratings.get(id, clampf(0.75 + float(p["skill"]) / 250.0 + Form.modifier(Form.ensure(p)) / 100.0 + (0.08 if won else -0.08), 0.3, 2.5)))
		life["pro_maps"] = int(life["pro_maps"]) + 1
		life["pro_wins"] = int(life["pro_wins"]) + int(won)
		life["pro_rating_sum"] = float(life["pro_rating_sum"]) + rating
		Form.update(p,"MATCH",int(c["day"]),rating,won,24,true)
		life["form"] = float(Form.ensure(p)["form"])-55.0
