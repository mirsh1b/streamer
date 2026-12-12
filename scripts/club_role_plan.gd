extends RefCounted
# Official club roles are tactical assignments, not array positions.
# No RNG, no mutation of player attributes or recorded match histories.
const Roles = preload("res://scripts/role_system.gd")
const Allocation = preload("res://scripts/role_allocation.gd")

static func reference_role(p: Dictionary) -> String:
	return Allocation.reference_role(p)

static func preferred(p: Dictionary) -> String:
	var role := reference_role(p)
	if role.is_empty(): role=str(p.get("preferred_role",""))
	return role if role in Roles.ROLES else ""

# A second specialization is not a free professional qualification.
# Require actual competitive experience and mastery close to the primary.
static func qualified(p: Dictionary,role: String) -> bool:
	var main:=preferred(p)
	if not role in Roles.ROLES or main.is_empty(): return false
	if role==main: return true
	var scores: Dictionary=p.get("role_skills",{})
	var counts: Dictionary=p.get("role_matches",{})
	return int(counts.get(role,0))>=24 and float(scores.get(role,0.0))>=maxf(45.0,float(scores.get(main,100.0))-8.0)

static func recruitment_bonus(p: Dictionary,role: String) -> float:
	if preferred(p)==role: return 160.0 if role in ["AWP","IGL"] else 100.0
	return 55.0 if qualified(p,role) else 0.0

static func specialization_bonus(p: Dictionary,role: String) -> float:
	if role!=preferred(p): return 0.0
	if reference_role(p).is_empty(): return 120.0
	# Keep the only verified AWPer / caller even if an elite rifler has
	# higher generic ability; actual role conflicts still use mastery.
	return 10000.0 if role in ["AWP","IGL"] else 1000.0

# Exact maximum-score assignment for up to five players / five unique roles.
# A known specialist is more important than a raw OVR advantage; genuine
# vacancies or duplicate specialties are resolved by individual role mastery.
# Explicit protected contracts and the human's chosen role take precedence.
static func assign(team: Array,locked: Dictionary={},contracted: Dictionary={}) -> Dictionary:
	if team.is_empty() or team.size()>5: return {}
	var ids := {}
	var states := {0:{"score":0.0,"roles":[]}}
	for raw in team:
		if not raw is Dictionary: return {}
		var id := str(raw.get("id",""))
		if id.is_empty() or ids.has(id): return {}
		ids[id]=true
		# Role scoring reads development and changes only the local mastery
		# dictionaries. No reason to copy a person's lifetime archive.
		var p: Dictionary=raw.duplicate()
		for key in ["role_skills","role_matches"]:
			if p.get(key) is Dictionary: p[key]=p[key].duplicate()
		Roles.init_profile(p)
		var values: Array[float]=[]
		for role in Roles.ROLES:
			var score := Allocation.role_score(p,role)+specialization_bonus(p,role)
			if role==str(contracted.get(id,"")): score+=80.0
			if role==str(locked.get(id,"")): score+=1000000.0
			values.append(score)
		var next := {}
		for mask in range(32):
			if not states.has(mask): continue
			var state: Dictionary=states[mask]
			for r in range(5):
				var bit := 1<<r
				if (mask&bit)!=0: continue
				var target := mask|bit
				var score := float(state["score"])+values[r]
				if not next.has(target) or score>float(next[target]["score"]):
					var selected: Array=state["roles"].duplicate()
					selected.append(Roles.ROLES[r])
					next[target]={"score":score,"roles":selected}
		states=next
	var best: Dictionary={}
	for mask in range(32):
		if states.has(mask) and (best.is_empty() or float(states[mask]["score"])>float(best["score"])):
			best=states[mask]
	if best.is_empty(): return {}
	var out := {}
	for i in range(team.size()): out[str(team[i]["id"])]=best["roles"][i]
	return out

static func unique(team: Array) -> bool:
	var seen := {}
	for p in team:
		var role := str(p.get("role",""))
		if not role in Roles.ROLES or seen.has(role): return false
		seen[role]=true
	return true

static func repair_lineup(team: Array) -> void:
	if team.is_empty() or team.size()>5: return
	var locked := {}
	var contracted := {}
	for p in team:
		var id := str(p["id"])
		var role := str(p.get("role",""))
		if role in Roles.ROLES: contracted[id]=role
		if id=="you" and role in Roles.ROLES: locked[id]=role
	var roles := assign(team,locked,contracted)
	for p in team:
		var id := str(p["id"])
		if roles.has(id): p["role"]=roles[id]

# A persistent amateur team plan belongs to a roster, not to the random
# match seed. Keep valid incumbents in their roles after a departure.
# The human may explicitly choose a different role at the next fixture.
static func stable_plan(team: Array,record: Dictionary,human_role: String="") -> Dictionary:
	if team.is_empty() or team.size()>5: return {}
	var ids: Dictionary={}
	for p in team:
		if not p is Dictionary: return {}
		var id:=str(p.get("id",""))
		if id.is_empty() or ids.has(id): return {}
		ids[id]=true
	var previous: Dictionary=record.get("role_plan_v1",{}) if record.get("role_plan_v1") is Dictionary else {}
	var locked: Dictionary={}
	var used: Dictionary={}
	if human_role in Roles.ROLES and team.any(func(p):return str(p.get("id",""))=="you"):
		locked["you"]=human_role
		used[human_role]=true
	for p in team:
		var id:=str(p.get("id",""))
		var role:=str(previous.get(id,""))
		if not locked.has(id) and role in Roles.ROLES and not used.has(role):
			locked[id]=role
			used[role]=true
	var plan: Dictionary=locked if locked.size()==team.size() else assign(team,locked,previous)
	if plan.size()==team.size():
		record["role_plan_v1"]=plan.duplicate()
		return plan
	return {}

static func missing_roles(team: Array,record: Dictionary) -> Array:
	var plan:=stable_plan(team,record)
	return Roles.ROLES.filter(func(role):return not role in plan.values())

# Only mutate the disposable lobby rows, never the owner's stored profile.
static func apply_plan(team: Array,plan: Dictionary) -> void:
	for p in team:
		var role:=str(plan.get(str(p.get("id","")),""))
		if role in Roles.ROLES: p["role"]=role

# Pure scoring for a temporary replacement. General skill cannot compensate
# for a completely untrained specialty; form only breaks closer contests.
static func cover_score(p: Dictionary,role: String,contract: String="",form: float=1.0) -> float:
	var value:=Allocation.role_score(p,role)+clampf(form,0.5,1.5)*8.0
	if preferred(p)==role: value+=25.0
	elif qualified(p,role): value+=12.0
	if contract==role: value+=10.0
	return value

# Exact maximum-cardinality, maximum-score cover of the missing positions.
# At most 32 states per reserve; incumbents are not shuffled to fill a vacancy.
# Each reserve can occupy exactly one role. Inputs and contracts are immutable.
static func select_cover(candidates: Array,missing: Array) -> Array:
	if missing.is_empty() or missing.size()>5: return []
	var seen_roles: Dictionary={}
	for role in missing:
		if not role in Roles.ROLES or seen_roles.has(role): return []
		seen_roles[role]=true
	var states: Dictionary={0:{"score":0.0,"picks":[]}}
	var seen: Dictionary={}
	for row in candidates:
		var p: Dictionary=row.get("person",{})
		var id:=str(p.get("id",""))
		if id.is_empty() or seen.has(id): continue
		seen[id]=true
		var values: Array[float]=[]
		for role in missing:
			values.append(cover_score(p,role,str(row.get("contract","")),float(row.get("form",1.0))))
		var next:=states.duplicate()
		for mask in range(1<<missing.size()):
			if not states.has(mask): continue
			var state: Dictionary=states[mask]
			for r in range(missing.size()):
				var bit:=1<<r
				if (mask&bit)!=0: continue
				var target:=mask|bit
				var score:=float(state["score"])+values[r]
				if not next.has(target) or score>float(next[target]["score"]):
					var picks: Array=state["picks"].duplicate()
					picks.append({"person":p,"role":missing[r]})
					next[target]={"score":score,"picks":picks}
		states=next
	var best: Dictionary=states[0]
	for mask in range(1<<missing.size()):
		if not states.has(mask): continue
		var candidate: Dictionary=states[mask]
		if candidate["picks"].size()>best["picks"].size() or (candidate["picks"].size()==best["picks"].size() and float(candidate["score"])>float(best["score"])):
			best=candidate
	return best["picks"]
