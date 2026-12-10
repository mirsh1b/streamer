extends SceneTree

const Sim = preload("res://scripts/match_simulator.gd")
const Model = preload("res://scripts/ranked_match_model.gd")
const A = preload("res://scripts/player_attributes.gd")
const Roles = preload("res://scripts/role_system.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Live = preload("res://scripts/live_faceit.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")
const AC = preload("res://scripts/faceit_anticheat.gd")
const MAPS = ["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"]

func profile(i: int, value: float, role: String) -> Dictionary:
	var p := {"id":"qa_fair_%d"%i,"name":"ordinary_%d"%i,"skill":value,"elo":3000,"preferred_role":role,"role_skills":{},"role_matches":{}}
	var data := A.ensure(p)
	var caps := {}
	for key in A.MECHANICS+A.MENTAL:
		data["attributes"][key]=value
		caps[key]=99.0
	for key in A.MAPS: data["maps"][key]=value
	data["talent_class"]="PLAYER"
	data["talent_version"]=A.TALENT_VERSION
	data["attribute_caps"]=caps
	data["potential"]=99.0
	data["consistency"]=75.0
	p["skill"]=value
	for key in Roles.ROLES: p["role_skills"][key]=value
	p["condition"]={"form":55.0,"fatigue":0.0,"confidence":50.0,"trend":0.0,"steps":0,"strain":0.0,"history":[]}
	return p

func lobby_for(players: Array, seed: int, version: int=Model.VERSION) -> Dictionary:
	var map_name: String=MAPS[posmod(seed,MAPS.size())]
	var job := Batch.job(players.slice(0,5),players.slice(5,10),map_name,seed)
	var lobby: Dictionary=job["lobby"]
	lobby["map"]=map_name
	lobby["round_balance_model"]=version
	lobby["rating_model_version"]=Sim.RatingV2.CURRENT
	lobby["overtime_rules_version"]=Sim.ScoreRules.CURRENT
	return lobby

func ledger(result: Dictionary) -> Array:
	var rows: Array=[]
	for p in result["scoreboard"]:
		rows.append([p["id"],p["role"],p["ct_position"],p["playing_style"],p["kills"],p["deaths"],p["assists"],p["damage"],p["rating"],p["rounds"],p["headshots"],p["kas"]])
	var rounds: Array=[]
	for r in result["rounds"]:
		var events: Array=[]
		for e in r["events"]:
			events.append([e["type"],e["actor"],e["target"],e.get("damage",-1),e.get("headshot",false),e.get("trade",false)])
		rounds.append([r["winner"],r["our_score"],r["enemy_score"],r["player_rounds"],r["purchases"],events])
	return [result["our_score"],result["enemy_score"],rows,rounds]

func verify_assists(result: Dictionary) -> int:
	var total:=0
	for r in result["rounds"]:
		var helpers: Dictionary={}
		var killed: Dictionary={}
		var recorded:=0
		for e in r["events"]:
			var kind:=str(e["type"])
			var target:=int(e["target"])
			var damage:=int(e.get("damage",0))
			if kind in ["assist","grenade","flash"]:
				assert(not helpers.has(target) and not killed.has(target))
				assert((int(e["actor"])<5)!=(target<5))
				assert(damage==0 if kind=="flash" else damage>=41 and damage<=65)
				helpers[target]=damage
				total+=1
			elif kind=="kill":
				killed[target]=true
				assert(damage+int(helpers.get(target,0))==100)
		for target in helpers: assert(killed.has(target),"Assist needs a real elimination")
		for p in r["player_rounds"]: recorded+=int(p["assists"])
		assert(recorded==helpers.size())
	return total

func _initialize() -> void:
	assert(Model.assist_chance(1.0,0,1.0,false)==0.0)
	assert(is_equal_approx(Chemistry.observed(100,3.5,14,Model.VERSION),50.0))
	assert(is_equal_approx(Chemistry.observed(100,3.5,27,2),50.0))
	var base: Array=[]
	for i in range(10): base.append(profile(i,75.0,Roles.ROLES[i%5]))
	var renamed: Array=base.duplicate(true)
	for i in range(10):
		renamed[i]["name"]=["donk","ZywOo","m0NESY","NiKo","ropz","anonymous","another","third","fourth","fifth"][i]
		renamed[i]["development"]["signature_style"]="Entry prodigy" if i%2==0 else "Fast AWP"
		renamed[i]["reference_stats"]={"seed_elo":4500}
	var fictional: Dictionary={"id":"npc_0450","name":"ordinary","population_slot":450}
	var changed:=fictional.duplicate()
	changed["name"]="notdonk.exe"
	assert(AC.eligible(fictional)==AC.eligible(changed))
	var specialists: Array=base.slice(0,5).duplicate(true)
	specialists[0]["preferred_role"]="AWP"
	specialists[0]["role_skills"]["AWP"]=95.0
	specialists[1]["preferred_role"]="AWP"
	specialists[1]["role_skills"]["AWP"]=65.0
	var plan:=Roles.assign(specialists,"",false,"","MIRAGE",{},Model.VERSION)
	assert(plan["roles"][specialists[0]["id"]]=="AWP","Higher mastery wins a contested specialty")
	var assists:=0
	var kills:=0
	for seed in range(63000,63040):
		var lobby:=lobby_for(base,seed)
		var original:=Sim.new().simulate_match({},str(lobby["map"]),seed,lobby)
		var renamed_lobby:=lobby_for(renamed,seed)
		var other:=Sim.new().simulate_match({},str(lobby["map"]),seed,renamed_lobby)
		assert(ledger(original)==ledger(other),"Nickname or signature changed combat")
		var uncached:=Sim.new()
		uncached.power_cache_enabled=false
		uncached.match_constants_enabled=false
		uncached.round_terms_enabled=false
		assert(original==uncached.simulate_match({},str(lobby["map"]),seed,lobby))
		assists+=verify_assists(original)
		kills+=int(original["our_kills"])+int(original["enemy_kills"])
	assert(assists>0 and float(assists)/kills>0.20 and float(assists)/kills<0.48)
	var averages: Array=[]
	for value in [60.0,75.0,95.0]:
		var players:=base.duplicate(true)
		players[0]=profile(0,value,Roles.ROLES[0])
		var target_kills:=0
		for seed in range(72000,72100):
			var lobby:=lobby_for(players,seed)
			var r:=Sim.new().simulate_match({},str(lobby["map"]),seed,lobby)
			target_kills+=int(r["scoreboard"][0]["kills"])
		averages.append(target_kills/100.0)
	assert(averages[0]<averages[1] and averages[2]>averages[1]*1.20)
	for version in [1,2,Model.VERSION]:
		var lobby:=lobby_for(base,84000+version,version)
		var sim:=Sim.new()
		sim.start_match({},str(lobby["map"]),84000+version,lobby)
		for i in range(8): sim.play_round()
		var saved: Dictionary=JSON.parse_string(JSON.stringify({"id":"qa","lobby":lobby,"seed":84000+version,"rounds":8}))
		var restored:=Live.new().engine(saved)
		assert(restored.round_balance_model==version)
		assert(ledger(restored.result)==ledger(sim.result),"Saved balance model changed a played round")
	print("PASS: nickname invariance, generic skill advantage, role claims, true assists, cache equivalence, chemistry calibration and versioned LIVE replay. AVG ",averages,"; assists/kills ",float(assists)/kills)
	quit()
