extends RefCounted
# Official club roles are tactical assignments, not array positions.
# No RNG, no mutation of player attributes or recorded match histories.
const Roles = preload("res://scripts/role_system.gd")
const Allocation = preload("res://scripts/role_allocation.gd")
const Nicknames = preload("res://scripts/npc_nicknames.gd")

static func reference(p: Dictionary) -> String:
	var info: Dictionary=Nicknames.REAL_PROFILES.get(str(p.get("id","")),{})
	var role := str(info.get("role",""))
	return role if bool(info.get("role_known",false)) and role in Roles.ROLES else ""

static func preferred(p: Dictionary) -> String:
	var role := reference(p)
	if role.is_empty(): role=str(p.get("preferred_role",""))
	return role if role in Roles.ROLES else ""

static func specialization_bonus(p: Dictionary,role: String) -> float:
	if role!=preferred(p): return 0.0
	if reference(p).is_empty(): return 120.0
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
		var p: Dictionary=raw.duplicate(true)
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
