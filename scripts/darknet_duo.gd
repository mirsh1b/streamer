extends RefCounted
# Matchmaking helpers only. No account, rating or money mutation.
const MAX_GAP := 350
const Shift=preload("res://scripts/darknet_shift_plan.gd")
# A paid partnership is a separate choice from becoming a solo booster.
# Price, time, existing trust and spendable cash shape the stable offer roll.
static func consent_chance(share: int,estimated: int,available: int,familiar: bool,trust: int,affinity: float,willing: bool) -> int:
	if share<=0: return 0
	var hourly:=float(share)/maxf(1.0,float(estimated)*1.5)
	var money:=clampi(roundi(hourly*12.0),0,45)
	var need:=20 if available<50 else (10 if available<250 else -15)
	var link:=clampi(roundi(affinity*0.35),-35,25)
	return clampi(12+money+need+link+(20+clampi(trust,0,100)/4 if familiar else 0)+(12 if willing else 0),5,90)

static func accepts(token: String,owner: String,day: int,chance: int) -> bool:
	return chance>0 and posmod(hash(token+"/paid-duo/"+owner+"/"+str(day)),100)<chance

static func loan(p: Dictionary) -> bool:
	return not str(p.get("darknet_duo_partner","")).is_empty()
static func pair(players: Array) -> Array:
	var by_id:={}
	for p in players:
		by_id[str(p["id"])]=p
	for p in players:
		var partner:=str(p.get("darknet_duo_partner",""))
		if partner.is_empty(): continue
		var h: Dictionary=by_id.get(partner,{})
		if h.is_empty() or h==p or loan(h) or absi(int(h["elo"])-int(p["elo"]))>MAX_GAP: continue
		return [p,h]
	return []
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
