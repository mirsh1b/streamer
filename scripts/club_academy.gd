extends RefCounted
# Development course, not a second professional contract or an extra session.
# Academy guidance consumes the existing individual training appointment.
const Scout=preload("res://scripts/club_scouting.gd")
const Roles=preload("res://scripts/role_system.gd")
const ClubRoles=preload("res://scripts/club_role_plan.gd")
const TrainingPlan=preload("res://scripts/npc_training_plan.gd")
const DURATION:=28
const COOLDOWN:=28
const COST:=[120,480,1600]
const ENTRY_ELO:=[900,1200,1500]

# Includes an already paid course that starts tomorrow. A pending course
# occupies the same single slot as an active one.
static func pending_or_active(p: Dictionary,day: int) -> Dictionary:
	if p.is_empty() or p.has("retired_day") or bool(p.get("retired",false)): return {}
	if not str(p.get("career_life",{}).get("club","")).is_empty(): return {}
	var row: Variant=p.get("academy_v1")
	if not row is Dictionary or row.has("closed_day"): return {}
	var start:=int(row.get("start",0))
	if start<1 or int(row.get("until",0))!=start+DURATION: return {}
	if day<start-1 or day>=int(row["until"]): return {}
	if str(row.get("club","")).is_empty() or not str(row.get("role","")) in Roles.ROLES: return {}
	return row

static func active(p: Dictionary,day: int) -> Dictionary:
	var row:=pending_or_active(p,day)
	return row if not row.is_empty() and day>=int(row["start"]) else {}

# The club's lightweight pointer must identify this exact paid course,
# not a later enrollment of the same person or a different organization.
static func matches(pointer: Dictionary,p: Dictionary,tag: String) -> bool:
	var course: Variant=p.get("academy_v1")
	return course is Dictionary and not pointer.is_empty() and not p.is_empty() and str(pointer.get("id",""))==str(p.get("id","")) and str(course.get("club",""))==tag and int(pointer.get("start",-1))==int(course.get("start",-2)) and int(pointer.get("until",-1))==int(course.get("until",-2)) and str(pointer.get("role",""))==str(course.get("role",""))

# Drop stale club pointers without ending an unrelated course. Keep the
# personal report intact and never charge again during reconciliation.
static func refresh_club(b: Dictionary,index: Dictionary,tag: String,day: int) -> bool:
	var pointer: Variant=b.get("academy_v1")
	if not pointer is Dictionary or pointer.is_empty():
		b.erase("academy_v1")
		return false
	var p: Dictionary=index.get(str(pointer.get("id","")),{})
	if matches(pointer,p,tag):
		if not pending_or_active(p,day).is_empty(): return true
		var row: Dictionary=p["academy_v1"]
		if day>=int(row.get("until",day)) or p.has("retired_day") or bool(p.get("retired",false)) or not str(p.get("career_life",{}).get("club","")).is_empty():
			finish(p,tag,day)
	b.erase("academy_v1")
	return false

static func available(p: Dictionary,day: int) -> bool:
	var id:=str(p.get("id",""))
	if id.is_empty() or id=="you" or id.begins_with("npc_alt_") or bool(p.get("is_alias",false)): return false
	if not str(p.get("career_life",{}).get("club","")).is_empty(): return false
	var age:=int(p.get("development",{}).get("age",0))
	if age<16 or age>21 or int(p.get("career_life",{}).get("pro_maps",0))>0: return false
	var previous: Variant=p.get("academy_v1")
	if previous is Dictionary and day<int(previous.get("closed_day",previous.get("until",0)))+COOLDOWN: return false
	return not p.has("retired_day") and not bool(p.get("retired",false))

# A low-motivation period can make the person decline the course. This
# reuses the actual personal routine, without a new global RNG draw.
static func willing(p: Dictionary,day: int) -> bool:
	return TrainingPlan.motivation(p,day)>=0.65

# Public evidence only. A secondary role requires at least four actual
# appearances; no read of talent, potential, private attributes or ceilings.
static func options(pool: Array,day: int) -> Dictionary:
	var out: Dictionary={}
	for role in Roles.ROLES: out[role]=[]
	for p in pool:
		if not available(p,day): continue
		var report:=Scout.evidence(p,day)
		if report.is_empty(): continue
		for role in Roles.ROLES:
			var tally: Dictionary=report.get("by_role",{}).get(role,{})
			if ClubRoles.preferred(p)!=role and int(tally.get("maps",0))<4: continue
			var value:=float(report["elo"])/100.0+Scout.priority(report,role)
			# One small candidate row per observed role; no history copies.
			out[role].append({"id":str(p["id"]),"elo":int(report["elo"]),"score":value})
	for role in Roles.ROLES:
		out[role].sort_custom(func(a,b):return float(a["score"])>float(b["score"]) if float(a["score"])!=float(b["score"]) else str(a["id"])<str(b["id"]))
	return out

static func priorities(roster: Array,index: Dictionary,day: int) -> Array:
	var needs:=Scout.succession(roster,index,day)
	var weights: Dictionary={"VACANT":4,"EXPIRING":3,"VETERAN":2,"NO_BACKUP":1,"COVERED":0}
	needs.sort_custom(func(a,b):
		var av:=int(weights.get(a["risk"],0))
		var bv:=int(weights.get(b["risk"],0))
		if av!=bv: return av>bv
		return Roles.ROLES.find(a["role"])<Roles.ROLES.find(b["role"]))
	return needs

# Called once by the market after the whole course is funded. The personal
# ledger is the sole source of truth; old reports survive re-enrollment.
static func enroll(p: Dictionary,tag: String,role: String,day: int,cost: int) -> bool:
	if tag.is_empty() or cost<=0 or not role in Roles.ROLES or not available(p,day): return false
	if p.get("academy_v1") is Dictionary:
		finish(p,str(p["academy_v1"].get("club","")),day)
		var history: Array=p.get("academy_history_v1",[]) if p.get("academy_history_v1") is Array else []
		history.append(p["academy_v1"].duplicate())
		p["academy_history_v1"]=history
	p["academy_v1"]={"club":tag,"role":role,"start":day+1,"until":day+1+DURATION,"cost":cost,"sessions":0,"minutes":0,"focus_sessions":0,"last_session":-1,"elo_start":int(p.get("elo",0))}
	return true

# Training credit and fatigue are settled by LivingWorld, not this ledger.
# At most one existing 30-minute session is recorded per day.
static func record_session(p: Dictionary,day: int,role: String,minutes: int) -> void:
	var row:=active(p,day)
	if row.is_empty() or not role in Roles.ROLES or minutes!=30 or int(row.get("last_session",-1))>=day: return
	row["sessions"]=int(row.get("sessions",0))+1
	row["minutes"]=int(row.get("minutes",0))+minutes
	if role==row["role"]: row["focus_sessions"]=int(row.get("focus_sessions",0))+1
	row["last_session"]=day

static func finish(p: Dictionary,tag: String,day: int) -> void:
	var row: Variant=p.get("academy_v1")
	if not row is Dictionary or str(row.get("club",""))!=tag or row.has("closed_day"): return
	var until:=int(row.get("until",day))
	row["closed_day"]=mini(day,until)
	# If restoring an older save, ELO is the observation at closure,
	# not an invented rating for a date no longer in recent history.
	row["elo_end"]=int(p.get("elo",0))
	row["elo_observed_day"]=day
	row["outcome"]="ENDED" if day>=until else ("RETIRED" if p.has("retired_day") or bool(p.get("retired",false)) else ("SIGNED" if not str(p.get("career_life",{}).get("club","")).is_empty() else "ENDED"))
