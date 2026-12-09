extends RefCounted

# Compact sparse calendar buckets, one per active identity/day. Lifetime
# totals stay in their original ledgers. Only the rolling year is retained.
const DAYS := 365

static func bucket(state: Dictionary,id: String,day: int) -> Dictionary:
	if not state.get("profile_days") is Dictionary:
		state["profile_days"] = {}
	var ledger: Dictionary = state["profile_days"]
	var book: Dictionary = ledger.get(id,{"since":day,"last":-1,"days":{}})
	var days: Dictionary = book["days"]
	if int(book["last"])!=day:
		for key in days.keys():
			if int(key)<day-DAYS+1: days.erase(key)
		book["last"] = day
	var key := str(day)
	var entry: Dictionary = days.get(key,{})
	days[key] = entry
	ledger[id] = book
	return entry

static func report(state: Dictionary,id: String,day: int,period: int) -> Dictionary:
	var book: Dictionary = state.get("profile_days",{}).get(id,{})
	var result := {}
	for key in book.get("days",{}):
		if int(key)>=day-period+1 and int(key)<=day:
			result[key] = book["days"][key]
	return {"days":result,"since":int(book.get("since",0))}

static func dm(state: Dictionary,id: String,day: int,weapon: String,count: Array,minutes: int) -> void:
	var entry := bucket(state,id,day)
	var weapons: Dictionary = entry.get("weapons",{})
	var values: Array = weapons.get(weapon,[0,0,0,0])
	values[0] += minutes
	for i in range(3): values[i+1] += int(count[i])
	weapons[weapon] = values
	entry["weapons"] = weapons

static func dm_best(state: Dictionary,id: String,day: int,record: Dictionary) -> void:
	var entry := bucket(state,id,day)
	var best: Dictionary = entry.get("best",{})
	if best.is_empty() or int(record["k"])>int(best["k"]):
		entry["best"] = record.duplicate()

static func duel(state: Dictionary,id: String,day: int,mode: String,won: bool,peak: int) -> void:
	var entry := bucket(state,id,day)
	entry["played"] = int(entry.get("played",0))+1
	entry["wins"] = int(entry.get("wins",0))+int(won)
	entry["peak"] = maxi(int(entry.get("peak",0)),peak)
	if mode.is_empty(): return
	var modes: Dictionary = entry.get("modes",{})
	var values: Array = modes.get(mode,[0,0])
	values[0] += 1
	values[1] += int(won)
	modes[mode] = values
	entry["modes"] = modes

static func cup(state: Dictionary,id: String,day: int,won: bool,prize: int) -> void:
	var entry := bucket(state,id,day)
	entry["titles"] = int(entry.get("titles",0))+int(won)
	entry["prize"] = int(entry.get("prize",0))+prize
