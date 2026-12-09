extends RefCounted
const Ledger = preload("res://scripts/career_contract_data.gd")
# Fictional agents. No retainer and no automatic signing.
const CATALOG := {
	"local":{"name":"Alex Morgan","fee":3,"leverage":0.05},
	"regional":{"name":"Maya Novak","fee":5,"leverage":0.10},
	"elite":{"name":"Daniel Cross","fee":8,"leverage":0.15}
}
const CHANGE_DAYS := 30

static func state(c: Dictionary) -> Dictionary:
	var p := Ledger.state(c)
	var a: Dictionary = p.get("agent",{}) if p.get("agent",{}) is Dictionary else {}
	if not CATALOG.has(str(a.get("id",""))): a["id"] = ""
	for key in ["last_change","fees_paid"]:
		var value: Variant = a.get(key)
		if not (value is int or value is float) or not is_finite(float(value)):
			a[key] = -CHANGE_DAYS if key=="last_change" else 0
	a["fees_paid"] = maxi(0,int(a["fees_paid"]))
	p["agent"] = a
	return a

static func active(c: Dictionary) -> Dictionary:
	return CATALOG.get(str(state(c)["id"]),{})

static func can_hire(c: Dictionary) -> bool:
	return int(c.get("day",1))-int(state(c)["last_change"])>=CHANGE_DAYS

static func hire(c: Dictionary,id: String) -> bool:
	var a := state(c)
	if not CATALOG.has(id) or str(a["id"])==id or not can_hire(c): return false
	a["id"] = id
	a["last_change"] = int(c.get("day",1))
	return true

static func dismiss(c: Dictionary) -> bool:
	var a := state(c)
	if str(a["id"]).is_empty(): return false
	a["id"] = ""
	a["last_change"] = int(c.get("day",1))
	return true

# Record who actually negotiated the offer. Dismissing an agent cannot erase
# the agreed commission, and two agents never charge on the same contract.
static func credit(c: Dictionary,deal: Dictionary) -> void:
	var a := active(c)
	if not a.is_empty() and int(a["fee"])>=int(deal.get("agent_fee",0)):
		deal["agent_name"] = str(a["name"])
		deal["agent_fee"] = int(a["fee"])

static func lock_contract(c: Dictionary,deal: Dictionary) -> void:
	credit(c,deal)
	deal["agent_fee"] = clampi(int(deal.get("agent_fee",0)),0,8)
	deal["agent_fee_remainder"] = 0

# Commission is locked at signature. Gross club costs remain unchanged.
static func net(c: Dictionary,deal: Dictionary,gross: int) -> int:
	if gross<=0: return gross
	var fee := clampi(int(deal.get("agent_fee",0)),0,8)
	if fee==0: return gross
	var units := gross*fee+clampi(int(deal.get("agent_fee_remainder",0)),0,99)
	@warning_ignore("integer_division")
	var charge := units/100
	deal["agent_fee_remainder"] = units%100
	var a := state(c)
	a["fees_paid"] = int(a["fees_paid"])+charge
	return gross-charge

static func baseline(offer: Dictionary) -> Dictionary:
	var b: Variant = offer.get("negotiation_base",{})
	if b is Dictionary and b.has("daily") and b.has("bonus") and b.has("duration") and b.has("buyout") and b.has("cap"):
		return b
	var daily := maxi(1,int(offer.get("daily",1)))
	var base := {"daily":daily,"bonus":maxi(0,int(offer.get("win_bonus",0))),"duration":maxi(1,int(offer.get("duration",56))),"buyout":maxi(0,int(offer.get("buyout",0))),"cap":maxi(daily,int(offer.get("cap",roundi(daily*1.15))))}
	offer["negotiation_base"] = base
	return base

static func limits(b: Dictionary) -> Dictionary:
	return {"daily_min":maxi(1,ceili(float(b["daily"])*0.8)),"daily_max":maxi(int(b["daily"]),roundi(float(b["daily"])*1.4)),"bonus_min":0,"bonus_max":maxi(int(b["bonus"]),roundi(float(b["bonus"])*1.5)),"duration_min":maxi(1,mini(int(b["duration"]),maxi(28,ceili(float(b["duration"])*0.5)))),"duration_max":maxi(int(b["duration"]),roundi(float(b["duration"])*1.5)),"buyout_min":ceili(float(b["buyout"])*0.5),"buyout_max":roundi(float(b["buyout"])*1.5)}

static func acceptable(c: Dictionary,b: Dictionary,daily: int,bonus: int,duration: int,buyout: int) -> bool:
	var l := limits(b)
	if daily<int(l["daily_min"]) or daily>int(l["daily_max"]) or bonus<int(l["bonus_min"]) or bonus>int(l["bonus_max"]) or duration<int(l["duration_min"]) or duration>int(l["duration_max"]) or buyout<int(l["buyout_min"]) or buyout>int(l["buyout_max"]): return false
	var base_daily := float(b["daily"])
	var score := float(daily)+(float(bonus)-float(b["bonus"]))/3.0
	score += base_daily*0.25*(1.0-float(buyout)/maxf(1.0,float(b["buyout"]))) if int(b["buyout"])>0 else 0.0
	score += base_daily*0.12*(1.0-float(duration)/maxf(1.0,float(b["duration"])))
	var ceiling := float(b["cap"])+base_daily*float(active(c).get("leverage",0.0))
	return score<=ceiling+0.001
