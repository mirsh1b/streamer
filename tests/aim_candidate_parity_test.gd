extends SceneTree
const Aim = preload("res://scripts/aim_hub.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Injuries = preload("res://scripts/player_injuries.gd")
const Special = preload("res://scripts/special_npc.gd")
const World = preload("res://scripts/faceit_world.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Schema = preload("res://scripts/save_schema.gd")
const DailyProfile = preload("res://scripts/mode_daily_stats.gd")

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
		career["player_name"]="Parity"
		var ranked_before: Dictionary = career.duplicate(true)
		var ranked_after: Dictionary = career.duplicate(true)
		assert(_reference_ladder(ranked_before)==Aim.ladder(ranked_after),"Ladder ordering or rating changed")
		assert(ranked_before==ranked_after,"Ladder state normalization changed")
		for index in range(16):
			var won := index%2==0
			var delta := 19 if won else -19
			var duel := {"a":"npc_%04d"%index,"b":"opponent","name":"Opponent","a_name":"Player","day":9,"mode":"RIFLE","our_score":13 if won else 10,"enemy_score":10 if won else 13,"ranked":index%3!=0}
			_reference_record(ranked_before,ranked_before["faceit_players"][index],won,delta,duel,true)
			Aim._record_npc(ranked_after,ranked_after["faceit_players"][index],won,delta,duel,true)
			assert(ranked_before==ranked_after,"AIM settlement, daily stats or history changed")
		assert(_reference_ladder(ranked_before)==Aim.ladder(ranked_after))
		assert(ranked_before==ranked_after)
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
	print("PASS: exact legacy/current ladders and 32 settlement records")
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


func _reference_ladder(c: Dictionary) -> Array:
	var s := Aim.state(c)
	var legacy := int(s["rating_version"])<Aim.RATING_VERSION
	var rows: Array = [{"id":"you","name":str(c["player_name"]),"elo":int(s["elo"]),"ranked":legacy or int(s["ranked_played"])>0}]
	for p in c.get("faceit_players", []):
		var stats: Dictionary = s["npc_stats"].get(p["id"],{})
		rows.append({"id":p["id"],"name":p["name"],"elo":_reference_rating(c,p),"ranked":legacy or int(stats.get("ranked_played",0))>0})
	rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if bool(a["ranked"])!=bool(b["ranked"]): return bool(a["ranked"])
		return int(a["elo"])>int(b["elo"]) if int(a["elo"])!=int(b["elo"]) else str(a["id"])<str(b["id"]))
	return rows

func _reference_record(c: Dictionary, p: Dictionary, won: bool, delta: int, duel: Dictionary = {}, side_a: bool = true) -> void:
	var s := Aim.state(c)
	var id := str(p["id"])
	var offsets: Dictionary = s["npc_delta"]
	var old := _reference_rating(c,p)
	var stats: Dictionary = s["npc_stats"].get(id,{}) if s["npc_stats"].get(id,{}) is Dictionary else {}
	Schema.fill(stats,{"played":0,"wins":0,"losses":0,"peak":old})
	if int(s["rating_version"])>=Aim.RATING_VERSION:
		offsets[id] = clampi(old+delta,0,4000)
		if bool(duel.get("ranked",not bool(duel.get("friendly_challenge",false)))):
			stats["ranked_played"] = int(stats.get("ranked_played",0))+1
	else:
		offsets[id] = clampi(int(offsets.get(id,0))+delta,-800,800)
	stats["played"] = int(stats["played"])+1
	stats["wins"] = int(stats["wins"])+int(won)
	stats["losses"] = int(stats["losses"])+int(not won)
	stats["peak"] = maxi(int(stats["peak"]),_reference_rating(c,p))
	DailyProfile.duel(s,id,int(duel.get("day",c.get("day",1))),str(duel.get("mode","")),won,maxi(old,_reference_rating(c,p)))
	if not duel.is_empty():
		var modes: Dictionary = stats.get("mode_stats",{}) if stats.get("mode_stats",{}) is Dictionary else {}
		var mode := str(duel.get("mode",""))
		var mode_row: Dictionary = modes.get(mode,{"played":0,"wins":0})
		mode_row["played"] = int(mode_row["played"])+1
		mode_row["wins"] = int(mode_row["wins"])+int(won)
		modes[mode] = mode_row
		stats["mode_stats"] = modes
		var recent: Array = stats.get("recent",[]) if stats.get("recent",[]) is Array else []
		var opponent := str(duel.get("b","")) if side_a else str(duel.get("a",""))
		var opponent_name := str(duel.get("name",opponent)) if side_a else str(duel.get("a_name",opponent))
		recent.push_front({"day":int(duel.get("day",c.get("day",1))),"opponent":opponent,"name":opponent_name,"mode":mode,"score":int(duel["our_score"] if side_a else duel["enemy_score"]),"against":int(duel["enemy_score"] if side_a else duel["our_score"]),"won":won,"ranked":bool(duel.get("ranked",not bool(duel.get("friendly_challenge",false)))),"delta":_reference_rating(c,p)-old})
		while recent.size()>12: recent.pop_back()
		stats["recent"] = recent
	s["npc_stats"][id] = stats
