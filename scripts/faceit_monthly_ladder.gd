extends RefCounted
# Calendar-month qualification; prize positions are ordered by main-account Elo.
const Dates = preload("res://scripts/career_dates.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")
const Contract = preload("res://scripts/career_contract_data.gd")
const PRIZES := [250,180,120,90,75,60,45,35,25,20]
const MIN_MATCHES := 10

static func month(day: int) -> int:
	var date := Dates.date(maxi(1,day))
	return int(date["year"])*12+int(date["month"])-1

static func month_text(key: int) -> String:
	return "%04d-%02d"%[floori(float(key)/12.0),posmod(key,12)+1]

static func state(c: Dictionary) -> Dictionary:
	if not c.get("monthly_faceit_ladder") is Dictionary:
		c["monthly_faceit_ladder"]={"months":{},"archive":{},"closed_through":-1,"income":0}
	var s: Dictionary=c["monthly_faceit_ladder"]
	for key in ["months","archive"]:
		if not s.get(key) is Dictionary: s[key]={}
	if not s.has("closed_through"): s["closed_through"]=-1
	if not s.has("income"): s["income"]=0
	return s

static func npc_eligible(p: Dictionary) -> bool:
	return not p.is_empty() and not p.has("retired_day") and not bool(p.get("retired",false)) and not bool(p.get("faceit_no_account",false)) and str(p.get("career_life",{}).get("club","")).is_empty()

static func human_eligible(c: Dictionary) -> bool:
	return c.get("pro_career",{}).get("contract",{}).is_empty() and Accounts.state(c)["own"].has("main")

static func points(row: Dictionary) -> int:
	return int(row.get("played",0))+2*int(row.get("wins",0))

# Serial comes only from the actual shared match archive. A repeated or older
# settlement cannot add points; no history reconstruction or prehistory awards.
static func record(c: Dictionary,p: Dictionary,id: String,won: bool,day: int,match_id: String) -> bool:
	if day<1 or not match_id.is_valid_int() or int(match_id)<=0: return false
	var name: String
	var elo: int
	if id=="you":
		if not human_eligible(c) or Accounts.active_id(c)!="main" or not Accounts.signed_in(c): return false
		name=Accounts.nickname(c)
		elo=int(c.get("elo",650))
	else:
		if id!=str(p.get("id","")) or not npc_eligible(p): return false
		name=str(p.get("faceit_name",p.get("name",id)))
		elo=int(p.get("elo",650))
	if Moderation.banned(c,id,day): return false
	var s:=state(c)
	var key:=month(day)
	if key<=int(s["closed_through"]): return false
	var k:=str(key)
	if not s["months"].has(k): s["months"][k]={}
	var rows: Dictionary=s["months"][k]
	var row: Dictionary=rows.get(id,{"id":id,"played":0,"wins":0,"serial":0})
	var serial:=int(match_id)
	if serial<=int(row["serial"]): return false
	row["name"]=name
	row["elo"]=elo
	row["played"]=int(row["played"])+1
	row["wins"]=int(row["wins"])+int(won)
	row["serial"]=serial
	rows[id]=row
	return true

static func standings(c: Dictionary,key: int,day: int) -> Array:
	var rows: Dictionary=state(c)["months"].get(str(key),{})
	var result: Array=[]
	var live_rating := key==month(day) and day>=int(c.get("day",day))-1
	var active := {}
	for p in c.get("faceit_players",[]):
		if npc_eligible(p): active[str(p["id"])]=p
	for id in rows:
		if id=="you":
			if not human_eligible(c): continue
		elif not active.has(id): continue
		if Moderation.banned(c,str(id),day): continue
		var row: Dictionary=rows[id].duplicate()
		if int(row["played"])<MIN_MATCHES: continue
		if live_rating:
			row["elo"]=int(Accounts.primary(c,"elo",row.get("elo",650))) if id=="you" else int(active[id].get("elo",row.get("elo",650)))
		result.append(row)
	result.sort_custom(func(a,b):
		if int(a["elo"])!=int(b["elo"]): return int(a["elo"])>int(b["elo"])
		return str(a["id"])<str(b["id"]))
	for i in range(result.size()):
		result[i]["rank"]=i+1
		result[i]["prize"]=int(PRIZES[i]) if i<PRIZES.size() else 0
	return result

# Called before the next day's world simulation. NPC Chronicle income is paid
# through the existing wallet delta ledger; never credit it twice.
static func close_before(c: Dictionary,day: int) -> void:
	var s:=state(c)
	var current:=month(day)
	var previous:=current-1
	if day>1 and month(day-1)!=current and previous>int(s["closed_through"]) and not s["months"].has(str(previous)) and not s["archive"].has(str(previous)):
		s["months"][str(previous)]={}
	var keys: Array=s["months"].keys()
	keys.sort_custom(func(a,b):return int(a)<int(b))
	for k in keys:
		var key:=int(k)
		if key>=current: continue
		if key<=int(s["closed_through"]) or s["archive"].has(k):
			s["months"].erase(k)
			continue
		var ranked:=standings(c,key,day-1)
		var top:=ranked.slice(0,PRIZES.size())
		var personal: Dictionary=s["months"][k].get("you",{}).duplicate(true)
		if not personal.is_empty():
			personal["rank"]=0
			personal["prize"]=0
			if key==current-1 and day>=int(c.get("day",day)):
				personal["elo"]=int(Accounts.primary(c,"elo",personal.get("elo",650)))
		for row in ranked:
			if row["id"]=="you": personal=row.duplicate(true); break
		var paid:=0
		for row in top:
			var id:=str(row["id"])
			var prize:=int(row["prize"])
			if id=="you":
				var wallet:=Contract.state(c)
				wallet["balance"]=int(wallet["balance"])+prize
				s["income"]=int(s["income"])+prize
				load("res://scripts/player_mail.gd").send(c,"monthly-ladder/"+k,"INFO","FACEIT","MONTHLY LADDER", "%s · #%d · $%d"%[month_text(key),int(row["rank"]),prize])
				paid+=prize
			else:
				var p:=Accounts.owner(c,id)
				if Chronicle.prize(p,day,"monthly-ladder/"+k,prize): paid+=prize
		s["archive"][k]={"top":top,"own":personal,"eligible":ranked.size(),"paid":paid,"ranking":"elo"}
		s["months"].erase(k)
	s["closed_through"]=maxi(int(s["closed_through"]),current-1)
