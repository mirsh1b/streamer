extends RefCounted
# Shared prices and persistent entitlements. Money remains in the existing
# integer-dollar economy; CYBERSHOKE keeps its own fractional change.
const PRICES := {"FREE":0,"PREMIUM":699,"ELITE":1499}
const TERM := 30*1440

static func paid(f: Dictionary,at: int) -> String:
	var plan := str(f.get("dm_plan","FREE"))
	return plan if plan in ["PREMIUM","ELITE"] and int(f.get("dm_expires",0))>at else "FREE"

static func player_pro(c: Dictionary,day: int) -> bool:
	var contract: Dictionary = c.get("pro_career",{}).get("contract",{})
	return str(contract.get("tier",""))=="T1" and not str(contract.get("tag","")).is_empty() and day>=int(contract.get("start",1)) and day<int(contract.get("end",0)) and not c.has("retired_day")

static func wallet_cents(f: Dictionary) -> int:
	return maxi(0,int(f.get("balance",0)))*100+clampi(int(f.get("dm_credit_cents",0)),0,99)

static func purchase(f: Dictionary,plan: String,at: int,reserve: int = 0) -> bool:
	if f.is_empty() or not plan in ["PREMIUM","ELITE"]: return false
	var old := paid(f,at)
	if old!="FREE": return false
	var cost := int(PRICES[plan])
	var available := wallet_cents(f)
	if available-cost<maxi(0,reserve)*100: return false
	var old_balance := int(f.get("balance",0))
	var remaining := available-cost
	f["balance"]=floori(float(remaining)/100.0)
	f["dm_credit_cents"]=posmod(remaining,100)
	f["dm_spent_whole"]=int(f.get("dm_spent_whole",0))+old_balance-int(f["balance"])
	f["dm_spent_cents"]=int(f.get("dm_spent_cents",0))+cost
	f["dm_purchases"]=int(f.get("dm_purchases",0))+1
	f["dm_plan"]=plan
	f["dm_expires"]=at+TERM
	return true

# Review at most once per 7–13 days, after income, living costs and savings.
# Interest is individual and deterministic; a real recent DM session is
# required. No forced population quota, free simulated cash or UI purchases.
static func consider(p: Dictionary,f: Dictionary,day: int,reserve: int,is_t1: bool) -> void:
	if is_t1 or p.has("retired_day") or bool(p.get("is_alias",false)): return
	var at := (day-1)*1440
	if paid(f,at)!="FREE" or day<int(f.get("dm_review_day",1)): return
	var practice: Dictionary=p.get("dm_practice",{})
	if int(practice.get("day",0))<maxi(1,day-7) or int(practice.get("day",0))>day or int(practice.get("minutes",0))<15: return
	var id := str(p.get("id",""))
	if id.is_empty() or id=="you" or id.begins_with("npc_alt_"): return
	f["dm_review_day"]=day+7+posmod((id+"/dm-review/"+str(day)).hash(),7)
	var preference := posmod((id+"/dm-subscription-interest-v1").hash(),100)
	# Frequent trainees and record hunters can value convenience; savers are
	# more selective. The money still has to exist after living reserves.
	var threshold := 26 if int(practice["minutes"])>=45 else 15
	if str(f.get("style",""))=="SAVER": threshold-=6
	if preference>=threshold: return
	var decision := posmod((id+"/dm-purchase/"+str(day)).hash(),100)
	if decision>=65: return
	var plan := "ELITE" if preference<5 and wallet_cents(f)-reserve*100>=int(PRICES["ELITE"])*4 else "PREMIUM"
	purchase(f,plan,at,reserve)
