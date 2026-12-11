extends RefCounted

# Only observer-authorized, settled encounter cards. Same function for humans
# and NPCs; never inspect a contract, owner identity, hidden ability or RNG.
const Encounters = preload("res://scripts/identity_encounters.gd")
const Suspicion = preload("res://scripts/identity_account_suspicion.gd")
const Session = preload("res://scripts/identity_match_session.gd")
const Memory = preload("res://scripts/identity_encounter_memory.gd")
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

# Negative-only prefilter: an account absent from the frozen stamps cannot
# appear in an authenticated view. Positive hits still go through the full
# observer, board, date, and teammate checks.
static func _has_stamped_account(stamps: Dictionary,event: String,uid: String) -> bool:
	for stamp in _dict(stamps.get(event)).values():
		if stamp is Dictionary and stamp.get("account_uid")==uid: return true
	return false

static func observations(c: Dictionary, observer: String, uid: String, history_rows: Array, day: int) -> Array:
	return _observations(c,observer,uid,history_rows,day,{})

static func _observations(c: Dictionary, observer: String, uid: String, history_rows: Array, day: int, decoded: Dictionary) -> Array:
	if uid.is_empty() or observer.is_empty() or day<1: return []
	var cards: Array=[]
	var seen := {}
	var stamps:=_dict(_dict(c.get("profile_match_archive")).get("identity_by_match"))
	# Caller histories may overlap. No archive-wide search.
	for raw in history_rows.slice(maxi(0,history_rows.size()-MAX_HISTORY*3)):
		if not raw is Dictionary: continue
		var event: Variant=raw.get("profile_match_id")
		if not event is String or seen.has(event): continue
		seen[event]=true
		if not _has_stamped_account(stamps,event,uid): continue
		var view: Dictionary=decoded[event] if decoded.has(event) else Encounters.read_match(c,observer,event,day)
		if view.is_empty() or day-int(view["day"])>Suspicion.WINDOW or not view["accounts"].has(uid): continue
		var target: Dictionary=view["accounts"][uid]
		# Historical fallback must obey the same observer boundary as live evidence.
		if int(target["team"])!=int(view["own_team"]): continue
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

# Both historical and live producers name the same ranked archive event.
# Normalize only the derived view, never rewrite historical saved evidence.
static func _match_id(event: Variant) -> String:
	if not event is String: return ""
	var id: String=""
	var canonical:=Suspicion.event_key(event)
	if canonical.begins_with("ranked:"): id=canonical.trim_prefix("ranked:")
	return id if id.is_valid_int() and int(id)>0 and str(int(id))==id else ""

static func _merged(c: Dictionary, observer: String, uid: String, history_rows: Array, day: int) -> Dictionary:
	var captured: Dictionary={}
	var history: Array=history_rows.duplicate()
	# Only reuse views within this one dossier, for this observer and day.
	var decoded: Dictionary={}
	for id in Memory.references(c,observer):
		var view:=Encounters.read_match(c,observer,str(id),day)
		decoded[id]=view
		if view.is_empty(): continue
		captured[id]=true
		history.append({"profile_match_id":id})
	var combined: Array=[]
	for raw in Suspicion._rows(c,observer,uid):
		var row:=Suspicion._canonical(raw)
		if row.is_empty(): continue
		if not row["rumor"] and row["origin"]==observer:
			var id:=_match_id(row["event"])
			if not id.is_empty():
				row["event"]="ranked:"+id
				if int(row["day"])<=day: captured[id]=true
		combined.append(row)
	# Actual event-time observations take precedence over a later reconstruction.
	# Recompute only legacy encounters that were not captured by the new writer.
	for row in _observations(c,observer,uid,history,day,decoded):
		var id:=_match_id(row["event"])
		if id.is_empty() or captured.has(id): continue
		row["event"]="ranked:"+id
		combined.append(row)
	var scratch := {}
	scratch[Suspicion.FIELD]={observer:{uid:combined}}
	return scratch

# The profile and conversation layer consume the same detached projection.
# This is a read operation; never persist reconstructed clues just by opening UI.
static func report(c: Dictionary, observer: String, uid: String, history_rows: Array, day: int) -> Dictionary:
	return Suspicion.summary(_merged(c,observer,uid,history_rows,day),observer,uid,day)

static func dossier(c: Dictionary, observer: String, uid: String, history_rows: Array, day: int) -> Dictionary:
	var scratch:=_merged(c,observer,uid,history_rows,day)
	return {"summary":Suspicion.summary(scratch,observer,uid,day),"timeline":Suspicion.timeline(scratch,observer,uid,day)}

# Caller must establish a real private conversation and contact permission.
# The sender sees the same direct-evidence report as the human; a rumor alone
# cannot satisfy SUSPICIOUS or be retransmitted as evidence.
static func discuss(c: Dictionary, sender: String, receiver: String, uid: String, history_rows: Array, event: String, day: int, acquainted: bool) -> bool:
	if not acquainted or sender==receiver: return false
	if report(c,sender,uid,history_rows,day)["state"]!="SUSPICIOUS": return false
	return Suspicion.record_rumor(c,sender,receiver,uid,event,day)
