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
	for radius in ranges(center,hour):
		var pool := within(candidates,center,int(radius))
		if pool.size()>=needed:
			return {"radius":radius,"pool":pool}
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
	var best_a: Array = []
	var best_b: Array = []
	var best_cost := INF
	var target_gap := rng.randf_range(-240.0,240.0) if wide else rng.randf_range(-95.0,95.0)
	for attempt in range(36):
		var remaining: Array = picked.duplicate()
		var a: Array = fixed_allies.duplicate()
		while a.size()<5:
			a.append(remaining.pop_at(rng.randi_range(0,remaining.size()-1)))
		remaining.append_array(fixed_enemies)
		var cost := absf(_average(a)-_average(remaining)-target_gap)+role_weight*float(10-_coverage(a)-_coverage(remaining))
		if cost<best_cost:
			best_cost = cost
			best_a = a
			best_b = remaining
	return [best_a,best_b]
