extends RefCounted
const Special = preload("res://scripts/special_npc.gd")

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

# One game scale for all initial profiles. These are calibration anchors,
# not a conversion that continuously overwrites the earned ladder.
const SKILL_ANCHORS := [20.0,32.0,40.0,50.0,59.0,68.0,76.0,84.0,94.0,99.0]
const ELO_ANCHORS := [400,650,1000,1500,2000,2500,3000,3500,4200,4600]
const LEGACY_TOLERANCE := 450
const LEGACY_MAX_CHANGE := 900

static func baseline_skill(elo: int) -> float:
	for i in range(1,ELO_ANCHORS.size()):
		if elo<=int(ELO_ANCHORS[i]):
			var weight := clampf(float(elo-int(ELO_ANCHORS[i-1]))/float(int(ELO_ANCHORS[i])-int(ELO_ANCHORS[i-1])),0.0,1.0)
			return lerpf(float(SKILL_ANCHORS[i-1]),float(SKILL_ANCHORS[i]),weight)
	return float(SKILL_ANCHORS[-1])

static func skill_elo(skill: float) -> int:
	for i in range(1,SKILL_ANCHORS.size()):
		if skill<=float(SKILL_ANCHORS[i]):
			var weight := clampf((skill-float(SKILL_ANCHORS[i-1]))/(float(SKILL_ANCHORS[i])-float(SKILL_ANCHORS[i-1])),0.0,1.0)
			return roundi(lerpf(float(ELO_ANCHORS[i-1]),float(ELO_ANCHORS[i]),weight))
	return int(ELO_ANCHORS[-1])

static func target_rating(profile: Dictionary) -> int:
	var skill := clampf(float(profile.get("skill",34.0)),0.0,99.0)
	var preferred := str(profile.get("preferred_role","RIFLER"))
	var mastery := float(profile.get("role_skills",{}).get(preferred,skill))
	var ability := clampf(skill+clampf((mastery-skill)*0.20,-3.0,3.0),0.0,99.0)
	var target := skill_elo(ability)
	var reference: Dictionary = profile.get("reference_stats",{})
	# Keep public streamer ratings recognizable, but never let raw external
	# numbers overwhelm the in-game ability scale.
	if int(reference.get("seed_elo",0))>0:
		var external := int(reference["seed_elo"])
		target += clampi(roundi(float(external-target)*0.35),-350,350)
	var jitter := posmod((str(profile.get("id",""))+"/elo-v2").hash(),181)-90
	return clampi(target+jitter,FLOOR,int(ELO_ANCHORS[-1]))

static func legacy_rating(profile: Dictionary, season_reset: bool) -> int:
	var old := maxi(FLOOR,int(profile.get("elo",650)))
	# Preserve deliberate low-rating alt/smurf and bought-account mechanics.
	if bool(profile.get("account_buyer",false)) or Special.is_identity(str(profile.get("id",""))):
		return old
	var target := target_rating(profile)
	if season_reset:
		target = mini(target,3000)
	var gap := target-old
	var change := clampi(maxi(0,absi(gap)-LEGACY_TOLERANCE),0,LEGACY_MAX_CHANGE)
	return maxi(FLOOR,old+change*(1 if gap>0 else -1))

static func seed_profile(profile: Dictionary) -> void:
	var rating := Special.START_ELO if Special.is_identity(str(profile.get("id",""))) else target_rating(profile)
	profile["elo"] = rating
	if profile.get("career_life",{}) is Dictionary and not profile.get("career_life",{}).is_empty():
		profile["career_life"]["peak_elo"] = rating
	if profile.has("peak_elo"):
		profile["peak_elo"] = rating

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
