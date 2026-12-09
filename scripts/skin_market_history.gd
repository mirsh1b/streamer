extends RefCounted
# Compact, bounded actual end-of-day quotes and the player's own transactions.
const MAX_DAYS := 30
const MAX_TRADES := 60
const MAX_FAVORITES := 300

static func ensure(s: Dictionary) -> void:
	if not s.get("price_history") is Dictionary: s["price_history"]={}
	if not s.get("favorites") is Array: s["favorites"]=[]
	if not s.get("player_history") is Array:
		s["player_history"]=[]
		for raw in s.get("recent",[]):
			if raw is Dictionary and _personal(raw):
				s["player_history"].append(raw.duplicate(true))
				if s["player_history"].size()>=MAX_TRADES: break

static func _personal(entry: Dictionary) -> bool:
	return str(entry.get("owner",""))=="you" or str(entry.get("seller",""))=="you"

static func record(s: Dictionary,entry: Dictionary) -> void:
	if not _personal(entry): return
	ensure(s)
	s["player_history"].push_front(entry.duplicate(true))
	if s["player_history"].size()>MAX_TRADES: s["player_history"].pop_back()

static func capture(s: Dictionary,id: String,day: int,amount: int) -> void:
	var all: Dictionary = s["price_history"]
	var series: Array = all.get(id,[])
	if not series.is_empty() and int(series[-1][0])>=day: return
	series.append([day,amount])
	if series.size()>MAX_DAYS: series.pop_front()
	all[id]=series

static func quotes(c: Dictionary,id: String) -> Array:
	var raw: Variant = c.get("skin_market",{}).get("price_history",{}).get(id,[])
	return raw.duplicate(true) if raw is Array else []

static func favorite(c: Dictionary,id: String) -> bool:
	return id in c.get("skin_market",{}).get("favorites",[])

static func toggle(s: Dictionary,id: String) -> bool:
	ensure(s)
	var ids: Array = s["favorites"]
	if id in ids:
		ids.erase(id)
		return true
	if ids.size()>=MAX_FAVORITES: return false
	ids.append(id)
	return true

static func popularity(c: Dictionary) -> Dictionary:
	var counts := {}
	for entry in c.get("skin_market",{}).get("recent",[]):
		var id := str(entry.get("id",""))
		counts[id]=int(counts.get(id,0))+1
		var swap := str(entry.get("swap",""))
		if not swap.is_empty(): counts[swap]=int(counts.get(swap,0))+1
	return counts
