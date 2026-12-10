extends RefCounted
# Separate calendar-month Elo. Only settled ranked maps enter this ledger.
# No historical seed Elo, replayed history, cash/cup maps or hidden bonus points.
const Dates = preload("res://scripts/career_dates.gd")
const Pro = preload("res://scripts/career_contract_data.gd")
const PRIZES := [250,150,100,60,40]
const FUND := 600

static func _new_month(day: int) -> Dictionary:
	var bounds := Dates.month_bounds(day)
	return {"start":bounds.x,"end":bounds.y,"tracked_from":day,"matches":0,"rows":{}}

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("aim_monthly",{}) if c.get("aim_monthly",{}) is Dictionary else {}
	if not s.get("active") is Dictionary or not s["active"].has("start"):
		s["active"] = _new_month(maxi(1,int(c.get("day",1))))
	if not s.get("archives") is Array: s["archives"] = []
	if not s.get("earned") is Dictionary: s["earned"] = {}
	if not s.get("pending") is Dictionary: s["pending"] = {}
	c["aim_monthly"] = s
	return s

static func _row(id: String, nick: String) -> Dictionary:
	return {"id":id,"name":nick,"elo":0,"played":0,"wins":0,"losses":0}

static func standings(active: Dictionary) -> Array:
	var rows: Array = active.get("rows",{}).values()
	rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a["elo"])!=int(b["elo"]): return int(a["elo"])>int(b["elo"])
		# Compare the exact win fractions, not rounded UI percentages.
		var left := int(a["wins"])*int(b["played"])
		var right := int(b["wins"])*int(a["played"])
		if left!=right: return left>right
		if int(a["played"])!=int(b["played"]): return int(a["played"])>int(b["played"])
		return str(a["id"])<str(b["id"]))
	return rows

static func _credit(c: Dictionary,id: String,amount: int,day: int) -> bool:
	if id=="you":
		var wallet := Pro.state(c)
		wallet["balance"] = int(wallet.get("balance",0))+amount
		return true
	# The same physical NPC wallet that holds AIM cup and cash-duel prizes.
	var market: Script = load("res://scripts/skin_market.gd")
	var wallet: Dictionary = c.get("skin_market",{}).get("npc",{}).get(id,{})
	if wallet.is_empty():
		var world: Script = load("res://scripts/faceit_world.gd")
		var profile: Dictionary = world.profile(c,id)
		if profile.is_empty(): return false
		wallet = market._seed(c,market.state(c),profile,day)
	if wallet.is_empty(): return false
	wallet["balance"] = int(wallet.get("balance",0))+amount
	wallet["prizes"] = int(wallet.get("prizes",0))+amount
	return true

static func _settle_pending(c: Dictionary,s: Dictionary,day: int) -> void:
	# A temporarily unavailable archived identity never loses a prize or pays the user instead.
	var pending: Dictionary = s["pending"]
	for key in pending.keys():
		var award: Dictionary = pending[key]
		var id := str(award["id"])
		var amount := int(award["amount"])
		if not _credit(c,id,amount,day): continue
		s["earned"][id] = int(s["earned"].get(id,0))+amount
		for month in s["archives"]:
			if "%d:%s"%[int(month["start"]),id]!=str(key): continue
			if not month.get("paid_days") is Dictionary: month["paid_days"] = {}
			month["paid_days"][id] = day
			break
		pending.erase(key)

static func sync(c: Dictionary,day: int = -1) -> Dictionary:
	var today := int(c.get("day",1)) if day<1 else day
	var s := state(c)
	var active: Dictionary = s["active"]
	var finished: Dictionary = {}
	if today>int(active["end"]):
		var rows := standings(active)
		var snapshot := {"start":active["start"],"end":active["end"],"tracked_from":active["tracked_from"],"matches":active["matches"],"rows":rows.duplicate(true),"fund":0,"awards":{},"paid_days":{},"closed_day":today}
		for i in range(mini(PRIZES.size(),rows.size())):
			var id := str(rows[i]["id"])
			var amount: int = PRIZES[i]
			snapshot["fund"] = int(snapshot["fund"])+amount
			snapshot["awards"][id] = amount
			s["pending"]["%d:%s"%[int(active["start"]),id]] = {"id":id,"amount":amount}
		s["archives"].push_front(snapshot)
		finished = snapshot
		# Final standings are permanent career history, including empty months.
		# Advance the period once, then settle the persistent award queue. Save/load
		# stores both the month and all wallet changes in the same career dictionary.
		s["active"] = _new_month(today)
	if not s["pending"].is_empty(): _settle_pending(c,s,today)
	if not finished.is_empty():
		var rows: Array = finished["rows"]
		var rank := own_rank(rows)
		if rank>0:
			var own: Dictionary = rows[rank-1]
			var mail: Script = load("res://scripts/player_mail.gd")
			mail.send(c,"aim-month:%d"%int(finished["start"]),"INFO","AIM HUB","AIM_MONTHLY_RESULT","","",0,today,{"month":int(finished["start"]),"rank":rank,"elo":int(own["elo"]),"played":int(own["played"]),"prize":prize(rank)})
	return s

static func record(c: Dictionary,result: Dictionary,a: String,a_name: String,b: String,b_name: String) -> void:
	var day := int(result.get("day",0))
	if day<1 or a.is_empty() or b.is_empty() or a==b or not bool(result.get("ranked",false)): return
	if result.has("money_stake") or bool(result.get("friendly_challenge",false)): return
	# The real round engine must have completed a map; no walkovers or invented scores.
	var score_a := int(result.get("our_score",0))
	var score_b := int(result.get("enemy_score",0))
	if mini(score_a,score_b)<0 or mini(score_a,score_b)>=13 or maxi(score_a,score_b)!=13: return
	var rounds: Array = result.get("rounds",[])
	if rounds.size()!=score_a+score_b or rounds.count(0)!=score_a or rounds.count(1)!=score_b: return
	var s := sync(c,day)
	var active: Dictionary = s["active"]
	if day<int(active["tracked_from"]) or day>int(active["end"]): return
	var rows: Dictionary = active["rows"]
	var ra: Dictionary = rows.get(a,_row(a,a_name))
	var rb: Dictionary = rows.get(b,_row(b,b_name))
	var won := score_a>score_b
	var expected := 1.0/(1.0+pow(10.0,float(int(rb["elo"])-int(ra["elo"]))/400.0))
	var change := roundi(32.0*(float(int(won))-expected))
	ra["elo"] = clampi(int(ra["elo"])+change,0,4000)
	rb["elo"] = clampi(int(rb["elo"])-change,0,4000)
	ra["name"] = a_name
	rb["name"] = b_name
	for row in [ra,rb]:
		var victory := won if row["id"]==a else not won
		row["played"] = int(row["played"])+1
		row["wins"] = int(row["wins"])+int(victory)
		row["losses"] = int(row["losses"])+int(not victory)
	rows[a] = ra
	rows[b] = rb
	active["matches"] = int(active["matches"])+1

static func own_rank(rows: Array) -> int:
	for i in range(rows.size()):
		if rows[i]["id"]=="you": return i+1
	return 0

static func prize(rank: int) -> int:
	return int(PRIZES[rank-1]) if rank>0 and rank<=PRIZES.size() else 0

# Older snapshots were saved before explicit award amounts were stored. Their
# historical prize schedule was fixed at these amounts; never infer matches.
static func archived_prize(month: Dictionary,rank: int) -> int:
	var rows: Array = month.get("rows",[])
	if rank<1 or rank>rows.size(): return 0
	if month.get("awards") is Dictionary:
		return int(month["awards"].get(str(rows[rank-1]["id"]),0))
	return int([250,150,100,60,40][rank-1]) if rank<=5 else 0

static func personal_month(month: Dictionary) -> Dictionary:
	var ranks: Array = month.get("rows",[])
	var rank := own_rank(ranks)
	var data: Dictionary = ranks[rank-1] if rank>0 else {}
	return {"start":int(month["start"]),"rank":rank,"elo":int(data.get("elo",0)),"played":int(data.get("played",0)),"wins":int(data.get("wins",0)),"losses":int(data.get("losses",0)),"prize":archived_prize(month,rank)}

static func progress(s: Dictionary) -> Dictionary:
	var months: Array = []
	var best_rank := 0
	var best_elo := 0
	var top_five := 0
	var played := 0
	var wins := 0
	var archives: Array = s.get("archives",[])
	for i in range(archives.size()-1,-1,-1):
		var entry := personal_month(archives[i])
		months.append(entry)
		var rank := int(entry["rank"])
		if rank>0:
			best_rank = rank if best_rank==0 else mini(best_rank,rank)
			best_elo = maxi(best_elo,int(entry["elo"]))
			top_five += int(rank<=5)
		played += int(entry["played"])
		wins += int(entry["wins"])
	return {"months":months,"best_rank":best_rank,"best_elo":best_elo,"top_five":top_five,"played":played,"wins":wins,"earned":int(s.get("earned",{}).get("you",0))}
