extends RefCounted

# Shared ranked policy: no human/NPC flag, no fabricated queue entrants.
static func base_radius(elo: float) -> int:
	return mini(2000, 100 + maxi(0, floori((elo - 1000.0) / 500.0)) * 250)

static func ranges(elo: float, hour: int) -> Array:
	var base := base_radius(elo)
	if hour >= 22 or hour < 8:
		var first := maxi(2000,base+1000)
		return [first,maxi(3500,first+1000),999999]
	return [base,maxi(400,base+300),maxi(1000,base+700),maxi(2000,base+1200),maxi(3500,base+2000),999999]

static func within(candidates: Array, center: float, radius: int) -> Array:
	return candidates.filter(func(p: Dictionary) -> bool: return absf(float(p["elo"])-center)<=float(radius))

# Background searches try the same ordered stages as manual/planned searches.
static func first_viable(candidates: Array, center: float, hour: int, needed: int) -> Dictionary:
	if needed>candidates.size(): return {}
	var stages := ranges(center,hour)
	var first := float(stages[0])
	var pool: Array = []
	var distances := PackedFloat64Array()
	for person in candidates:
		var distance := absf(float(person["elo"])-center)
		distances.append(distance)
		if distance<=first: pool.append(person)
	if pool.size()>=needed: return {"radius":stages[0],"pool":pool}
	# Reuse the exact Elo distances if the search must widen. Rebuild in
	# original roster order: changing that order would change seeded picks.
	for stage in range(1,stages.size()):
		pool.clear()
		var radius := float(stages[stage])
		for i in range(distances.size()):
			if distances[i]<=radius: pool.append(candidates[i])
		if pool.size()>=needed: return {"radius":stages[stage],"pool":pool}
	return {}

static func pick_index(pool: Array, rng: RandomNumberGenerator, waiting: Callable = Callable()) -> int:
	var pick := rng.randi_range(0,pool.size()-1)
	if waiting.is_valid():
		for sample in range(2):
			var other := rng.randi_range(0,pool.size()-1)
			if int(waiting.call(str(pool[other]["id"])))>int(waiting.call(str(pool[pick]["id"]))):
				pick = other
	return pick

static func _average(players: Array) -> float:
	var total := 0.0
	for p in players: total += float(p["elo"])
	return total/float(maxi(1,players.size()))

static func _coverage(team: Array) -> int:
	var seen := {}
	for p in team: seen[str(p.get("preferred_role","ENTRY"))] = true
	return seen.size()

# Preserve the existing manual search cost and random spread, for every anchor.
# Fixed allies and enemies represent actual accepted parties, not an advantage
# granted to a particular identity. The remaining candidates are interchangeable.
static func partition(fixed_allies: Array, fixed_enemies: Array, picked: Array, rng: RandomNumberGenerator, wide: bool, role_weight: float = 22.0) -> Array:
	if fixed_allies.size()>5 or fixed_enemies.size()>5 or fixed_allies.size()+fixed_enemies.size()+picked.size()!=10:
		return []
	# A lobby has only ten positions. Resolve ratings and role names once,
	# then score exactly the same ordered random partitions using indices.
	var players: Array = fixed_allies + picked + fixed_enemies
	var ratings := PackedFloat64Array()
	var roles := PackedInt32Array()
	var role_bits := {}
	for p in players:
		ratings.append(float(p["elo"]))
		var role := str(p.get("preferred_role","ENTRY"))
		if not role_bits.has(role): role_bits[role] = 1 << role_bits.size()
		roles.append(int(role_bits[role]))
	var allies := range(fixed_allies.size())
	var pool := range(fixed_allies.size(),fixed_allies.size()+picked.size())
	var enemies := range(fixed_allies.size()+picked.size(),10)
	var best_a: Array = []
	var best_b: Array = []
	var best_cost := INF
	var target_gap := rng.randf_range(-240.0,240.0) if wide else rng.randf_range(-95.0,95.0)
	for attempt in range(36):
		var remaining: Array = pool.duplicate()
		var a: Array = allies.duplicate()
		while a.size()<5:
			a.append(remaining.pop_at(rng.randi_range(0,remaining.size()-1)))
		remaining.append_array(enemies)
		var total_a := 0.0
		var total_b := 0.0
		var mask_a := 0
		var mask_b := 0
		var coverage_a := 0
		var coverage_b := 0
		for i in a:
			total_a += ratings[i]
			var bit := roles[i]
			if (mask_a & bit)==0:
				coverage_a += 1
				mask_a |= bit
		for i in remaining:
			total_b += ratings[i]
			var bit := roles[i]
			if (mask_b & bit)==0:
				coverage_b += 1
				mask_b |= bit
		# Retain the original floating-point summation order and tie rule.
		var cost := absf(total_a/5.0-total_b/5.0-target_gap)+role_weight*float(10-coverage_a-coverage_b)
		if cost<best_cost:
			best_cost = cost
			best_a = a
			best_b = remaining
	return [best_a.map(func(i): return players[i]),best_b.map(func(i): return players[i])]
