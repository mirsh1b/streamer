extends SceneTree
const Aim = preload("res://scripts/aim_hub.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Injuries = preload("res://scripts/player_injuries.gd")
const Special = preload("res://scripts/special_npc.gd")
const World = preload("res://scripts/faceit_world.gd")
const Attributes = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var checked := 0
	for version in [1,Aim.RATING_VERSION]:
		var career := {"day":9,"calendar":{"minute":1200},"faceit_players":[],"aim_hub":{"rating_version":version,"npc_delta":{}}}
		for i in range(16):
			var id := "npc_%04d"%i
			career["faceit_players"].append({"id":id,"name":id,"elo":1300+i*80,"matches":i*30,"skill":35.0+i*2.0,"career_life":{"club":""},"condition":{"fatigue":0.0}})
			career["aim_hub"]["npc_delta"][id]=i*150 if version>=Aim.RATING_VERSION else i*15
		career["faceit_players"].append({"id":Special.ID,"name":Special.NAME,"elo":650,"matches":0,"skill":89.0,"career_life":{"club":""},"condition":{"fatigue":0.0}})
		career["live_faceit"]={"active":[{"lobby":{"ours":[{"id":"npc_alt_0000_1"}],"theirs":[{"id":"npc_0001"}]}}]}
		career["shared_faceit_queue"]={"human":{"ids":["npc_0002"],"party":["npc_0003"]},"entries":{"npc_0004":{}}}
		career["cybershoke"]={"roster_until":8*1440+1210,"ids":{"npc_0005":true}}
		career["faceit_players"][6]["npc_activity"]={"aim_start":8*1440+1190,"aim_until":8*1440+1210}
		for seed in range(6):
			for cap in [0,1250,2200]:
				var before: Dictionary = career.duplicate(true)
				var after: Dictionary = career.duplicate(true)
				var a := RandomNumberGenerator.new()
				var b := RandomNumberGenerator.new()
				a.seed=seed*7919
				b.seed=a.seed
				var expected := _reference_candidates(before,a,8,["npc_0007"],200,cap,true)
				var actual := Aim._cup_candidates(after,b,8,["npc_0007"],200,cap,true)
				assert(actual==expected and a.state==b.state,"Candidate order or RNG changed")
				assert(before==after,"Candidate selection changed save state")
				for id in ["npc_0000","npc_0001","npc_0002","npc_0003","npc_0004","npc_0005","npc_0006","npc_0007"]:
					assert(not id in actual,"Busy or excluded identity entered a cup: "+id)
				checked+=1
	print("PASS: %d exact AIM candidate selections, RNG and state parity"%checked)
	quit()

# Independent pre-optimization rating path.
func _reference_rating(c: Dictionary,p: Dictionary) -> int:
	if p.get("id","you")=="you": return int(Aim.state(c)["elo"])
	var s := Aim.state(c)
	if int(s["rating_version"])>=Aim.RATING_VERSION: return clampi(int(s["npc_delta"].get(str(p["id"]),0)),0,4000)
	var a := Attributes.ensure(p)
	var average := (Aim._weighted(a["attributes"],"RIFLE")+Aim._weighted(a["attributes"],"PISTOL")+Aim._weighted(a["attributes"],"AWP"))/3.0
	return clampi(roundi(1000.0+(average-35.0)*24.0)+int(Aim.state(c)["npc_delta"].get(p["id"],0))+int((float(a.get("consistency",50.0))-50.0)*2.0),100,4000)

func _reference_cup_rating(c: Dictionary,p: Dictionary) -> int:
	if int(Aim.state(c)["rating_version"])>=Aim.RATING_VERSION: return _reference_rating(c,p)
	var a := Attributes.ensure(p)
	var average := (Aim._weighted(a["attributes"],"RIFLE")+Aim._weighted(a["attributes"],"PISTOL")+Aim._weighted(a["attributes"],"AWP"))/3.0
	var baseline := roundi(1000.0+(average-35.0)*24.0)
	return maxi(baseline,_reference_rating(c,p))

func _reference_candidates(c: Dictionary, rng: RandomNumberGenerator, count: int, excluded: Array = [], first_prize: int = 200, max_elo: int = 0, prefer_special: bool = false) -> Array:
	var candidates: Array = []
	for p in c.get("faceit_players",[]):
		var id := str(p["id"])
		if id in excluded or Moderation.banned(c,id) or Injuries.blocked(p,int(c.get("day",1))) or Activity.faceit_busy(c,id) or Activity.dm_busy(c,id,int(c.get("day",1)),int(c.get("calendar",{}).get("minute",480))) or Activity.aim_busy(p,int(c.get("day",1)),int(c.get("calendar",{}).get("minute",480))):
			continue
		var weight := Aim.activity_weight(c,p,true,int(c.get("day",1)),first_prize)
		if weight<=0.0 or (max_elo>0 and _reference_cup_rating(c,p)>max_elo):
			continue
		var priority := -log(maxf(0.0000001,rng.randf()))/weight
		if prefer_special and Special.is_identity(id) and Special.wants_cup(int(c.get("day",1))):
			if not id in World.live_ids(c) and not Activity.dm_busy(c,id,int(c.get("day",1)),int(c.get("calendar",{}).get("minute",480))):
				priority=-1.0
		candidates.append({"id":id,"priority":priority})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["priority"])<float(b["priority"]))
	var result: Array = []
	for i in range(mini(count,candidates.size())):
		result.append(candidates[i]["id"])
	return result

