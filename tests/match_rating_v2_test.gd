extends SceneTree
const Sim = preload("res://scripts/match_simulator.gd")
const R = preload("res://scripts/match_rating_v2.gd")
const Legacy = preload("res://scripts/match_rating.gd")
const A = preload("res://scripts/player_attributes.gd")
const Roles = preload("res://scripts/role_system.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Live = preload("res://scripts/live_faceit.gd")
const Snapshot = preload("res://scripts/news_event_snapshot.gd")
const Followers = preload("res://scripts/faceit_followers.gd")
const Stats = preload("res://scripts/faceit_account_statistics.gd")

func profile(i: int) -> Dictionary:
	var p := {"id":"qa_rating_%d"%i,"name":"ordinary_%d"%i,"skill":75.0,"elo":3000,"preferred_role":Roles.ROLES[i%5],"role_skills":{},"role_matches":{}}
	var data := A.ensure(p)
	var caps := {}
	for key in A.MECHANICS+A.MENTAL:
		data["attributes"][key]=75.0
		caps[key]=99.0
	for key in A.MAPS: data["maps"][key]=75.0
	data["talent_class"]="PLAYER"
	data["talent_version"]=A.TALENT_VERSION
	data["attribute_caps"]=caps
	data["potential"]=99.0
	data["consistency"]=75.0
	p["skill"]=75.0
	for key in Roles.ROLES: p["role_skills"][key]=75.0
	p["condition"]={"form":55.0,"fatigue":0.0,"confidence":50.0,"trend":0.0,"steps":0,"strain":0.0,"history":[]}
	return p

func _initialize() -> void:
	var buys: Array=[]
	for i in range(10): buys.append({"player":i,"weapon":"RIFLE"})
	var kill := {"type":"kill","actor":0,"target":5,"weapon":"RIFLE","trade":false}
	var opening:=R.round_contributions([kill],buys,0)
	assert(is_equal_approx(opening[0]["impact_points"],1.30))
	buys[5]["weapon"]="PISTOL"
	var eco:=R.round_contributions([kill],buys,0)
	assert(eco[0]["impact_points"]<opening[0]["impact_points"])
	buys[5]["weapon"]="RIFLE"
	var trade:=R.round_contributions([{"type":"kill","actor":5,"target":1,"weapon":"RIFLE"},{"type":"kill","actor":0,"target":5,"weapon":"RIFLE","trade":true}],buys,0)
	assert(is_equal_approx(trade[0]["impact_points"],1.15) and is_equal_approx(trade[0]["team_points"],0.60))
	var plant:=R.round_contributions([{"type":"plant","actor":0,"target":-1},{"type":"defuse","actor":5,"target":-1}],buys,1)
	assert(plant[0]["objective_points"]==0.35 and plant[5]["objective_points"]==1.0)
	assert(R.calculate({},0)==0.0)
	var row: Dictionary={"kills":20,"deaths":15,"damage":2000,"kas":18,"impact_points":20.0,"team_points":5.0,"objective_points":0.0}
	var renamed:=row.duplicate()
	renamed.merge({"name":"donk","elo":5000,"ovr":99,"role":"AWP"})
	assert(R.calculate(row,25)==R.calculate(renamed,25))
	assert(R.calculate({"kills":60,"deaths":2,"damage":6000,"kas":16,"impact_points":65.0,"team_points":10.0,"objective_points":4.0},16)>2.5)
	assert(Followers.chance(100,1.35,true,false,30,R.CURRENT)==0.0)
	assert(Followers.chance(100,1.35,true,false,30,R.LEGACY)>0.0)
	assert(is_equal_approx(Followers.chance(100,1.52,true,false,30,R.CURRENT),Followers.chance(100,1.40,true,false,30,R.LEGACY)))
	var bucket: Dictionary={"matches":7,"rating_sum":6.2,"best_rating":1.4}
	var preserved:=bucket.duplicate(true)
	R.record_rating(bucket,{"rating":1.51,"rating_model_version":R.CURRENT})
	assert(bucket["matches"]==preserved["matches"] and bucket["rating_sum"]==preserved["rating_sum"])
	assert(bucket["rating_records"]["1"]==preserved)
	assert(bucket["rating_records"]["2"]["matches"]==1)
	assert(bucket["rating_records"]["2"]["best_rating"]==1.51)
	var account: Dictionary={"id":"qa_account","history":[]}
	var history_row: Dictionary={"map":"MIRAGE","won":true,"rounds":27,"score":"16:11","kills":23,"deaths":18,"damage":2300,"rating":1.23,"rating_model_version":2,"overtime_rules_version":3}
	Stats.record_match(account,history_row,25)
	var totals: Dictionary=Stats.snapshot(account)["stats_totals"]
	assert(totals["overtimes"]==0 and totals["rating_records"]["2"]["matches"]==1)
	var restored_bucket: Dictionary=JSON.parse_string(JSON.stringify(bucket))
	var restored_records: Dictionary=R.rating_records(restored_bucket)
	assert(restored_records.size()==bucket["rating_records"].size())
	for key in bucket["rating_records"]:
		var original_record: Dictionary=bucket["rating_records"][key]
		var restored_record: Dictionary=restored_records.get(key,{})
		assert(int(restored_record.get("matches",-1))==int(original_record["matches"]))
		assert(is_equal_approx(float(restored_record.get("rating_sum",-1.0)),float(original_record["rating_sum"])))
		assert(is_equal_approx(float(restored_record.get("best_rating",-1.0)),float(original_record["best_rating"])))
	var profiles: Array=[]
	for i in range(10): profiles.append(profile(i))
	var rounds:=0
	var sum:=0.0
	var n:=0
	for seed in range(1075000,1075100):
		var map_name: String=A.MAPS[posmod(seed,A.MAPS.size())]
		var job:=Batch.job(profiles.slice(0,5),profiles.slice(5,10),map_name,seed)
		var lobby: Dictionary=job["lobby"]
		lobby["map"]=map_name
		lobby["round_balance_model"]=Sim.ROUND_BALANCE_VERSION
		lobby["rating_model_version"]=R.CURRENT
		lobby["overtime_rules_version"]=Sim.ScoreRules.CURRENT
		var previous:=lobby.duplicate(true)
		previous["rating_model_version"]=R.LEGACY
		var modern:=Sim.new()
		var old:=Sim.new()
		modern.start_match({},map_name,seed,lobby)
		old.start_match({},map_name,seed,previous)
		var accum: Array=[]
		for i in range(10): accum.append(R.blank())
		while not modern.finished:
			var current:=modern.play_round()
			assert(current==old.play_round())
			assert(modern.rng.state==old.rng.state and modern.players==old.players and modern.score==old.score)
			var part:=R.round_contributions(current["events"],current["purchases"],0 if current["winner"]=="YOU" else 1)
			for i in range(10):
				for field in R.FIELDS: accum[i][field]+=part[i][field]
			rounds+=1
		assert(old.finished and old.result["elo_delta"]==modern.result["elo_delta"])
		var count: int=modern.result["rounds"].size()
		for i in range(10):
			var p: Dictionary=modern.result["scoreboard"][i]
			var q: Dictionary=old.result["scoreboard"][i]
			for key in ["kills","deaths","assists","damage","kas","headshots"]: assert(p[key]==q[key])
			for field in R.FIELDS: assert(is_equal_approx(p[field],accum[i][field]))
			assert(p["rating"]==R.calculate(p,count))
			assert(q["rating"]==Legacy.calculate(float(q["kills"]),float(q["deaths"]),float(q["assists"]),float(q["kas"])/count,count))
			sum+=float(p["rating"])
			n+=1
		var card:=Snapshot.match_card(modern.result)
		assert(card["rating_model_version"]==R.CURRENT)
		for p in card["scoreboard"]: assert(p["rating"]==R.calculate(p,count))
		if seed%10==0:
			var saved: Dictionary=JSON.parse_string(JSON.stringify({"id":"qa","lobby":lobby,"seed":seed,"rounds":count}))
			var replay:=Live.new().engine(saved)
			assert(replay.result["rounds"]==modern.result["rounds"] and replay.result["scoreboard"]==modern.result["scoreboard"])
			var legacy_room: Dictionary=saved.duplicate(true)
			legacy_room["lobby"].erase("rating_model_version")
			var legacy_replay:=Live.new().engine(legacy_room)
			assert(legacy_replay.rating_model_version==R.LEGACY and legacy_replay.result["scoreboard"]==old.result["scoreboard"])
			assert(not legacy_room["lobby"].has("rating_model_version"))
	assert(sum/float(n)>0.90 and sum/float(n)<1.12)
	print("PASS: Rating 2.0 event evidence, legacy records, identical combat/RNG/Elo, 100 paired maps and ",rounds," rounds; mean ",sum/float(n))
	quit()
