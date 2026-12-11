extends RefCounted

# Only observer-authorized, settled encounter cards. Same function for humans
# and NPCs; never inspect a contract, owner identity, hidden ability or RNG.
const Encounters = preload("res://scripts/identity_encounters.gd")
const Suspicion = preload("res://scripts/identity_account_suspicion.gd")
const Session = preload("res://scripts/identity_match_session.gd")
const MAX_HISTORY := 80
const BASELINE_DAYS := 3

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _rating(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0 and float(value)<=5.0

# Account UID only; the private controller/owner fields are never projected.
static func account_uid(c: Dictionary, profile: Dictionary) -> String:
	return str(Session.capture(c,profile).get("account_uid",""))

static func history(profile: Dictionary) -> Array:
	# The observer must actually have participated; the frozen stamp is
	# rechecked even when a history came from a transferred account.
	var rows: Array=[]
	for key in ["match_archive","history","faceit_history"]:
		var source: Variant=profile.get(key,[])
		if source is Array:
			rows.append_array(source.slice(maxi(0,source.size()-MAX_HISTORY)))
	return rows

static func observations(c: Dictionary, observer: String, uid: String, history_rows: Array, day: int) -> Array:
	if uid.is_empty() or observer.is_empty() or day<1: return []
	var cards: Array=[]
	var seen := {}
	# Caller histories may overlap. No archive-wide search.
	for raw in history_rows.slice(maxi(0,history_rows.size()-MAX_HISTORY*3)):
		if not raw is Dictionary: continue
		var event: Variant=raw.get("profile_match_id")
		if not event is String or seen.has(event): continue
		seen[event]=true
		var view:=Encounters.read_match(c,observer,event,day)
		if view.is_empty() or day-int(view["day"])>Suspicion.WINDOW or not view["accounts"].has(uid): continue
		var target: Dictionary=view["accounts"][uid]
		cards.append({"event":event,"day":view["day"],"map":view["map"],"role":target["role"],"rating":target.get("rating"),"rating_model_version":target.get("rating_model_version",0)})
	cards.sort_custom(func(a,b): return int(a["day"])<int(b["day"]) if a["day"]!=b["day"] else int(a["event"])<int(b["event"]))
	# Three earlier encounters on separate days establish a personal baseline.
	# Same-day streaks, isolated matches and already volatile baselines are weak.
	var baseline: Array=[]
	var days := {}
	var later: Array=[]
	for row in cards:
		if days.has(row["day"]): continue
		days[row["day"]]=true
		if baseline.size()<BASELINE_DAYS: baseline.append(row)
		else: later.append(row)
	if baseline.size()<BASELINE_DAYS: return []
	var scratch := {}
	for row in later:
		var roles: Array=[]
		var ratings: Array=[]
		for old in baseline:
			# Roles vary by map; compare only earlier encounters on that map.
			if not str(row["map"]).is_empty() and old["map"]==row["map"] and not str(old["role"]).is_empty():
				roles.append(old["role"])
			if _rating(old["rating"]) and old["rating_model_version"]==row["rating_model_version"]:
				ratings.append(float(old["rating"]))
		var event: String="match:"+row["event"]
		var observed_day: int=row["day"]
		if roles.size()>=2 and not str(row["role"]).is_empty() and roles.all(func(role): return role==roles[0]):
			Suspicion.observe(scratch,observer,uid,event,observed_day,"STYLE",row["role"]!=roles[0])
		# Compare actual rating, not underlying skill. Ignore noisy baselines
		# and the grey zone; improvement and deterioration both may be innocent.
		if ratings.size()==BASELINE_DAYS and _rating(row["rating"]):
			ratings.sort()
			if float(ratings.back())-float(ratings.front())<=0.35:
				var distance:=absf(float(row["rating"])-float(ratings[1]))
				if distance>=0.45 or distance<=0.20:
					Suspicion.observe(scratch,observer,uid,event,observed_day,"PERFORMANCE",distance>=0.45)
	return Suspicion._rows(scratch,observer,uid)

static func report(c: Dictionary, observer: String, uid: String, history_rows: Array, day: int) -> Dictionary:
	var direct:=observations(c,observer,uid,history_rows,day)
	# Future authenticated communication observations and actual conversation
	# rumors use the same local ledger. Derived cards are not copied into saves.
	var combined:=direct.duplicate()
	for raw in Suspicion._rows(c,observer,uid):
		if raw is Dictionary: combined.append(raw)
	var scratch := {}
	scratch[Suspicion.FIELD]={observer:{uid:combined}}
	return Suspicion.summary(scratch,observer,uid,day)

# Caller must establish a real private conversation and contact permission.
# The sender's observed history is checked before any rumor can be recorded.
static func discuss(c: Dictionary, sender: String, receiver: String, uid: String, history_rows: Array, event: String, day: int, acquainted: bool) -> bool:
	if not acquainted or sender==receiver: return false
	var direct:=observations(c,sender,uid,history_rows,day)
	var scratch := {}
	scratch[Suspicion.FIELD]={sender:{uid:direct}}
	# Hearsay cannot be used to originate another rumor.
	if Suspicion.summary(scratch,sender,uid,day)["state"]!="SUSPICIOUS": return false
	return Suspicion.record_rumor(c,sender,receiver,uid,event,day)
