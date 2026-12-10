extends RefCounted
const Dates = preload("res://scripts/career_dates.gd")

static func next_saturday(day: int) -> int:
	return day+1+posmod(5-Dates.weekday(day+1),7)

static func human_index(e: Dictionary) -> int:
	var teams: Array = e.get("teams",[])
	for i in range(teams.size()):
		if teams[i].get("key","")=="player": return i
	return -1

static func best_of(e: Dictionary) -> int:
	return 3 if int(e.get("round",0))==1 and int(e.get("final_bo",1))==3 else 1

static func player_reserve(e: Dictionary,day: int) -> int:
	if e.is_empty() or int(e.get("day",-1))!=day: return 0
	var human := human_index(e)
	if human<0: return 0
	if int(e.get("round",0))==1 and not human in e.get("finalists",[]): return 0
	return best_of(e)

static func map_order(maps: Array,seed: int) -> Array:
	var result := maps.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(result.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var old: Variant = result[i]
		result[i]=result[j]
		result[j]=old
	return result

static func series_done(wins_a: int,wins_b: int,bo: int) -> bool:
	return maxi(wins_a,wins_b)>=floori(float(bo)/2.0)+1

static func reserved_mix(e: Dictionary,key: String,day: int) -> bool:
	return not key.is_empty() and int(e.get("day",-1))==day and key in e.get("reserved",{}).values()
