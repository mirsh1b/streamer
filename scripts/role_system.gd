extends RefCounted

const Attributes = preload("res://scripts/player_attributes.gd")
const Negotiation = preload("res://scripts/role_negotiation.gd")
const RankedModel = preload("res://scripts/ranked_match_model.gd")
const Choice = preload("res://scripts/role_choice.gd")
const Allocation = preload("res://scripts/role_allocation.gd")
const ROLES = Choice.ROLES
const DESCRIPTIONS = {"ENTRY":"Opening fights / space", "AWP":"Long-range picks", "SUPPORT":"Utility / assists", "RIFLER":"Rifle duels / trades", "IGL":"Team coordination"}
const POSITIONS = {"MIRAGE":["A ANCHOR","CONNECTOR","WINDOW","SHORT","B ANCHOR"], "INFERNO":["A PIT","A SITE","ARCH","BANANA","B SITE"], "ANCIENT":["A SITE","MID","DONUT","CAVE","B SITE"], "NUKE":["A SITE","RAMP","OUTSIDE","SECRET","B SITE"], "ANUBIS":["A SITE","MID","CANAL","CONNECTOR","B SITE"]}

static func positions(map_name: String) -> Array:
	return POSITIONS.get(map_name, POSITIONS["MIRAGE"])

static func preferred_ct(map_name: String, role: String) -> String:
	var order: Array = {"MIRAGE":[1,2,4,0,3],"INFERNO":[3,2,4,0,1],"ANCIENT":[1,2,4,0,3],"NUKE":[1,2,4,3,0],"ANUBIS":[1,2,4,0,3]}.get(map_name,[1,2,4,0,3])
	return str(positions(map_name)[order[maxi(0,ROLES.find(role))]])

static func _seed_role(id: String,rng: RandomNumberGenerator) -> String:
	return str({"you":"ENTRY","npc_0000":"RIFLER","npc_0001":"SUPPORT","npc_0002":"AWP","npc_0003":"IGL"}.get(id,ROLES[rng.randi_range(0,4)]))

# Legacy signature profiles could acquire a second, incorrectly seeded specialty.
# Only repair a deterministic off-role with limited training/experience.
static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func repair_early_signature(p: Dictionary) -> bool:
	if bool(p.get("role_initialization_v2",false)): return false
	var data: Dictionary=p.get("development",{}) if p.get("development",{}) is Dictionary else {}
	if not bool(data.get("signature_initialized_v3",false)): return false
	var id := str(p.get("id",""))
	var main := str(p.get("preferred_role",""))
	if id.is_empty() or id=="you" or not main in ROLES: return false
	var raw_day: Variant = data.get("age_day")
	var raw_training: Variant = data.get("training_units",0.0)
	if not _number(raw_day) or not _number(raw_training) or not _number(p.get("skill")): return false
	var day := int(raw_day)
	if day<1 or day>60 or float(raw_training)<0.0 or float(raw_training)>60.0: return false
	var rng := RandomNumberGenerator.new()
	rng.seed=absi(id.hash())+9137
	var legacy := _seed_role(id,rng)
	if legacy==main: return false
	if not p.get("role_skills") is Dictionary or not p.get("role_matches") is Dictionary: return false
	var scores: Dictionary=p["role_skills"]
	var counts: Dictionary=p["role_matches"]
	var raw_matches: Variant=counts.get(legacy,0)
	if not _number(raw_matches) or not _number(scores.get(legacy)) or not _number(scores.get(main)): return false
	var matches := int(raw_matches)
	var base := float(p["skill"])
	if matches<0 or matches>50 or float(scores[legacy])<base+3.0: return false
	var credit := float(matches)*0.1+float(raw_training)*0.1
	var repaired := snappedf(clampf(base-7.0+credit,1.0,Attributes.role_limit(data,false)),0.001)
	if repaired>=float(scores[legacy]): return false
	scores[legacy]=repaired
	p["role_initialization_v2"]=true
	return true

# Check every active NPC, but leave valid, earned mastery and counters untouched.
static func audit_legacy_profile(p: Dictionary) -> bool:
	var repaired := repair_early_signature(p)
	var main := str(p.get("preferred_role",""))
	var scores: Dictionary = p.get("role_skills",{}) if p.get("role_skills") is Dictionary else {}
	var counts: Dictionary = p.get("role_matches",{}) if p.get("role_matches") is Dictionary else {}
	var data: Dictionary = p.get("development",{}) if p.get("development") is Dictionary else {}
	var invalid := not main in ROLES or not p.get("role_matches") is Dictionary or scores.has("LURK") or counts.has("LURK")
	for role in ROLES:
		var score: Variant = scores.get(role)
		var count: Variant = counts.get(role,0)
		if not _number(score) or float(score)<1.0 or float(score)>100.0:
			invalid = true
		elif data.has("talent_class") and data["talent_class"]!="PLAYER" and float(score)>Attributes.role_limit(data,role==main)+0.001:
			invalid = true
		if not _number(count) or float(count)<0.0 or floorf(float(count))!=float(count):
			invalid = true
	if invalid:
		init_profile(p)
	return repaired or invalid

static func init_profile(p: Dictionary) -> void:
	var id := str(p.get("id", "you"))
	var base := clampf(float(p.get("skill", 34.0)), 1.0, 100.0)
	var scores: Dictionary = p.get("role_skills", {}) if p.get("role_skills", {}) is Dictionary else {}
	if scores.has("LURK"):
		scores["RIFLER"] = scores.get("RIFLER", scores["LURK"])
		scores.erase("LURK")
	if p.get("preferred_role", "") == "LURK":
		p["preferred_role"] = "RIFLER"
	var counts: Dictionary = p.get("role_matches", {}) if p.get("role_matches", {}) is Dictionary else {}
	for role in ROLES+["LURK"]:
		if counts.has(role):
			var value: Variant = counts[role]
			counts[role] = maxi(0,int(value)) if (value is int or value is float) and is_finite(float(value)) else 0
	if counts.has("LURK"):
		counts["RIFLER"] = int(counts.get("RIFLER", 0)) + int(counts["LURK"])
		counts.erase("LURK")
	var complete: bool = ROLES.has(str(p.get("preferred_role", "")))
	for role in ROLES:
		if not _number(scores.get(role)) or float(scores[role])<1.0 or float(scores[role])>100.0:
			complete = false
	if complete:
		_limit_existing(p,scores)
		p["role_skills"] = scores
		p["role_matches"] = counts
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(id.hash()) + 9137
	var main := _seed_role(id,rng)
	if not p.get("preferred_role", "") in ROLES:
		p["preferred_role"] = main
	# A new player's initial specialization follows the chosen role. Existing
	# mastery values are never overwritten when the preferred role changes.
	var legacy_score_present := main != str(p["preferred_role"]) and _number(scores.get(main))
	main = str(p["preferred_role"])
	for role in ROLES:
		if not _number(scores.get(role)) or float(scores[role])<1.0 or float(scores[role])>100.0:
			var offset := 12.0 if role == main else rng.randf_range(-18.0, 3.0)
			scores[role] = snappedf(clampf(base+offset, 1.0, 100.0), 0.1)
	_limit_existing(p,scores)
	p["role_skills"] = scores
	p["role_matches"] = counts
	if legacy_score_present: repair_early_signature(p)
	p["role_initialization_v2"]=true

static func _limit_existing(p: Dictionary, scores: Dictionary) -> void:
	var data: Dictionary = p.get("development",{}) if p.get("development",{}) is Dictionary else {}
	if not data.has("talent_class") or data["talent_class"]=="PLAYER":
		return
	for role in ROLES:
		scores[role] = minf(float(scores[role]),Attributes.role_limit(data,role==p["preferred_role"]))

static func player_data(career: Dictionary) -> Dictionary:
	var p := {"id":"you","development":career.get("development",{}),"skill":career.get("skill",34.0),"preferred_role":career.get("preferred_role","ENTRY"),"role_skills":career.get("role_skills",{}),"role_matches":career.get("role_matches",{})}
	init_profile(p)
	career["preferred_role"] = p["preferred_role"]
	career["role_skills"] = p["role_skills"]
	career["role_matches"] = p["role_matches"]
	return p

static func skill(p: Dictionary, role: String) -> float:
	init_profile(p)
	return float(p["role_skills"].get(role,p.get("skill",34.0)))

static func train(p: Dictionary, role: String, amount: float) -> void:
	if not role in ROLES:
		return
	init_profile(p)
	var scores: Dictionary = p["role_skills"]
	var old := float(scores[role])
	if amount <= 0.0:
		scores[role] = snappedf(clampf(old + amount,1.0,100.0),0.001)
		return
	var data: Dictionary = p.get("development", {})
	var potential := float(data.get("potential", 99.0))
	var base := float(p.get("skill",34.0))
	var cap := minf(Attributes.role_limit(data,role==p["preferred_role"]), minf(potential + 8.0, base + (22.0 if role == p["preferred_role"] else 14.0)))
	var gain := amount * clampf((cap-old)/25.0, 0.0, 1.0)
	scores[role] = snappedf(minf(maxf(old,cap),old+gain),0.001)

static func experience(p: Dictionary, role: String, amount: float = 0.35) -> void:
	if not role in ROLES:
		return
	train(p,role,amount)
	var count: Dictionary = p["role_matches"]
	count[role] = int(count.get(role,0))+1

static var _cached_permutations: Array = []

static func _permutations(remaining: Array, current: Array, out: Array) -> void:
	if remaining.is_empty():
		out.append(current)
		return
	for i in range(remaining.size()):
		var rest := remaining.duplicate()
		var value: String = rest.pop_at(i)
		var next := current.duplicate()
		next.append(value)
		_permutations(rest,next,out)

static func _temperament(id: String) -> float:
	var bucket := absi(id.hash()) % 100
	return 1.0 if bucket < 14 else (0.25 if bucket < 48 else 0.5)

static func warm_cache() -> void:
	if _cached_permutations.is_empty():
		_permutations(ROLES, [], _cached_permutations)

static func assign(team: Array, requested: String = "", insist: bool = false, ct_choice: String = "", map_name: String = "MIRAGE", context: Dictionary = {}, model_version: int = RankedModel.VERSION) -> Dictionary:
	if team.size()!=5: return {}
	warm_cache()
	for p in team: init_profile(p)
	var evaluation_context := context.duplicate() if not context.is_empty() else auto_context(team,0)
	# A caller's explicit request defaults to the human adapter only. An
	# automatic NPC context must never redirect that request to a random NPC.
	var actor := str(context.get("actor_id","you")) if not requested.is_empty() or not ct_choice.is_empty() else str(evaluation_context.get("actor_id","you"))
	var seed_value := int(evaluation_context.get("seed",0))
	var ranked := model_version>=RankedModel.VERSION
	var wanted := Allocation.requests(team,requested,actor)
	var assignments := Allocation.assign_roles(team,wanted,_cached_permutations,seed_value,ranked)
	var defaults := {}
	var requested_positions := {}
	var map_positions := positions(map_name)
	for p in team:
		var id := str(p["id"])
		defaults[id]=preferred_ct(map_name,str(assignments[id]))
		var choice := str(p.get("requested_ct",""))
		if id==actor and ct_choice in map_positions: choice=ct_choice
		requested_positions[id]=choice if choice in map_positions else defaults[id]
	var ct := Allocation.assign_positions(team,assignments,defaults,requested_positions,map_positions,_cached_permutations,seed_value,ranked)
	evaluation_context["actor_id"]=actor
	evaluation_context["requested_role"]=requested
	evaluation_context["role_requests"]=wanted
	# Insistence and conversational style affect reactions, not role ownership.
	evaluation_context["insist"]=insist or bool(evaluation_context.get("insist",false))
	var plan := {"roles":assignments,"ct":ct,"map":map_name,"role_requests":wanted,"ct_requests":requested_positions,"role_policy":2}
	var outcome := Negotiation.evaluate(team,assignments,ct,requested_positions,evaluation_context)
	plan.merge(outcome,true)
	plan["style"]=evaluation_context.get("style","BALANCED")
	if assignments.has("you"):
		plan["chat"].append("YOU: %s / CT %s" % [assignments["you"],ct["you"]])
	return plan

static func auto_context(team: Array, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var seed := Negotiation.roll_seed(team,{},rng)
	var actor := str(team[rng.randi_range(0,team.size()-1)]["id"]) if not team.is_empty() else ""
	var roll := rng.randf()
	var style := "TEAM FIRST" if roll<0.20 else ("SHOW SKILL" if roll<0.35 else ("FIRM" if roll<0.45 else "BALANCED"))
	return {"style":style,"seed":seed,"actor_id":actor,"insist":style=="FIRM"}

static func prepare(lobby: Dictionary, requested: String = "", insist: bool = false, ct_choice: String = "", map_name: String = "MIRAGE", context: Dictionary = {}) -> void:
	if lobby.get("ours",[]).size()!=5 or lobby.get("theirs",[]).size()!=5:
		return
	var seed_value := int(lobby.get("auto_role_seed",context.get("seed",0)))
	var ours_context := context if not context.is_empty() else auto_context(lobby["ours"],seed_value)
	# Explicit UI requests belong to the controller; automatic requests can
	# belong to any member, including an NPC on either side.
	var has_human: bool = lobby["ours"].any(func(p): return str(p.get("id",""))=="you")
	var explicit_npc: bool = not context.is_empty() and context.has("actor_id")
	var request_for_ours := requested if has_human or explicit_npc else ""
	var ct_for_ours := ct_choice if has_human or explicit_npc else ""
	if has_human and not explicit_npc:
		ours_context=ours_context.duplicate()
		ours_context["actor_id"]="you"
	var theirs_context := auto_context(lobby["theirs"],seed_value ^ 0x7f4a7c15)
	var model_version := clampi(int(lobby.get("round_balance_model",RankedModel.VERSION)),1,RankedModel.VERSION)
	lobby["role_plan_ours"] = assign(lobby["ours"],request_for_ours,insist if has_human or explicit_npc else false,ct_for_ours,map_name,ours_context,model_version)
	lobby["role_plan_theirs"] = assign(lobby["theirs"],"",false,"",map_name,theirs_context,model_version)
	for side in ["ours","theirs"]:
		var plan: Dictionary = lobby["role_plan_"+side]
		for p in lobby[side]:
			var id: String = p["id"]
			p["role"] = plan["roles"][id]
			p["ct_position"] = plan["ct"][id]
			p["role_skill"] = skill(p,p["role"])

static func team_power(team: Array, plan: Dictionary, ct: bool) -> float:
	if team.size()!=5:
		return 0.0
	var total := 0.0
	for p in team:
		var role := str(p.get("role",p.get("preferred_role","ENTRY")))
		var aptitude := skill(p,role)
		var weight: float = {"ENTRY":1.3,"AWP":1.15,"SUPPORT":1.2,"RIFLER":1.0,"IGL":1.35}.get(role,1.0)
		if ct:
			weight = {"ENTRY":0.95,"AWP":1.4,"SUPPORT":1.15,"RIFLER":1.2,"IGL":1.3}.get(role,1.0)
		total += (aptitude-float(p.get("skill",34.0)))*weight
		if ct and p.get("ct_position","") == preferred_ct(str(plan.get("map","MIRAGE")),role):
			total += 3.0
	return total*0.9-float(plan.get("friction",0.0))*1.6

static func event_weight(p: Dictionary, event: String) -> float:
	var role := str(p.get("role","ENTRY"))
	var aptitude := float(p.get("role_skill",p.get("skill",34.0)))
	var factor := 1.0
	match event:
		"kill": factor = {"ENTRY":1.20,"AWP":1.28,"SUPPORT":0.82,"RIFLER":1.06,"IGL":0.88}.get(role,1.0)
		"death": factor = {"ENTRY":1.35,"AWP":0.85,"SUPPORT":1.0,"RIFLER":0.76,"IGL":1.0}.get(role,1.0)
		"assist": factor = {"ENTRY":0.85,"AWP":0.65,"SUPPORT":1.9,"RIFLER":0.7,"IGL":1.35}.get(role,1.0)
	return maxf(0.1, factor*(0.6+aptitude/55.0) if event!="death" else factor*(1.4-aptitude/150.0))

static func pick(profiles: Array, candidates: Array, event: String, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for i in candidates:
		total += event_weight(profiles[i],event)
	var point := rng.randf()*total
	for i in candidates:
		point -= event_weight(profiles[i],event)
		if point <= 0.0:
			return int(i)
	return int(candidates.back())
