extends RefCounted

# Persistent social graph comes from career_life.relations.
static func friends(a: Dictionary,b: Dictionary) -> bool:
	if str(a.get("id","")) == str(b.get("id","")):
		return false
	var al: Dictionary = a.get("career_life",{})
	var bl: Dictionary = b.get("career_life",{})
	var ar: Dictionary = al.get("relations",{})
	var br: Dictionary = bl.get("relations",{})
	var score := mini(int(ar.get(str(b.get("id","")),0)),int(br.get(str(a.get("id","")),0)))
	if score >= 2:
		return true
	var club := str(al.get("club",""))
	return score >= 0 and not club.is_empty() and club == str(bl.get("club","")) and not ar.has(str(b.get("id",""))) and not br.has(str(a.get("id","")))

# A mutual friend of the host can still be on bad terms with another
# invited teammate. Do not form a party across an explicit falling out.
static func compatible(a: Dictionary,b: Dictionary) -> bool:
	var ar: Dictionary = a.get("career_life",{}).get("relations",{})
	var br: Dictionary = b.get("career_life",{}).get("relations",{})
	return int(ar.get(str(b.get("id","")),0))>=0 and int(br.get(str(a.get("id","")),0))>=0

# Stable for the game hour. No reroll from opening a profile.
static func form(players: Array,day: int,minute: int) -> Array:
	var ordered := players.duplicate()
	ordered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	var by_id := {}
	var clubs := {}
	for p in ordered:
		var id := str(p["id"])
		by_id[id] = p
		var club := str(p.get("career_life",{}).get("club",""))
		if not club.is_empty():
			if not clubs.has(club):
				clubs[club] = []
			clubs[club].append(id)
	var taken := {}
	var groups: Array = []
	var hour := minute / 60.0
	for host in ordered:
		var id := str(host["id"])
		if taken.has(id):
			continue
		var key := "%s/%d/%d/npc-party" % [id,day,floori(hour)]
		if posmod(key.hash(),100) >= 55:
			continue
		var life: Dictionary = host.get("career_life",{})
		var contacts: Array = life.get("relations",{}).keys()
		for member in clubs.get(str(life.get("club","")),[]):
			if not contacts.has(member):
				contacts.append(member)
		contacts.sort()
		var group: Array = [host]
		var limit := 3 if posmod((key+"/size").hash(),100)<35 else 2
		for raw in contacts:
			var member := str(raw)
			if member == id or taken.has(member) or not by_id.has(member):
				continue
			var person: Dictionary = by_id[member]
			if absf(float(host["elo"])-float(person["elo"])) > 1200.0 or not friends(host,person):
				continue
			if not group.all(func(existing: Dictionary) -> bool: return compatible(existing,person) and absf(float(existing["elo"])-float(person["elo"]))<=1200.0):
				continue
			group.append(person)
			if group.size() == limit:
				break
		if group.size() > 1:
			for member in group:
				taken[str(member["id"])] = true
			groups.append(group)
	return groups

static func ids(group: Array) -> Array:
	return group.map(func(p: Dictionary) -> String: return str(p["id"]))

static func take(groups: Array,pool: Array,slots: int,rng: RandomNumberGenerator) -> Array:
	var eligible: Array = []
	var present := {}
	for p in pool:
		present[str(p["id"])] = true
	for group in groups:
		if group.size() > slots:
			continue
		if group.all(func(p: Dictionary) -> bool: return present.has(str(p["id"]))):
			eligible.append(group)
	if eligible.is_empty():
		return []
	var selected: Array = eligible[rng.randi_range(0,eligible.size()-1)]
	for p in selected:
		pool.erase(p)
	return selected.duplicate()

static func number(lobby: Dictionary,id: String) -> int:
	var groups: Array = lobby.get("party_groups",[]) if lobby.get("party_groups",[]) is Array else []
	if groups.is_empty() and lobby.get("party_ids",[]) is Array and not lobby.get("party_ids",[]).is_empty():
		groups = [["you"]+lobby["party_ids"]]
	for i in range(groups.size()):
		if groups[i] is Array and id in groups[i]:
			return i+1
	return 0

static func label(lobby: Dictionary,id: String) -> String:
	var n := number(lobby,id)
	return "[P%d] " % n if n>0 else ""

static func tint(lobby: Dictionary,id: String,fallback: Color) -> Color:
	var n := number(lobby,id)
	var colors := [Color("#73c7ff"),Color("#d9a1ff"),Color("#f6cf73"),Color("#7de3aa")]
	return colors[(n-1)%colors.size()] if n>0 else fallback

# Pin the group to a team and minimize average Elo difference.
static func balance(players: Array,members: Array) -> Array:
	var a: Array = []
	var rest: Array = []
	for p in players:
		if str(p["id"]) in members:
			a.append(p)
		else:
			rest.append(p)
	var best: Array = []
	var best_gap := INF
	var total := 0.0
	for p in players:
		total += float(p["elo"])
	for mask in range(1 << rest.size()):
		var ours := a.duplicate()
		var theirs: Array = []
		for i in range(rest.size()):
			if mask & (1 << i):
				ours.append(rest[i])
			else:
				theirs.append(rest[i])
		if ours.size()!=5 or theirs.size()!=5:
			continue
		var sum := 0.0
		for p in ours:
			sum += float(p["elo"])
		var gap := absf(2.0*sum-total)
		if gap < best_gap:
			best_gap = gap
			best = [ours,theirs]
	return best
