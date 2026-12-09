extends RefCounted
# Collection ownership is separate from matchmaking/skill and FACEIT aliases.
const Catalog = preload("res://scripts/skin_catalog.gd")
const Data = preload("res://scripts/game_data.gd")
const CAP := 2.5
const MAX_ITEMS := 100
static var _items: Dictionary = {}
static var _tiers: Dictionary = {}

static func item(id: String) -> Dictionary:
	if _items.is_empty():
		for row in Catalog.ITEMS:
			_items[str(row["id"])] = row
	return _items.get(id, {})

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("skin_market",{}) if c.get("skin_market",{}) is Dictionary else {}
	if not s.get("own") is Array: s["own"] = []
	if not s.get("npc") is Dictionary: s["npc"] = {}
	c["skin_market"] = s
	return s

static func clean(raw: Variant) -> Array:
	var result: Array = []
	if raw is Array:
		for id in raw:
			if id is String and not item(id).is_empty() and not result.has(id):
				result.append(id)
				if result.size() >= MAX_ITEMS: break
	return result

static func value(ids: Array) -> int:
	var total := 0
	for id in ids:
		total += int(item(str(id)).get("price",0))
	return total

static func respect_value(total: int) -> float:
	return clampf(log(1.0+float(maxi(total,0))/3000.0)*0.68,0.0,CAP)

static func wallet(c: Dictionary) -> int:
	var pro: Variant = c.get("pro_career",{})
	return maxi(0,int(pro.get("balance",0))) if pro is Dictionary else 0

static func buy(c: Dictionary, id: String) -> bool:
	var row := item(id)
	var s := state(c)
	var ids := clean(s["own"])
	var price := int(row.get("price",0))
	if price<=0 or ids.has(id) or ids.size()>=MAX_ITEMS or wallet(c)<price: return false
	var pro: Dictionary = c["pro_career"]
	pro["balance"] = wallet(c)-price
	ids.append(id)
	s["own"] = ids
	return true

static func sell_price(id: String) -> int:
	return floori(float(item(id).get("price",0))*0.95)

static func sell(c: Dictionary, id: String) -> bool:
	var s := state(c)
	var ids := clean(s["own"])
	if not ids.has(id) or sell_price(id)<=0: return false
	if not c.get("pro_career") is Dictionary: c["pro_career"] = {}
	var pro: Dictionary = c["pro_career"]
	pro["balance"] = wallet(c)+sell_price(id)
	ids.erase(id)
	s["own"] = ids
	return true

static func _club_tier(c: Dictionary, tag: String) -> int:
	if tag.is_empty(): return -1
	var club: Dictionary = c.get("club_market",{}).get("clubs",{}).get(tag,{})
	if club.has("tier"): return clampi(int(club["tier"]),0,2)
	if _tiers.is_empty():
		for div in Data.scene_rosters():
			for row in div["teams"]:
				_tiers[str(row["tag"])] = ["T3","T2","T1"].find(str(div["tier"]))
	return int(_tiers.get(tag,-1))

static func budget(c: Dictionary, p: Dictionary) -> int:
	var id := str(p.get("id",""))
	if id.is_empty() or id=="you" or id.begins_with("npc_alt_") or bool(p.get("is_alias",false)): return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("skin-wealth-v1:"+id)
	var life: Dictionary = p.get("career_life",{})
	var tag := str(life.get("club",""))
	var tier := _club_tier(c,tag)
	var ledger: Dictionary = p.get("career_chronicle",{})
	var earned := maxi(0,int(ledger.get("wages",0)))+maxi(0,int(ledger.get("prizes",0)))
	var daily := 0
	var club: Dictionary = c.get("club_market",{}).get("clubs",{}).get(tag,{})
	for deal in club.get("roster",[]):
		if str(deal.get("id",""))==id:
			daily = maxi(0,int(deal.get("daily",0)))
			break
	var base := 0.0
	if tier>=0:
		base = float([3500,18000,65000][tier])
		if daily>0: base *= clampf(float(daily)/float([20,100,300][tier]),0.55,1.5)
		if club.has("cash"):
			base *= clampf(float(club["cash"])/float([40000,200000,700000][tier]),0.55,1.35)
	else:
		base = clampf((float(p.get("elo",650))-400.0)*0.85,0.0,2700.0)
	# Many pros are not collectors; a small minority spend heavily.
	var taste := rng.randf_range(0.12,1.15)
	if rng.randf()<0.08: taste *= 2.6
	if rng.randf()<0.16: taste *= 0.08
	return clampi(roundi((base+float(earned)*0.10)*taste),0,350000)

static func _npc_inventory(c: Dictionary, p: Dictionary) -> Array:
	var id := str(p.get("id",""))
	if id.is_empty() or id.begins_with("npc_alt_") or bool(p.get("is_alias",false)): return []
	var s := state(c)
	var records: Dictionary = s["npc"]
	var day := int(c.get("day",1))
	var saved: Dictionary = records.get(id,{}) if records.get(id,{}) is Dictionary else {}
	if saved.has("ids") and day<int(saved.get("next_day",0)):
		return saved["ids"] if saved["ids"] is Array else []
	var ids := clean(saved.get("ids",[]))
	var cap := budget(c,p)
	var remaining := maxi(0,cap-value(ids))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("skin-collection-v1:"+id)
	var candidates: Array = []
	for row in Catalog.ITEMS:
		var price := int(row["price"])
		var preference := rng.randf_range(0.65,1.45)
		if str(row["weapon"])=="AWP" and str(p.get("preferred_role",""))=="AWP": preference *= 1.65
		candidates.append({"id":str(row["id"]),"score":float(price)*preference})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["score"])>float(b["score"]))
	# Existing collections are never removed on transfer, retirement or load.
	var limit := 2+rng.randi_range(0,6)+clampi(floori(float(cap)/15000.0),0,9)
	for candidate in candidates:
		var key := str(candidate["id"])
		var price := int(item(key)["price"])
		if ids.size()>=limit: break
		if not ids.has(key) and price<=remaining:
			ids.append(key)
			remaining -= price
	records[id] = {"ids":ids,"next_day":day+30}
	return ids

static func inventory(c: Dictionary,p: Dictionary, public_view: bool = true) -> Array:
	if str(p.get("id","you"))=="you":
		if public_view and str(c.get("faceit_accounts",{}).get("active","main"))!="main": return []
		return clean(state(c)["own"])
	return _npc_inventory(c,p).duplicate()

static func bonus(c: Dictionary,p: Dictionary,public_view: bool = true) -> float:
	return respect_value(value(inventory(c,p,public_view)))
