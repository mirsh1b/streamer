extends RefCounted

# Controller-neutral allocation. The caller supplies initialized profiles and
# actual requests. Identity is used only as a dictionary key, never as a bonus.
const ROLES = ["ENTRY", "AWP", "SUPPORT", "RIFLER", "IGL"]
const FIT = {"ENTRY":["aim","reaction","movement"],"AWP":["aim","reaction","positioning"],"RIFLER":["aim","spray","crosshair"],"SUPPORT":["utility","communication","positioning"],"IGL":["game_sense","communication","positioning"]}

static func role_fit(p: Dictionary, role: String) -> float:
	var a: Dictionary = p.get("development",{}).get("attributes",{})
	var base := float(p.get("skill",34.0))
	var keys: Array = FIT.get(role,["aim","game_sense","positioning"])
	var total := 0.0
	for key in keys: total += float(a.get(key,base))
	return total / float(keys.size())

static func role_score(p: Dictionary, role: String, ranked: bool = true) -> float:
	var mastery := float(p.get("role_skills",{}).get(role,p.get("skill",34.0)))
	return mastery*0.8+role_fit(p,role)*0.2 if ranked else mastery

static func requests(team: Array, requested: String = "", actor: String = "you") -> Dictionary:
	var wanted := {}
	for p in team:
		var id := str(p["id"])
		var role := str(p.get("requested_role",p.get("preferred_role","ENTRY")))
		if id==actor and requested in ROLES: role=requested
		if not role in ROLES: role=str(p.get("preferred_role","ENTRY"))
		wanted[id]=role if role in ROLES else "ENTRY"
	return wanted

static func claims(wanted: Dictionary) -> Dictionary:
	var out := {}
	for id in wanted:
		var role: String = wanted[id]
		if not out.has(role): out[role]=[]
		out[role].append(id)
	return out

static func _pick(scores: Array[Dictionary], permutations: Array, seed_value: int) -> Array:
	var best_score := -INF
	var tied: Array = []
	for option in permutations:
		var total := 0.0
		for i in range(5): total+=float(scores[i][option[i]])
		if total>best_score+0.00000001:
			best_score=total
			tied=[option]
		elif absf(total-best_score)<=0.00000001:
			tied.append(option)
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value
	return tied[rng.randi_range(0,tied.size()-1)]

static func assign_roles(team: Array, wanted: Dictionary, permutations: Array, seed_value: int, ranked: bool = true) -> Dictionary:
	var claimants := claims(wanted)
	var highest := {}
	# Keep only the requested score. Other claimed roles are impossible, so
	# evaluating them would do work for a result that is immediately discarded.
	var requested_scores: Dictionary = {}
	for p in team:
		var id := str(p["id"])
		var role: String = wanted[id]
		var score := role_score(p,role,ranked)
		requested_scores[id]=score
		highest[role]=maxf(float(highest.get(role,-INF)),score)
	var scores: Array[Dictionary] = []
	for p in team:
		var id := str(p["id"])
		var by_role := {}
		var wanted_role: String = wanted[id]
		for role in ROLES:
			# Every claimed role belongs to one of its claimants. Only vacant roles are filled.
			if role!=wanted_role and claimants.has(role):
				by_role[role]=-INF
				continue
			var value := float(requested_scores[id]) if role==wanted_role else role_score(p,role,ranked)
			if role==wanted_role:
				if ranked:
					var mastery := role_score(p,role,false)
					var others := 0.0
					for alt in ROLES:
						if alt!=role: others+=role_score(p,alt,false)/4.0
					value+=13.0+maxf(0.0,value-50.0)*0.65+clampf((mastery-others)*0.15,0.0,5.0)
					value+=2.5*(float(requested_scores[id])-float(highest[role]))
				else:
					value+=11.0
				value+=clampf(float(p.get("respect",0.0))*0.05,0.0,5.0)
				if claimants[role].size()>1:
					value+=1.0+minf(3.0,log(1.0+maxf(0.0,float(p.get("role_matches",{}).get(role,0))))*0.7)
			by_role[role]=value
		scores.append(by_role)
	var selected := _pick(scores,permutations,seed_value)
	var out := {}
	for i in range(5): out[str(team[i]["id"])]=selected[i]
	return out

# Each CT request has the same value and is settled by actual role proficiency.
# The default positions are unique; manual requests cannot seize a slot.
static func assign_positions(team: Array, roles: Dictionary, defaults: Dictionary, wanted: Dictionary, positions: Array, permutations: Array, seed_value: int, ranked: bool = true) -> Dictionary:
	# If nobody claims the same position, assigning every request is the
	# exact optimum. Avoid the second 120-permutation search on ordinary maps.
	var occupied := {}
	for pos in wanted.values(): occupied[pos]=true
	if occupied.size()==5: return wanted.duplicate()
	var scores: Array[Dictionary] = []
	for p in team:
		var id := str(p["id"])
		var by_role := {}
		for i in range(5):
			var pos: String = positions[i]
			var value := 1.0 if pos==defaults[id] else 0.0
			if pos==wanted[id]: value+=100.0+role_score(p,str(roles[id]),ranked)
			by_role[ROLES[i]]=value
		scores.append(by_role)
	var selected := _pick(scores,permutations,seed_value^0x3c6ef372)
	var out := {}
	for i in range(5): out[str(team[i]["id"])]=positions[ROLES.find(selected[i])]
	return out
