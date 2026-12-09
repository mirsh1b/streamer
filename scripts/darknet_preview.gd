extends RefCounted

# Read-only projection of real career records. A weekly intention is not a
# published listing, and neither a draft nor an estimate authorizes a payment.
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Market = preload("res://scripts/faceit_account_market.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const AntiCheat = preload("res://scripts/faceit_anticheat.gd")
const SECTIONS := ["market","sell","boost","boosters","deals","messages","risks"]

static func alias(owner: String) -> String:
	return "anon_" + ("darknet-fiction-v1/"+owner).sha256_text().substr(0,8)

static func metrics(history: Array) -> Dictionary:
	var kills := 0
	var deaths := 0
	var rounds := 0
	var damage := 0
	var wins := 0
	var played := 0
	var damage_rows := 0
	for raw in history:
		if not raw is Dictionary: continue
		var row: Dictionary = raw
		kills += maxi(0,int(row.get("kills",0)))
		deaths += maxi(0,int(row.get("deaths",0)))
		if row.has("damage") and int(row.get("rounds",0))>0:
			damage += maxi(0,int(row["damage"]))
			rounds += int(row["rounds"])
			damage_rows += 1
		if row.has("won"):
			played += 1
			if bool(row["won"]): wins += 1
	return {"kd":"%.2f"%(float(kills)/deaths) if deaths>0 else "—","adr":"%.1f"%(float(damage)/rounds) if damage_rows>0 and rounds>0 else "—","wr":"%.0f%%"%(100.0*wins/played) if played>0 else "—"}

static func own_accounts(c: Dictionary) -> Array:
	var result: Array = []
	var state := Accounts.state(c)
	for key in state["own"]:
		var id := str(key)
		var row: Dictionary = state["own"][key]
		var history: Array = Accounts.value(c,id,"faceit_history",[])
		var data := {"id":id,"name":str(row.get("name",id)),"elo":int(Accounts.value(c,id,"elo",650)),"matches":int(Accounts.value(c,id,"matches",0)),"created":int(row.get("created",c.get("day",1))),"faceit_history":history,"faceit_social":Accounts.value(c,id,"faceit_social",{}),"locked":bool(row.get("locked",false)),"active":id==state["active"]}
		data["quote"] = Market.quote(data,int(c.get("day",1))) if not Moderation.banned(c,"you") and not data["locked"] else 0
		result.append(data)
	return result

# Do not expose raw match rows: they include names, account IDs and news snapshots.
static func public_history(history: Array) -> Array:
	var result: Array = []
	for raw in history.slice(maxi(0,history.size()-20)):
		if not raw is Dictionary: continue
		var row := {}
		for key in ["kills","deaths","rounds","damage","rating","headshots","won","map","score"]:
			if raw.has(key): row[key]=raw[key]
		result.append(row)
	return result

static func offers(c: Dictionary) -> Array:
	var result: Array = []
	var day := int(c.get("day",1))
	var intentions: Dictionary = c.get("faceit_account_economy",{}).get("intentions",{})
	var people := {}
	for p in c.get("faceit_players",[]):
		people[str(p.get("id",""))]=p
	var aliases: Dictionary = c.get("faceit_accounts",{}).get("npc",{})
	for owner in intentions:
		var intent: Dictionary = intentions[owner]
		if intent.get("kind","")!="SELL" or not people.has(owner): continue
		var p: Dictionary = people[owner]
		if p.has("retired_day") or AntiCheat.protected_identity(p) or Moderation.banned(c,str(owner)): continue
		var id := str(intent.get("account_id",""))
		var source: Dictionary = p if id==str(owner) else aliases.get(id,{})
		if source.is_empty() or (id!=str(owner) and str(source.get("owner",""))!=str(owner)) or bool(source.get("locked",false)) or Moderation.banned(c,id): continue
		var price := Market.quote(source,day)
		if price<=0: continue
		var history := public_history(source.get("history",[]))
		result.append({"lot":("darknet-lot/"+id).sha256_text().substr(0,10),"seller":alias(str(owner)),"elo":int(source.get("elo",650)),"matches":int(source.get("matches",0)),"created":int(source.get("created",source.get("joined",day))),"history":history,"price":price})
	result.sort_custom(func(a: Dictionary,b: Dictionary):return int(a["price"])>int(b["price"]) if int(a["price"])!=int(b["price"]) else str(a["lot"])<str(b["lot"]))
	return result

static func boost_interest(c: Dictionary) -> Array:
	var result: Array = []
	var people := {}
	for p in c.get("faceit_players",[]): people[str(p.get("id",""))]=p
	var intents: Dictionary = c.get("faceit_account_economy",{}).get("intentions",{})
	for owner in intents:
		var row: Dictionary = intents[owner]
		if row.get("kind","")!="BOOST" or not people.has(owner): continue
		var p: Dictionary = people[owner]
		if p.has("retired_day") or AntiCheat.protected_identity(p) or Moderation.banned(c,str(owner)): continue
		var budget := mini(int(row.get("budget",0)),int(Market.funds(c,str(owner))["available"]))
		if budget<=0: continue
		result.append({"buyer":alias(str(owner)),"budget":budget})
	return result

static func boost_quote(from_elo: int, target: int) -> int:
	if from_elo<400 or target<=from_elo or target>5000: return 0
	var cents := 0
	for e in range(from_elo,target):
		var rate := 3 if e<1000 else (4 if e<1500 else (7 if e<2000 else (10 if e<2500 else (16 if e<3000 else (27 if e<3500 else 45)))))
		cents += rate
	return maxi(1,ceili(float(cents)/100.0))

static func drafts(c: Dictionary) -> Dictionary:
	var data: Variant = c.get("darknet_drafts",{})
	return data if data is Dictionary else {}

static func change_draft(c: Dictionary, kind: String, account: String, amount: int, persist: Callable, remove: bool = false) -> bool:
	if not kind in ["sale","boost"] or Accounts.session_busy(c) or not persist.is_valid(): return false
	var next := drafts(c).duplicate(true)
	var rows: Dictionary = next.get(kind,{}) if next.get(kind,{}) is Dictionary else {}
	if remove:
		if not rows.has(account): return false
		rows.erase(account)
	else:
		var selected := {}
		for row in own_accounts(c):
			if row["id"]==account: selected=row; break
		if selected.is_empty() or int(selected["quote"])<=0: return false
		if kind=="sale" and (amount<1 or amount>10000000): return false
		if kind=="boost" and (amount-int(selected["elo"])>1000 or boost_quote(int(selected["elo"]),amount)<=0): return false
		rows[account]={"amount":amount,"day":int(c.get("day",1)),"elo":int(selected["elo"])}
	next[kind]=rows
	var staged := c.duplicate()
	staged["darknet_drafts"]=next
	if not bool(persist.call(staged)): return false
	c["darknet_drafts"]=next
	return true
