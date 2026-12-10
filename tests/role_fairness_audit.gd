extends RefCounted
const Roles = preload("res://scripts/role_system.gd")
const World = preload("res://scripts/faceit_world.gd")
const Negotiation = preload("res://scripts/role_negotiation.gd")

static func profile(i: int, wanted: String, mastery: float) -> Dictionary:
	var p := {"id":"qa_role_%d"%i,"name":"QA %d"%i,"preferred_role":wanted,"skill":60.0,"role_skills":{},"role_matches":{},"respect":20.0}
	for role in Roles.ROLES:
		p["role_skills"][role]=mastery if role==wanted else 45.0
		p["role_matches"][role]=100 if role==wanted else 10
	return p

static func controller_rules() -> void:
	var rules = preload("res://scripts/match_controller_rules.gd")
	var a: Dictionary={"id":"you","dynamic_career":{"motivation":70.0}}
	var b: Dictionary={"id":"npc_0001","dynamic_career":{"motivation":70.0}}
	for i in range(50):
		rules.record_match(a,i+1,0.5+(i%10)*0.1,i%3==0)
		rules.record_match(b,i+1,0.5+(i%10)*0.1,i%3==0)
		rules.record_recovery(a,i+1,"SLEEP")
		rules.record_recovery(b,i+1,"SLEEP")
		assert(a["dynamic_career"]==b["dynamic_career"] and rules.motivation_modifier(a)==rules.motivation_modifier(b))
	var roster: Array=[]
	for i in range(10): roster.append({"id":str(i) if i!=0 else "you"})
	var lobby: Dictionary={"party_groups":[["you","1","2"],["5","6","7"],["you","1"],["7","6"]],"party_ids":["1","2"]}
	assert(is_equal_approx(rules.party_bonus(lobby,roster,0),0.2) and is_equal_approx(rules.party_bonus(lobby,roster,1),0.2))
	assert(is_zero_approx(rules.party_bonus({"party_groups":[["you","5"]]},roster,0)))
	print("PASS: 50 identical motivation sequences; symmetric premade groups, duplicate and cross-team rejection")

static func run(c: Dictionary) -> void:
	controller_rules()
	var team: Array = []
	for i in range(5): team.append(profile(i,["AWP","AWP","ENTRY","SUPPORT","IGL"][i],95.0 if i==1 else 60.0))
	for seed in range(256):
		var context := {"seed":seed,"style":"BALANCED","actor_id":"qa_role_0"}
		var automatic := Roles.assign(team,"AWP",false,"WINDOW","MIRAGE",context)
		var controlled: Array=team.duplicate(true)
		controlled[0]["id"]="you"
		context["actor_id"]="you"
		for style in Negotiation.STYLES:
			context["style"]=style
			var plan := Roles.assign(controlled,"AWP",true,"WINDOW","MIRAGE",context)
			assert(plan["roles"]["you"]==automatic["roles"]["qa_role_0"] and plan["ct"]["you"]==automatic["ct"]["qa_role_0"])
			assert(plan["roles"]["qa_role_1"]=="AWP" and plan["ct"]["qa_role_1"]=="WINDOW")
			assert(plan["reactions"].size()==5)
	# Background simulation passes its legacy default ENTRY request. It must
	# not silently replace any NPC's personal request on a NPC-only roster.
	var npc_lobby := {"ours":team.duplicate(true),"theirs":team.duplicate(true),"auto_role_seed":152}
	Roles.prepare(npc_lobby,"ENTRY",true,"WINDOW","MIRAGE")
	for member in npc_lobby["ours"]:
		assert(npc_lobby["role_plan_ours"]["role_requests"][member["id"]]==member["preferred_role"])
	var manual: Array=team.duplicate(true)
	manual[0]["id"]="you"
	var changed := Roles.assign(manual,"RIFLER",true,"","MIRAGE")
	assert(changed["role_requests"]["you"]=="RIFLER")
	# Ties are seed-driven instead of the first participant or a controller ID.
	team[0]["role_skills"]["AWP"]=95.0
	var wins := 0
	for seed in range(256):
		var plan := Roles.assign(team,"",false,"","MIRAGE",{"seed":seed,"style":"BALANCED","actor_id":"qa_role_0"})
		wins+=int(plan["roles"]["qa_role_0"]=="AWP")
	assert(wins>70 and wins<186,"Equal AWP profiles must not always favour the first slot")
	print("PASS: controller-neutral role/CT assignment, 1024 paired style cases, equal-profile tie wins ",wins,"/256")
	var rng := RandomNumberGenerator.new()
	rng.seed=930144
	for elo in [650,1500,2500,4000]:
		c["elo"]=elo
		var m := {"lobbies":0,"teams":0,"claims":0,"preferred":0,"contested_teams":0,"contested_roles":0,"contested_losers":0,"strong_reactions":0,"human_requested":0,"human_got":0,"human_contested":0,"human_contested_won":0,"npc_requested":0,"npc_got":0,"uncontested_denied":0,"by_role":{}}
		for role in Roles.ROLES: m["by_role"][role]=[0,0,0,0]
		for i in range(25):
			c["preferred_role"]=Roles.ROLES[i%5]
			var map_name: String=["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"][i%5]
			var lobby := World.make_lobby(c,[],map_name,elo*100+i)
			if lobby.is_empty(): continue
			m["lobbies"]+=1
			var ctx := {"seed":Negotiation.roll_seed(lobby["ours"],{},rng),"style":"BALANCED","actor_id":"you"}
			Roles.prepare(lobby,str(c["preferred_role"]),false,"",map_name,ctx)
			for side in ["ours","theirs"]:
				var plan: Dictionary=lobby["role_plan_"+side]
				var wants: Dictionary=plan["role_requests"]
				var claims := Roles.Allocation.claims(wants)
				var disputes: Array=plan["disputes"]
				m["teams"]+=1
				m["contested_teams"]+=int(not disputes.is_empty())
				m["contested_roles"]+=disputes.size()
				var unique_roles := {}
				var unique_positions := {}
				for p in lobby[side]:
					var id := str(p["id"])
					var wanted: String=wants[id]
					var got: bool=plan["roles"][id]==wanted
					var contested: bool=claims[wanted].size()>1
					unique_roles[plan["roles"][id]]=true
					unique_positions[plan["ct"][id]]=true
					m["claims"]+=1
					m["preferred"]+=int(got)
					m["by_role"][wanted][0]+=1
					m["by_role"][wanted][1]+=int(got)
					m["by_role"][wanted][2]+=int(contested)
					if id=="you":
						m["human_requested"]+=1
						m["human_got"]+=int(got)
						m["human_contested"]+=int(contested)
						m["human_contested_won"]+=int(contested and got)
					else:
						m["npc_requested"]+=1
						m["npc_got"]+=int(got)
					if not got:
						m["uncontested_denied"]+=int(not contested)
						if contested:
							m["contested_losers"]+=1
							var strong: bool=plan["reactions"][id]["state"] in ["ARGUES","WITHDRAWS"]
							m["strong_reactions"]+=int(strong)
							m["by_role"][wanted][3]+=int(strong)
				assert(unique_roles.size()==5 and unique_positions.size()==5)
		assert(int(m["lobbies"])>0)
		assert(int(m["uncontested_denied"])==0,"A sole claimant must receive their requested role")
		print("ROLE_CENSUS ",elo," ",JSON.stringify(m))
	print("PASS: actual world matchmaking role census across four Elo bands")
