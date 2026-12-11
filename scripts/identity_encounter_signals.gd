extends RefCounted

# Stage 7 producer for the existing stage 8 suspicion store. An observed
# change of role on the same account/map is weak STYLE evidence, not proof
# that the operator changed. No hidden statistics or new scoring thresholds.
const Encounters=preload("res://scripts/identity_encounters.gd")
const Suspicion=preload("res://scripts/identity_account_suspicion.gd")

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _key(value: Variant) -> bool:
	return value is String and not value.is_empty() and value.length()<=256 and value==value.strip_edges()

static func _day(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=1.0 and float(value)<=2147483647.0 and floor(float(value))==float(value)

# The shared store currently assumes valid arrays and rows. Fail closed on
# damaged data at this producer boundary; never rewrite or delete old evidence.
static func _safe(c: Dictionary,observer: String,uid: String,writing: bool) -> bool:
	if not _key(observer) or not _key(uid) or (writing and c.is_read_only()): return false
	var root: Variant=c.get(Suspicion.FIELD,{})
	if not root is Dictionary or (writing and root.is_read_only()): return false
	var local: Variant=root.get(observer,{})
	if not local is Dictionary or (writing and local.is_read_only()): return false
	var rows: Variant=local.get(uid,[])
	if not rows is Array or (writing and rows.is_read_only()): return false
	var seen: Dictionary={}
	for row in rows:
		if not row is Dictionary or not _key(row.get("event")) or not _day(row.get("day")) or not _key(row.get("origin")) or not row.get("changed") is bool or not row.get("rumor") is bool: return false
		if row["rumor"]:
			if row.get("channel")!="RUMOR" or row["origin"]==observer: return false
		else:
			if row["origin"]!=observer or not row.get("channel") in Suspicion.CHANNELS: return false
		var key:=JSON.stringify([row["event"],row["channel"],row["origin"]])
		if seen.has(key): return false
		seen[key]=true
	return true

static func summary(c: Dictionary,observer: String,uid: String,day: int) -> Dictionary:
	if not _day(day) or not _safe(c,observer,uid,false): return {"state":"UNKNOWN","support":0,"counter":0,"channels":[],"rumors":0,"confirmed":false}
	return Suspicion.summary(c,observer,uid,day)

# Called only by the settled-match memory writer. Prior IDs are the observer's
# already recorded window, oldest to newest. A late/replayed match cannot
# generate another observation against a newer baseline. Use only the most
# recent comparable personal encounter per target, on the very same map.
static func observe_style(c: Dictionary,observer: String,event: String,day: int,prior: Array) -> int:
	if prior.is_empty() or not _day(day) or not event.is_valid_int() or not str(prior.back()).is_valid_int() or int(prior.back())>=int(event): return 0
	var current:=Encounters.read_match(c,observer,event,day)
	if current.is_empty() or current["map"].is_empty() or int(current["day"])!=day: return 0
	var pending: Dictionary={}
	for uid in current["accounts"]:
		var role: String=current["accounts"][uid]["role"]
		if not role.is_empty(): pending[uid]=role
	var maps:=_dict(_dict(c.get("profile_match_archive")).get("maps"))
	var count:=0
	for index in range(prior.size()-1,-1,-1):
		if pending.is_empty(): break
		var old_id: Variant=prior[index]
		if not old_id is String or not old_id.is_valid_int() or int(old_id)>=int(event): continue
		# Cheap map rejection before validating another ten-player board.
		if _dict(maps.get(old_id)).get("map")!=current["map"]: continue
		var earlier:=Encounters.read_match(c,observer,old_id,day)
		if earlier.is_empty(): continue
		for uid in pending.keys():
			var old:=_dict(earlier["accounts"].get(uid))
			var role: String=old.get("role","")
			if role.is_empty(): continue
			if _safe(c,observer,uid,true) and Suspicion.observe(c,observer,uid,"faceit-match:"+event,day,"STYLE",role!=pending[uid]): count+=1
			pending.erase(uid)
	return count
