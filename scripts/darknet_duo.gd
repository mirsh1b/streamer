extends RefCounted
# Matchmaking helpers only. No account, rating or money mutation.
const MAX_GAP := 350
const Shift=preload("res://scripts/darknet_shift_plan.gd")
# A paid partnership is a separate choice from becoming a solo booster.
# Price, time, existing trust and spendable cash shape the stable offer roll.
static func consent_chance(share: int,estimated: int,available: int,familiar: bool,trust: int,affinity: float,willing: bool,alternative_hourly: float=0.0) -> int:
	if share<=0: return 0
	var hourly:=float(share)/maxf(1.0,float(estimated)*1.5)
	var money:=clampi(roundi(hourly*12.0),0,45)
	var need:=20 if available<50 else (10 if available<250 else -15)
	var link:=clampi(roundi(affinity*0.35),-35,25)
	var opportunity:=clampi(roundi(maxf(0.0,alternative_hourly-hourly)*8.0),0,25)
	return clampi(12+money+need+link+(20+clampi(trust,0,100)/4 if familiar else 0)+(12 if willing else 0)-opportunity,5,90)

static func accepts(token: String,owner: String,day: int,chance: int) -> bool:
	return chance>0 and posmod(hash(token+"/paid-duo/"+owner+"/"+str(day)),100)<chance

# One persisted consent outcome per operator and date, not per alias.
# Only the current date is kept; contracts never accumulate click logs.
static func decision(contract: Dictionary,owner: String,day: int) -> String:
	var raw: Variant=contract.get("duo_decisions",{})
	if not raw is Dictionary or int(raw.get("day",0))!=day: return ""
	var rows: Variant=raw.get("owners",{})
	return str(rows.get(owner,"")) if rows is Dictionary else ""

static func remember_decision(contract: Dictionary,owner: String,day: int,outcome: String) -> void:
	if owner.is_empty() or outcome not in ["ACCEPTED","DECLINED","RELEASED"]: return
	var raw: Variant=contract.get("duo_decisions",{})
	if not raw is Dictionary or int(raw.get("day",0))!=day or not raw.get("owners") is Dictionary:
		raw={"day":day,"owners":{}}
	raw["owners"][owner]=outcome
	contract["duo_decisions"]=raw

# Prefer the account with the smallest worst-case gap along the rating path.
static func slot_score(elo: int,target: int,candidate: int) -> int:
	if absi(candidate-elo)>MAX_GAP: return -1
	return absi(candidate-elo) if target<0 else maxi(absi(candidate-elo),absi(candidate-target))*1000+absi(candidate-elo)

static func loan(p: Dictionary) -> bool:
	return not str(p.get("darknet_duo_partner","")).is_empty()
# Resolve every disjoint paid pair, not just the first loan in roster order.
# The shared queue separately enforces unique physical owners.
static func pairs(players: Array) -> Array:
	var by_id: Dictionary={}
	for p in players: by_id[str(p["id"])]=p
	var used: Dictionary={}
	var result: Array=[]
	for p in players:
		var id:=str(p["id"])
		var partner:=str(p.get("darknet_duo_partner",""))
		if partner.is_empty() or used.has(id) or used.has(partner): continue
		var h: Dictionary=by_id.get(partner,{})
		if h.is_empty() or h==p or loan(h) or absi(int(h["elo"])-int(p["elo"]))>MAX_GAP: continue
		used[id]=true
		used[partner]=true
		result.append([p,h])
	return result

static func pair(players: Array) -> Array:
	var ready:=pairs(players)
	return [] if ready.is_empty() else ready[0]

# A queued helper can briefly wait for the other worker during their shared
# paid shift. Normal patience, cooldown, availability and queue rules remain.
static func wait_for_partner(shift: Variant,day: int,minute: int,waited: int,partner_ready: bool) -> bool:
	return shift is Dictionary and not partner_ready and waited>=0 and waited<15 and Shift.inside(shift,day,minute)

# The ordinary list includes the helper, but not the loan. Count only loans
# with a real, compatible queued helper and never count the same helper twice.
static func ready_loan_count(loans: Array,ordinary: Array) -> int:
	var by_id: Dictionary={}
	for p in ordinary: by_id[str(p["id"])]=p
	var used: Dictionary={}
	var count:=0
	for p in loans:
		var helper:=str(p.get("darknet_duo_partner",""))
		var h: Dictionary=by_id.get(helper,{})
		if helper.is_empty() or used.has(helper) or h.is_empty() or loan(h) or absi(int(h["elo"])-int(p["elo"]))>MAX_GAP: continue
		used[helper]=true
		count+=1
	return count

static func played(result: Dictionary,account: String,helper: String) -> bool:
	if account.is_empty() or helper.is_empty() or account==helper: return false
	var grouped:=false
	for group in result.get("lobby",{}).get("party_groups",[]):
		if account in group and helper in group: grouped=true
	if not grouped: return false
	var a:=-1
	var b:=-2
	for row in result.get("scoreboard",[]):
		if str(row.get("id",""))==account: a=int(row.get("team",-1))
		if str(row.get("id",""))==helper: b=int(row.get("team",-2))
	return a>=0 and a==b
