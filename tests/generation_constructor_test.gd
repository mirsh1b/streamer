extends SceneTree
const Gen=preload("res://scripts/npc_generations.gd")
const A=preload("res://scripts/player_attributes.gd")
const Data=preload("res://scripts/game_data.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Activity=preload("res://scripts/npc_activity.gd")
const Roles=preload("res://scripts/role_system.gd")
const ClubRoles=preload("res://scripts/club_role_plan.gd")
func _initialize() -> void:
	var c:=Data.fresh_career()
	c["world_prehistory"]={"generation_seed":"career-alpha"}
	var roles:={}
	var names:={}
	var directions:={}
	var ids:={}
	for i in range(1000):
		var p:=Gen.newcomer(c,i,1)
		var d:Dictionary=p["development"]
		assert(p["matches"]==0 and p["elo"]==Accounts.START_ELO and p["history"].is_empty())
		assert(d["talent_class"]==p["generation_v2"]["kind"])
		assert(d["age"]>=16 and d["age"]<=19)
		assert(d["peak_age"]==p["generation_v2"]["peak_age"])
		var mean:=0.0
		for k in A.MECHANICS+A.MENTAL:
			mean+=float(d["attribute_caps"][k])/10.0
			assert(float(d["attributes"][k])<=float(d["attribute_caps"][k])+0.001)
		assert(absf(mean-float(p["generation_v2"]["target"]))<0.015)
		assert(absf(A.peak_capacity(d)-mean)<0.051)
		var aptitude: Dictionary=d["role_aptitude_v1"]
		assert(aptitude["primary"]==p["preferred_role"] and aptitude["secondary"]!=aptitude["primary"])
		for role in Roles.ROLES:
			assert(p["role_matches"][role]==0 and float(p["role_skills"][role])<=Roles.mastery_limit(p,role)+0.001)
			if role!=aptitude["primary"]: assert(float(p["role_skills"][role])<float(p["role_skills"][aptitude["primary"]]))
		roles[p["preferred_role"]]=int(roles.get(p["preferred_role"],0))+1
		var direction: String=p["generation_v2"]["direction"]
		directions[direction]=int(directions.get(direction,0))+1
		var adult: Dictionary=p.duplicate(true)
		adult["development"]["age"]=23
		if direction=="COMPETITIVE": assert(Activity.category(adult) in ["GRINDER","TALENT"])
		if direction=="CASUAL": assert(Activity.category(adult)=="CASUAL")
		var name:=str(p["name"]).to_lower()
		assert(not names.has(name) and not ids.has(p["id"]))
		names[name]=true
		ids[p["id"]]=true
		c["faceit_players"].append(p)
		var old:Dictionary=d.duplicate(true)
		A.ensure(p)
		assert(old["attributes"]==d["attributes"] and old["attribute_caps"]==d["attribute_caps"])
	var restored:Dictionary=JSON.parse_string(JSON.stringify(c))
	var a:=Gen.newcomer(c,0,500)
	var b:=Gen.newcomer(restored,0,500)
	assert(a["generation_v2"]==b["generation_v2"] and a["id"]==b["id"] and a["name"]==b["name"])
	assert(a["role_skills"]==b["role_skills"] and a["development"]["role_aptitude_v1"]==b["development"]["role_aptitude_v1"])
	_check_role_review(a)
	_check_stable_team_roles(c["faceit_players"].slice(0,6))
	assert(roles.size()==5 and directions.size()==3)
	print("CAREER DIRECTIONS ",directions)
	print("PASS: 1000 actual newcomer profiles, unique names, exact ceilings, equal starting Elo, save continuation; roles=",roles)
	quit()

# Explicit fixture for the review contract. No synthetic match settlements.
func _check_role_review(original: Dictionary) -> void:
	var p: Dictionary=original.duplicate(true)
	var main:=str(p["preferred_role"])
	var secondary:=str(p["development"]["role_aptitude_v1"]["secondary"])
	p["role_skills"][main]=25.0
	p["role_skills"][secondary]=40.0
	for role in Roles.ROLES:
		if role!=main and role!=secondary: p["role_skills"][role]=20.0
	var day:=int(p["debut_day"])+56
	p["role_matches"][secondary]=23
	assert(Roles.review_specialization(p,day).is_empty())
	p["role_matches"][secondary]=24
	assert(Roles.review_specialization(p,day+28).is_empty())
	assert(Roles.review_specialization(p,day+28).is_empty())
	p["role_matches"][secondary]=30
	var mastery: Dictionary=p["role_skills"].duplicate()
	var cap:=Roles.mastery_limit(p,main)
	assert(Roles.review_specialization(p,day+56)==secondary)
	Roles.init_profile(p)
	assert(p["preferred_role"]==secondary and p["role_skills"]==mastery and Roles.mastery_limit(p,main)==cap)
	assert(Roles.review_specialization(p,day+57).is_empty())

func _check_stable_team_roles(players: Array) -> void:
	var record: Dictionary={}
	var five: Array=players.slice(0,5)
	var plan:=ClubRoles.stable_plan(five,record)
	assert(plan.size()==5 and plan.values().size()==5)
	var unique: Dictionary={}
	for role in plan.values(): unique[role]=true
	assert(unique.size()==5)
	five.reverse()
	assert(ClubRoles.stable_plan(five,record)==plan)
	var removed: Dictionary=five.pop_back()
	var missing:=ClubRoles.missing_roles(five,record)
	assert(missing==[plan[removed["id"]]])
	five.append(players[5])
	var replacement:=ClubRoles.stable_plan(five,record)
	assert(replacement[players[5]["id"]]==plan[removed["id"]])
	for p in five:
		if plan.has(p["id"]): assert(replacement[p["id"]]==plan[p["id"]])
