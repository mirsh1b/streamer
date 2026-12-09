extends RefCounted
# Fictional career-only cases. A draw is settled once, before cosmetic animation.
const Catalog = preload("res://scripts/skin_catalog.gd")
const History = preload("res://scripts/skin_market_history.gd")
const LABELS := ["Базовый","Соревновательный","Премиальный"]
const LABELS_EN := ["Basic","Competitive","Premium"]
const ODDS := [8000,1600,320,60,20]
const MAX_DAILY := 3
const MAX_ITEMS := 100
static var _pools: Array = []
static var _meta: Dictionary = {}
static var _case_for: Dictionary = {}

static func _tier(row: Dictionary) -> int:
	match str(row.get("rarity","")):
		"Экстраординарное": return 4
		"Тайное": return 3
		"Засекреченное": return 2
		"Запрещённое": return 1
		"Контрабанда": return -1
		_: return 0

static func _prepare() -> void:
	if not _pools.is_empty(): return
	var groups: Array = [[],[],[],[],[]]
	for row in Catalog.ITEMS:
		var id := str(row["id"])
		_meta[id]=row
		var tier := _tier(row)
		if tier>=0: groups[tier].append(row)
	_pools=[[[],[],[],[],[]],[[],[],[],[],[]],[[],[],[],[],[]]]
	for tier in range(5):
		var rows: Array=groups[tier]
		rows.sort_custom(func(a,b): return int(a["price"])<int(b["price"]) if int(a["price"])!=int(b["price"]) else str(a["id"])<str(b["id"]))
		for i in range(rows.size()):
			var idx := mini(2,floori(float(i)*3.0/float(rows.size())))
			var id := str(rows[i]["id"])
			_pools[idx][tier].append(id)
			_case_for[id]=idx

static func ensure(s: Dictionary) -> void:
	if not s.get("case_minted") is Dictionary: s["case_minted"]={}
	if not s.get("case_last") is Dictionary: s["case_last"]={}
	for key in ["case_total","case_npc","case_spent","case_player_day","case_player_count","case_player_total","case_player_spent"]:
		if not s.has(key): s[key]=0

static func quote(s: Dictionary,id: String) -> int:
	_prepare()
	var prices: Dictionary=s.get("prices",{})
	if prices.has(id): return maxi(1,int(prices[id]))
	return maxi(1,int(_meta.get(id,{}).get("price",1)))

static func pool(index: int,tier: int) -> Array:
	_prepare()
	if index<0 or index>=3 or tier<0 or tier>=5: return []
	return _pools[index][tier].duplicate()

static func price(s: Dictionary,index: int) -> int:
	_prepare()
	if index<0 or index>=3: return 0
	var expected := 0.0
	for tier in range(5):
		var ids: Array=_pools[index][tier]
		if ids.is_empty(): return 0
		var sum := 0
		for id in ids: sum+=quote(s,str(id))
		expected+=float(sum)/float(ids.size())*float(ODDS[tier])/10000.0
	return maxi(250,ceili(expected*1.35/50.0)*50)

static func remaining(c: Dictionary) -> int:
	var s: Dictionary=c.get("skin_market",{})
	return MAX_DAILY if int(s.get("case_player_day",0))!=int(c.get("day",1)) else maxi(0,MAX_DAILY-int(s.get("case_player_count",0)))

static func _main(c: Dictionary) -> bool:
	return str(c.get("faceit_accounts",{}).get("active","main"))=="main"

static func _roll(index: int,rng: RandomNumberGenerator) -> Dictionary:
	_prepare()
	if index<0 or index>=3: return {}
	var ticket := rng.randi_range(1,10000)
	var tier := 0
	while tier<4 and ticket>int(ODDS[tier]):
		ticket-=int(ODDS[tier])
		tier+=1
	var ids: Array=_pools[index][tier]
	if ids.is_empty(): return {}
	return {"id":str(ids[rng.randi_range(0,ids.size()-1)]),"tier":tier}

static func _settle(s: Dictionary,ids: Array,index: int,cost: int,rng: RandomNumberGenerator,day: int,owner: String) -> Dictionary:
	if ids.size()>=MAX_ITEMS or cost<=0 or index<0 or index>=3: return {}
	# Check every possible duplicate payout before drawing. Never reject a
	# rare result selectively after rolling when the exchange is low on cash.
	_prepare()
	var available := int(s.get("treasury",0))+cost
	if available<1000000:
		for raw in ids:
			var key := str(raw)
			if int(_case_for.get(key,-1))==index and floori(float(quote(s,key))*0.95)>available: return {}
	var out := _roll(index,rng)
	if out.is_empty(): return {}
	var id := str(out["id"])
	var duplicate := ids.has(id)
	var payout := floori(float(quote(s,id))*0.95) if duplicate else 0
	s["treasury"]=int(s["treasury"])+cost-payout
	s["case_minted"][id]=int(s["case_minted"].get(id,0))+1
	s["case_total"]=int(s["case_total"])+1
	s["case_spent"]=int(s["case_spent"])+cost
	if duplicate:
		# Current inventory format is one copy per skin ID. A duplicate is
		# sold to the exchange at the usual fee, never deleted or rerolled.
		s["stock"][id]=int(s["stock"].get(id,0))+1
		s["flow"][id]=int(s["flow"].get(id,0))-1
	else: ids.append(id)
	out.merge({"case":index,"cost":cost,"payout":payout,"duplicate":duplicate,"day":day,"owner":owner,"value":quote(s,id)})
	return out

static func open_player(c: Dictionary,index: int,expected: int) -> Dictionary:
	if not _main(c) or remaining(c)<=0 or not c.get("skin_market") is Dictionary: return {}
	var s: Dictionary=c["skin_market"]
	var cost := price(s,index)
	if cost<=0 or cost!=expected or int(c.get("pro_career",{}).get("balance",0))<cost: return {}
	ensure(s)
	var ids: Array=s.get("own",[])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var day := int(c.get("day",1))
	var result := _settle(s,ids,index,cost,rng,day,"you")
	if result.is_empty(): return {}
	c["pro_career"]["balance"]=int(c["pro_career"]["balance"])-cost+int(result["payout"])
	if int(s["case_player_day"])!=day:
		s["case_player_day"]=day
		s["case_player_count"]=0
	s["case_player_count"]=int(s["case_player_count"])+1
	s["case_player_total"]=int(s["case_player_total"])+1
	s["case_player_spent"]=int(s["case_player_spent"])+cost
	s["case_last"]=result.duplicate(true)
	History.record(s,{"day":day,"owner":"you","id":result["id"],"amount":cost,"buy":true,"case":index,"payout":result["payout"]})
	return result

static func open_npc(s: Dictionary,f: Dictionary,index: int,rng: RandomNumberGenerator,day: int,owner: String) -> Dictionary:
	var cost := price(s,index)
	return _open_npc_at_price(s,f,index,cost,rng,day,owner)

static func _open_npc_at_price(s: Dictionary,f: Dictionary,index: int,cost: int,rng: RandomNumberGenerator,day: int,owner: String) -> Dictionary:
	if cost<=0 or int(f["balance"])-int(f.get("reserve",0))<cost: return {}
	var result := _settle(s,f["ids"],index,cost,rng,day,owner)
	if result.is_empty(): return {}
	var payout := int(result["payout"])
	f["balance"]=int(f["balance"])-cost+payout
	f["spent_skin"]=int(f["spent_skin"])+cost
	f["sold_skin"]=int(f["sold_skin"])+payout
	f["case_count"]=int(f.get("case_count",0))+1
	f["case_spent"]=int(f.get("case_spent",0))+cost
	if not bool(result["duplicate"]):
		var id := str(result["id"])
		f["costs"][id]=cost
		f["value"]=int(f["value"])+int(result["value"])
	s["case_npc"]=int(s["case_npc"])+1
	return result

static func maybe_open(s: Dictionary,f: Dictionary,p: Dictionary,day: int,rng: RandomNumberGenerator) -> Dictionary:
	if day<int(f.get("case_next",0)) or f["ids"].size()>=mini(MAX_ITEMS,int(f.get("collection_goal",10))): return {}
	var spare := int(f["balance"])-int(f.get("reserve",0))
	if spare<2500: return {}
	var style := str(f.get("style",""))
	var chance := 0.075 if style=="SPENDER" else (0.045 if style=="COLLECTOR" else (0.025 if style=="TRADER" else 0.008))
	if rng.randf()>=chance: return {}
	var index := 0 if spare<18000 else rng.randi_range(0,2)
	var cost := price(s,index)
	var fraction := 0.16 if style=="SPENDER" else (0.12 if style=="COLLECTOR" else 0.08)
	if cost>floori(float(spare)*fraction): return {}
	var result := _open_npc_at_price(s,f,index,cost,rng,day,str(p["id"]))
	if not result.is_empty(): f["case_next"]=day+rng.randi_range(35,90)
	return result
