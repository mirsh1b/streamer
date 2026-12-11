extends RefCounted

# Exact encounter sampler. The slice freezes each participant's mechanics,
# rhythm and contact weights before any combat event; only counts change.
static func hit_chance(p: float, other: float, population: int) -> float:
	var gap := p-other
	var clear := 1.0/(1.0+exp(-gap/25.0))
	var messy := 1.0/(1.0+exp(-gap/110.0))
	var contested := lerpf(0.45,0.55,clampf(float(population-2)/18.0,0.0,1.0))
	return lerpf(clear,messy,contested)

# Relative stopping power in mixed-loadout encounters. Apply to odds, not
# mechanics: even crowded/spawn-contested fights retain weapon differences.
# Abstract engagement contexts, averaged once per directed pair.
# Same weapon has exactly the original skill-only chance.
const LOADOUT_ODDS := {
	"AK-47":[1.0,1.0,1.0],
	"M4A1-S":[0.94,0.96,0.98],
	"M4A4":[1.04,0.95,0.92],
	"AWP":[0.85,1.55,2.10],
	"Desert Eagle":[0.68,0.52,0.44],
	"USP-S":[0.53,0.36,0.23],
	"Glock-18":[0.56,0.29,0.14]
}
const CONTEXT_WEIGHTS := [0.30,0.50,0.20]

static func weapon_hit_chance(p: float,other: float,population: int,weapon: String,enemy_weapon: String) -> float:
	var base := hit_chance(p,other,population)
	if weapon==enemy_weapon: return base
	var own: Array = LOADOUT_ODDS.get(weapon,LOADOUT_ODDS["AK-47"])
	var enemy: Array = LOADOUT_ODDS.get(enemy_weapon,LOADOUT_ODDS["AK-47"])
	var result := 0.0
	for i in range(CONTEXT_WEIGHTS.size()):
		var adjusted := base*float(own[i])
		result += float(CONTEXT_WEIGHTS[i])*adjusted/(adjusted+(1.0-base)*float(enemy[i]))
	return result

# Fixed reference mechanics, with the same weapon power and actual opponent
# strength used by combat. No player's own skill enters their expectation.
const RANK_REFERENCE_POWER := 65.0

static func ranking_expectation(weapon: String,enemy_weapon: String,enemy_power: float,population: int,weapon_power: Dictionary) -> float:
	return weapon_hit_chance(RANK_REFERENCE_POWER+float(weapon_power.get(weapon,0.0)),enemy_power,population,weapon,enemy_weapon)

static func roll(rows: Array, fluctuating: Dictionary, prefix: Array[float], weights: Array[float], total_weight: float, events: int, rng: RandomNumberGenerator, counts: Dictionary, connected: bool, encounters: Dictionary, slice_pairs: Dictionary, ranking: Variant = null, weapon_power: Dictionary = {}) -> void:
	var n := rows.size()
	if n<2 or events<=0: return
	var ids: Array = []
	var powers := PackedFloat64Array()
	var weapons := PackedStringArray()
	var headshots := PackedFloat64Array()
	var counters: Array = []
	var tilts: Array[bool] = []
	var humans: Array[bool] = []
	var remaining: Array[float] = []
	var left_edges: Array[float] = []
	# Both exclusions depend only on the frozen contact weights.
	for j in range(n):
		remaining.append(total_weight-weights[j])
		left_edges.append(prefix[j]-weights[j])
	for row in rows:
		var id: Variant = row["id"]
		ids.append(id)
		humans.append(id=="you")
		powers.append(float(fluctuating[id]))
		weapons.append(str(row.get("weapon","AK-47")))
		# AWP kills remain predominantly body shots even during a hot streak.
		var sniper := str(row.get("weapon",""))=="AWP"
		var rhythm_scale := 0.0005 if sniper else 0.002
		var hs_max := 0.25 if sniper else 0.90
		headshots.append(clampf(float(row["hs_rate"])+float(row.get("rhythm",{}).get("modifier",0.0))*rhythm_scale,0.03,hs_max))
		counters.append(counts[id])
		tilts.append(row.get("habit","")=="TILT")
	# Lazy directed-pair cache: short slices need not calculate unused pairs.
	# Float64 preserves the original arithmetic, including asymmetric rounding.
	var kills := PackedInt64Array()
	var deaths := PackedInt64Array()
	var hs_counts := PackedInt64Array()
	kills.resize(n)
	deaths.resize(n)
	hs_counts.resize(n)
	var chances := PackedFloat64Array()
	chances.resize(n*n)
	chances.fill(-1.0)
	var rank_enabled := ranking is Dictionary and n>=6
	var contact_counts := PackedInt32Array()
	if rank_enabled: contact_counts.resize(n*n)
	for i in range(events):
		var a := clampi(prefix.bsearch(rng.randf()*total_weight,false),0,n-1)
		var value := rng.randf()*remaining[a]
		var left := left_edges[a]
		if value>=left: value+=weights[a]
		var b := clampi(prefix.bsearch(value,false),0,n-1)
		if b==a: b=(a+1)%n
		var pair := a*n+b
		if rank_enabled: contact_counts[pair]+=1
		var chance := chances[pair]
		if chance<0.0:
			chance=weapon_hit_chance(powers[a],powers[b],n,weapons[a],weapons[b])
			chances[pair]=chance
			chances[b*n+a]=1.0-chance
		var winner := a if rng.randf()<chance else b
		var loser := b if winner==a else a
		kills[winner]+=1
		deaths[loser]+=1
		if tilts[winner]: rows[winner]["death_streak"]=0
		if tilts[loser]:
			var row: Dictionary=rows[loser]
			var streak := int(row.get("death_streak",0))+1
			row["death_streak"]=streak
			row["worst_streak"]=maxi(int(row.get("worst_streak",0)),streak)
		hs_counts[winner]+=int(rng.randf()<headshots[winner])
		if connected and (humans[winner] or humans[loser]):
			var contact := str(ids[loser] if humans[winner] else ids[winner])
			var encounter: Dictionary = encounters.get(contact,{"wins":0,"losses":0})
			var result_key := "wins" if humans[winner] else "losses"
			encounter[result_key]=int(encounter[result_key])+1
			encounters[contact]=encounter
			var own_win := int(humans[winner])
			var entry: Array=slice_pairs.get(contact,[0,0])
			entry[0]=int(entry[0])+own_win
			entry[1]=int(entry[1])+1-own_win
			slice_pairs[contact]=entry
	for j in range(n):
		var counter: Array = counters[j]
		counter[0]+=kills[j]
		counter[1]+=deaths[j]
		counter[2]+=hs_counts[j]

	# Only the optional money ladder consumes this output. No extra RNG calls,
	# and no weapon expectation calculation inside the encounter loop.
	if rank_enabled:
		_rank_samples(ids,powers,weapons,contact_counts,ranking,weapon_power)

static func _rank_samples(ids: Array,powers: PackedFloat64Array,weapons: PackedStringArray,contacts: PackedInt32Array,ranking: Dictionary,weapon_power: Dictionary) -> void:
	var n := ids.size()
	var types := LOADOUT_ODDS.keys()
	var slots := PackedInt32Array()
	for weapon in weapons: slots.append(maxi(0,types.find(weapon)))
	# Reference expectation depends on own weapon type and the actual enemy.
	# Cache at most seven probabilities per enemy, not one per encounter.
	var cache := PackedFloat64Array()
	cache.resize(types.size()*n)
	cache.fill(-1.0)
	var expected := PackedFloat64Array()
	var exposure := PackedFloat64Array()
	expected.resize(n)
	exposure.resize(n)
	for a in range(n):
		for b in range(a+1,n):
			var count := contacts[a*n+b]+contacts[b*n+a]
			if count<=0: continue
			var ab := slots[a]*n+b
			var ba := slots[b]*n+a
			if cache[ab]<0.0: cache[ab]=ranking_expectation(weapons[a],weapons[b],powers[b],n,weapon_power)
			if cache[ba]<0.0: cache[ba]=ranking_expectation(weapons[b],weapons[a],powers[a],n,weapon_power)
			var pa := cache[ab]
			var pb := cache[ba]
			expected[a]+=float(count)*pa
			expected[b]+=float(count)*pb
			exposure[a]+=float(count)*4.0*pa*(1.0-pa)
			exposure[b]+=float(count)*4.0*pb*(1.0-pb)
	for i in range(n): ranking[ids[i]]=[expected[i],exposure[i]]
