extends RefCounted

# Biological aging is independent of the controller. Preserve the established
# NPC curve: gradual maturation, four years of prime, then gradual decline.
const VERSION := 2
const PRIME_YEARS := 4.0

static func decline_start(data: Dictionary) -> float:
	return float(data["peak_age"])+PRIME_YEARS

static func ceiling(data: Dictionary) -> float:
	var potential := minf(99.0,float(data["potential"]))
	var age := float(data["age_exact"])
	var peak := float(data["peak_age"])
	var maturity := clampf((age-16.0)/maxf(1.0,peak-16.0),0.0,1.0)
	var cap := potential*lerpf(0.70,1.0,maturity)
	if bool(data.get("signature_initialized_v3",false)):
		cap=maxf(cap,potential-0.8)
	return maxf(15.0,cap-maxf(0.0,age-decline_start(data))*1.2)

static func decay(data: Dictionary, previous_age: float, age: float, mechanics: Array, mental: Array) -> void:
	var start := decline_start(data)
	var elapsed := maxf(0.0,age-start)-maxf(0.0,previous_age-start)
	if elapsed<=0.0: return
	var attrs: Dictionary=data["attributes"]
	for key in mechanics+mental:
		var loss := (1.8 if key in mechanics else 0.55)*elapsed
		attrs[key]=snappedf(maxf(1.0,float(attrs[key])-loss),0.0001)

static func weekly_role_loss(age: int) -> float:
	return 0.02*float(maxi(0,age-29))
