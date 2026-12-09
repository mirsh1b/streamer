extends RefCounted

# Initial population targets, not quotas imposed on an existing career.
const FLOOR := 400
const BAND_MIN := [400, 800, 1200, 1600, 2000, 2500, 3000]
const BAND_MAX := [799, 1199, 1599, 1999, 2499, 2999, 4200]
const TARGET := [140, 240, 230, 130, 130, 100, 30]
const PUBLIC_POOL_RESERVE := [0,0,0,25,30,25,10]

static func band(elo: int) -> int:
	for i in range(BAND_MIN.size() - 1, -1, -1):
		if elo >= int(BAND_MIN[i]):
			return i
	return 0

static func initial_ratings(names: Array, tiers: Dictionary, rng: RandomNumberGenerator) -> Array:
	var remaining: Array = TARGET.duplicate()
	var ratings: Array = []
	ratings.resize(names.size())
	var friends := [740, 670, 790, 710]
	for i in range(mini(4, names.size())):
		ratings[i] = friends[i]
		remaining[band(friends[i])] -= 1
	# Reserve plausible starting ratings for named professional players.
	# High-tier players get first pick; no duplicate identity or extra Elo quota.
	for tier in ["T1", "T2", "T3"]:
		var preferred := 6 if tier == "T1" else (5 if tier == "T2" else 4)
		for i in range(4, names.size()):
			if str(tiers.get(names[i], "")) != tier:
				continue
			var chosen := preferred
			while chosen > 0 and int(remaining[chosen]) <= int(PUBLIC_POOL_RESERVE[chosen]):
				chosen -= 1
			if int(remaining[chosen]) <= 0:
				continue
			ratings[i] = rng.randi_range(int(BAND_MIN[chosen]), int(BAND_MAX[chosen]))
			remaining[chosen] -= 1
	var pool: Array = []
	for i in range(remaining.size()):
		for j in range(int(remaining[i])):
			pool.append(rng.randi_range(int(BAND_MIN[i]), int(BAND_MAX[i])))
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var value: int = pool[i]
		pool[i] = pool[j]
		pool[j] = value
	for i in range(names.size()):
		if ratings[i] == null:
			ratings[i] = pool.pop_back()
	return ratings

# Same scale for starting ability and the background model's rating expectation.
# Very high ratings do not imply superhuman attributes.
static func baseline_skill(elo: int) -> float:
	return clampf(23.0 + float(elo - FLOOR) * 0.029, 15.0, 96.0)

# In an NPC-only match, pay out only the Elo the losing side actually loses.
# Individual losers at the floor may pay less; distribute the proceeds across winners.
# K=50 remains the nominal rule; only floor-limited matches pay less.
static func npc_deltas(ours: Array, theirs: Array, delta: int) -> Dictionary:
	var winners: Array = ours if delta > 0 else theirs
	var losers: Array = theirs if delta > 0 else ours
	var out := {}
	if winners.is_empty() or losers.is_empty():
		return out
	var paid := 0
	for p in losers:
		var loss := mini(absi(delta), maxi(0, int(p["elo"]) - FLOOR))
		out[str(p["id"])] = -loss
		paid += loss
	var share := floori(float(paid) / float(winners.size()))
	var ordered: Array = winners.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["elo"]) < int(b["elo"]) if int(a["elo"]) != int(b["elo"]) else str(a["id"]) < str(b["id"]))
	for i in range(ordered.size()):
		out[str(ordered[i]["id"])] = share + int(i < paid % ordered.size())
	return out

static func snapshot(players: Array) -> Dictionary:
	var counts := [0, 0, 0, 0, 0, 0, 0]
	var total := 0
	var skills := 0.0
	var sorted: Array[int] = []
	for p in players:
		var elo := int(p["elo"])
		counts[band(elo)] += 1
		total += elo
		skills += float(p.get("skill", 0.0))
		sorted.append(elo)
	sorted.sort()
	var size := sorted.size()
	return {"count": size, "bands": counts, "total_elo": total, "mean_elo": float(total) / maxf(1.0, size), "median_elo": (float(sorted[floori(float(size-1)/2.0)]) + float(sorted[floori(float(size)/2.0)])) / 2.0 if size > 0 else 0.0, "max_elo": sorted[-1] if size > 0 else 0, "floor_count": sorted.count(FLOOR), "mean_skill": skills / maxf(1.0, size)}
