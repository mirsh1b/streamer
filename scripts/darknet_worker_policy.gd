extends RefCounted
# Fictional marketplace personality: stable per identity, independent of reloads.
static func threshold(elo: int, available: int) -> int:
	if elo<1500: return 1 if available<250 else 0
	var rate := 10 if elo<2000 else 95 if elo<2500 else 250 if elo<3500 else 180
	return rate if available<250 else maxi(1,roundi(rate*0.4))

static func advertised(id: String, elo: int) -> int:
	if elo<0: return -1
	if elo<1500 and posmod(hash(id+"/claim"),100)<75:
		return 2500+posmod(hash(id+"/claimed-rating"),1001)
	return elo

static func tariff(id: String, elo: int, done: int, failed: int) -> int:
	var style := posmod(hash(id+"/tariff"),100)
	if elo<1500: return 60+style%26
	if done>=3 and done>failed and style<65:
		return 105+mini(25,done*2+style%12)
	if style>=85: return 65+posmod(hash(id+"/competitive-price"),26)
	return 100

static func quote(base: int, percent: int) -> int:
	if base<=0: return 0
	return maxi(1,roundi(float(base)*percent/100.0))

# A bounded counter-offer trades a lower price for a longer initial term.
# The posting itself still expires on its original deadline.
static func contract_terms(base: int, percent: int, job: Dictionary, day: int, flexible: bool=false) -> Dictionary:
	if base<=0 or percent<60 or percent>130: return {}
	var term:=clampi(int(job.get("term",21)),7,28)
	var created:=int(job.get("created",day))
	var expiry:=int(job.get("search_deadline",job.get("deadline",created+term)))
	if day<created or day>expiry: return {}
	var due:=day+term
	var rate:=percent
	if flexible:
		rate=maxi(60,percent-10)
		var longer:=day+mini(term+7,28)
		if longer<=due or quote(base,rate)>=quote(base,percent): return {}
		due=longer
	return {"tariff":rate,"quote":quote(base,rate),"due":due,"extra_days":due-(day+term),"flexible":flexible}

# Forecast only: estimates net gain from a public rating gap, not actual skill
# or a promised win rate. Even a strong worker can lose every match.
static func estimated_maps(job: Dictionary,claimed: int) -> int:
	var distance:=absi(int(job["target"])-int(job["start"]))
	var margin:=claimed-int(job["target"])
	var probability:=clampf(0.5+float(margin)/4000.0,0.52,0.80) if str(job["kind"])=="BOOST" else 0.65
	var gain:=25.0*(2.0*probability-1.0)
	return maxi(3,ceili(float(distance)/gain))

static func schedule_penalty(required: int,capacity: int) -> float:
	if required<=0 or capacity<0: return 0.0
	return 100.0*clampf(1.0-float(capacity)/float(required),0.0,1.0)

# Public selection: no hidden skill, own rating or fraud flag may enter this score.
static func bid(claimed: int, rating: int, percent: int, tier: String, fatigue: float, budget: int, base: int, target: int, kind: String, token: String, id: String) -> float:
	if quote(base,percent)>budget: return -1.0
	var margin := claimed-target
	if kind=="BOOST" and margin<100: return -1.0
	if kind=="DEBOOST": margin=400-absi(margin)
	var variation := float(posmod(hash(token+"/"+id+"/bid"),81))-40.0
	return maxf(0.0,100.0+clampf(float(margin)*0.065,-60.0,110.0)+float(rating)*3.0-float(percent-100)*1.5-(0.0 if tier=="" else 150.0)-fatigue+variation)
