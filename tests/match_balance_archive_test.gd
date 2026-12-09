extends SceneTree
const Sim = preload("res://scripts/match_simulator.gd")
const Archive = preload("res://scripts/profile_match_archive.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")

func _initialize() -> void:
	var team_a := []
	var team_b := []
	for i in range(10):
		var p := {"id":"qa_%d"%i,"name":"QA%d"%i,"elo":1500,"skill":62.0 if i<5 else 43.0}
		if i<5: team_a.append(p)
		else: team_b.append(p)
	var old_jobs := []
	var new_jobs := []
	for seed_value in range(256):
		var job := Batch.job(team_a,team_b,["MIRAGE","NUKE","ANUBIS"][seed_value%3],seed_value+20100)
		var old := job.duplicate(true)
		old["lobby"]["round_balance_model"] = 1
		old_jobs.append(old)
		new_jobs.append(job)
	var old_results := Batch.new().run(old_jobs)
	var new_results := Batch.new().run(new_jobs)
	assert(old_results.size()==256 and new_results.size()==256)
	var sweeps := [0,0]
	var losing_rounds := [0,0]
	var better_wins := [0,0]
	for model in range(2):
		var results: Array = old_results if model==0 else new_results
		for result in results:
			var loser := mini(int(result["our_score"]),int(result["enemy_score"]))
			sweeps[model] += int(loser==0)
			losing_rounds[model] += loser
			better_wins[model] += int(result["won"])
			assert(result["round_count"]==int(result["our_score"])+int(result["enemy_score"]))
			var kills := 0
			var deaths := 0
			for p in result["scoreboard"]:
				kills += int(p["kills"])
				deaths += int(p["deaths"])
			assert(kills==deaths)
	print("BALANCE sweeps old/new ",sweeps," losing rounds ",losing_rounds," stronger team wins ",better_wins)
	assert(losing_rounds[1]>losing_rounds[0],"Snowball reduction must increase competitive rounds")
	if sweeps[0]>=5: assert(sweeps[1]<sweeps[0],"Too many 13:0 matches")
	assert(better_wins[1]>128,"Stronger roster must retain advantage")
	var result: Dictionary = new_results[0]
	var c := {"faceit_players":[]}
	var id := Archive.record(c,result,3)
	assert(not id.is_empty())
	var row: Dictionary = result["scoreboard"][0].duplicate()
	row["profile_match_id"] = id
	row["map"] = result["map"]
	row["score"] = "%d:%d"%[result["our_score"],result["enemy_score"]]
	c["faceit_players"].append({"history":[row]})
	Archive.prune(c)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Archive.resolve(restored,str(row["id"]),row)["scoreboard"].size()==10)
	var rival: Dictionary = result["scoreboard"][5].duplicate()
	rival["profile_match_id"] = id
	rival["map"] = result["map"]
	rival["score"] = "%d:%d"%[result["enemy_score"],result["our_score"]]
	assert(Archive.resolve(restored,str(rival["id"]),rival)==Archive.resolve(restored,str(row["id"]),row))
	rival["score"] = "999:999"
	assert(Archive.resolve(restored,str(rival["id"]),rival).is_empty())
	assert(Archive.resolve(restored,"not-a-participant",row).is_empty())
	var missing := row.duplicate()
	missing.erase("profile_match_id")
	assert(Archive.resolve(restored,str(row["id"]),missing).is_empty())
	print("PASS: real round balance, shared scoreboard archive, pruning and JSON recovery")
	quit()
