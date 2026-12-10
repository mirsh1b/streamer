extends RefCounted

# Exact encounter sampler. The slice freezes each participant's mechanics,
# rhythm and contact weights before any combat event; only counts change.
static func hit_chance(p: float, other: float, population: int) -> float:
	var gap := p-other
	var clear := 1.0/(1.0+exp(-gap/25.0))
	var messy := 1.0/(1.0+exp(-gap/110.0))
	var contested := lerpf(0.45,0.55,clampf(float(population-2)/18.0,0.0,1.0))
	return lerpf(clear,messy,contested)

static func roll(rows: Array, fluctuating: Dictionary, prefix: Array[float], weights: Array[float], total_weight: float, events: int, rng: RandomNumberGenerator, counts: Dictionary, connected: bool, encounters: Dictionary, slice_pairs: Dictionary) -> void:
	var n := rows.size()
	if n<2 or events<=0: return
	var ids: Array = []
	var powers := PackedFloat64Array()
	var headshots := PackedFloat64Array()
	var counters: Array = []
	var tilts: Array[bool] = []
	for row in rows:
		var id: Variant = row["id"]
		ids.append(id)
		powers.append(float(fluctuating[id]))
		headshots.append(clampf(float(row["hs_rate"])+float(row.get("rhythm",{}).get("modifier",0.0))*0.002,0.03,0.90))
		counters.append(counts[id])
		tilts.append(row.get("habit","")=="TILT")
	# Lazy directed-pair cache: short slices need not calculate unused pairs.
	# Float64 preserves the original arithmetic, including asymmetric rounding.
	var chances := PackedFloat64Array()
	chances.resize(n*n)
	chances.fill(-1.0)
	for i in range(events):
		var a := clampi(prefix.bsearch(rng.randf()*total_weight,false),0,n-1)
		var value := rng.randf()*(total_weight-weights[a])
		var left := prefix[a]-weights[a]
		if value>=left: value+=weights[a]
		var b := clampi(prefix.bsearch(value,false),0,n-1)
		if b==a: b=(a+1)%n
		var pair := a*n+b
		var chance := chances[pair]
		if chance<0.0:
			chance=hit_chance(powers[a],powers[b],n)
			chances[pair]=chance
		var winner := a if rng.randf()<chance else b
		var loser := b if winner==a else a
		var won: Array = counters[winner]
		var lost: Array = counters[loser]
		won[0]+=1
		lost[1]+=1
		if tilts[winner]: rows[winner]["death_streak"]=0
		if tilts[loser]:
			var row: Dictionary=rows[loser]
			row["death_streak"]=int(row.get("death_streak",0))+1
			row["worst_streak"]=maxi(int(row.get("worst_streak",0)),int(row["death_streak"]))
		won[2]+=int(rng.randf()<headshots[winner])
		if connected and (ids[winner]=="you" or ids[loser]=="you"):
			var contact := str(ids[loser] if ids[winner]=="you" else ids[winner])
			var encounter: Dictionary = encounters.get(contact,{"wins":0,"losses":0})
			var result_key := "wins" if ids[winner]=="you" else "losses"
			encounter[result_key]=int(encounter[result_key])+1
			encounters[contact]=encounter
			var own_win := int(ids[winner]=="you")
			var entry: Array=slice_pairs.get(contact,[0,0])
			entry[0]=int(entry[0])+own_win
			entry[1]=int(entry[1])+1-own_win
			slice_pairs[contact]=entry
