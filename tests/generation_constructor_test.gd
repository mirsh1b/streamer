extends SceneTree
const Gen=preload("res://scripts/npc_generations.gd")
const A=preload("res://scripts/player_attributes.gd")
const Data=preload("res://scripts/game_data.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Activity=preload("res://scripts/npc_activity.gd")
const Roles=preload("res://scripts/role_system.gd")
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
	assert(roles.size()==5 and directions.size()==3)
	print("CAREER DIRECTIONS ",directions)
	print("PASS: 1000 actual newcomer profiles, unique names, exact ceilings, equal starting Elo, save continuation; roles=",roles)
	quit()
