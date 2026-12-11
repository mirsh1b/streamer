extends SceneTree
const A = preload("res://scripts/player_attributes.gd")
const Roles = preload("res://scripts/role_system.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Data = preload("res://scripts/game_data.gd")
const P = preload("res://scripts/match_performance.gd")

func roster(skill: float, elo: int, prefix: String) -> Array:
	var team: Array = []
	for i in range(5):
		var p := {"id":prefix+str(i),"name":prefix+str(i),"skill":skill,"elo":elo,"role":Roles.ROLES[i],"preferred_role":Roles.ROLES[i]}
		var d := A.ensure(p)
		for key in A.MECHANICS+A.MENTAL:
			d["attributes"][key] = skill
		for key in A.MAPS:
			d["maps"][key] = skill
		d["consistency"] = 85.0 if skill>=80.0 else 55.0
		p["skill"] = skill
		p["condition"] = {"form":55.0,"fatigue":0.0,"confidence":50.0,"trend":0.0,"steps":0,"history":[]}
		p["role_skill"] = skill
		var mastery := {}
		for role in Roles.ROLES:
			mastery[role] = skill
		p["role_skills"] = mastery
		team.append(p)
	return team

func _initialize() -> void:
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var games := 600
	for skill in [34.0,88.0]:
		var elo := 650 if skill<50.0 else 3000
		var a := roster(skill,elo,"qa_a")
		var b := roster(skill,elo,"qa_b")
		var jobs: Array = []
		for i in range(games):
			jobs.append(Batch.job(a,b,"MIRAGE",73000+i))
		var started := Time.get_ticks_msec()
		var results := Batch.new().run(jobs,true)
		assert(results.size()==games)
		var low := 0
		var high := 0
		var low_regular := 0
		var high_regular := 0
		var total := 0.0
		var squared := 0.0
		var rating := 0.0
		var target_min := 999
		var target_max := 0
		var max_kills := 0
		var max_regular := 0
		var best_by_id := {}
		var worst_by_id := {}
		var best_example := {}
		for r in results:
			var rounds := int(r["round_count"])
			var kills := 0
			var deaths := 0
			for p in r["scoreboard"]:
				var k := int(p["kills"])
				kills += k
				deaths += int(p["deaths"])
				low += int(k<=10)
				high += int(k>=40)
				if k>max_kills:
					max_kills = k
					best_example = {"id":p["id"],"kills":k,"rounds":rounds,"score":[r["our_score"],r["enemy_score"]]}
				var id := str(p["id"])
				best_by_id[id] = maxi(int(best_by_id.get(id,0)),k)
				worst_by_id[id] = mini(int(worst_by_id.get(id,999)),k)
				if rounds<=Sim.ScoreRules.regulation(int(r.get("overtime_rules_version",Sim.ScoreRules.MR12))):
					low_regular += int(k<=10)
					high_regular += int(k>=40)
					max_regular = maxi(max_regular,k)
				var kpr := float(k)/rounds
				total += kpr
				squared += kpr*kpr
				rating += float(p["rating"])
				if p["id"]=="qa_a0":
					target_min = mini(target_min,k)
					target_max = maxi(target_max,k)
			assert(kills==deaths)
		var n := float(games*10)
		var avg := total/n
		print("VARIANCE ",JSON.stringify({"skill":skill,"games":games,"low_10":low,"high_40":high,"low_reg":low_regular,"high_reg":high_regular,"max_reg":max_regular,"max_kills":max_kills,"target_min":target_min,"target_max":target_max,"kpr_mean":avg,"kpr_sd":sqrt(maxf(0.0,squared/n-avg*avg)),"rating_mean":rating/n,"ms":Time.get_ticks_msec()-started,"best_example":best_example,"best_by_id":best_by_id,"worst_by_id":worst_by_id}))
		if not baseline:
			assert(low>0 and high>0 and target_min<=10)
			# The v7 balance intentionally narrows the spread; keep a meaningful floor.
			assert(sqrt(maxf(0.0,squared/n-avg*avg))>0.20)
			assert(int(worst_by_id[best_example["id"]])<=10)
			assert(rating/n>0.90 and rating/n<1.10)
	if not baseline:
		var c := Data.fresh_career()
		var d := A.ensure(c)
		var original: Dictionary = d["attributes"].duplicate(true)
		var first := Sim.new().simulate_match(c,"MIRAGE",12345)
		var uncached := Sim.new()
		uncached.power_cache_enabled = false
		assert(first==uncached.simulate_match(c,"MIRAGE",12345))
		var next := Sim.new().simulate_match(c,"MIRAGE",12346)
		assert(first["scoreboard"][0]["match_variation"]!=next["scoreboard"][0]["match_variation"])
		assert(d["attributes"]==original)
		var variations := {}
		for row in first["scoreboard"]:
			assert(absf(float(row["match_variation"]))<=42.0)
			variations[row["match_variation"]] = true
		assert(variations.size()>1)
		var rng_low := RandomNumberGenerator.new()
		var rng_high := RandomNumberGenerator.new()
		rng_low.seed = 7781
		rng_high.seed = 7781
		var spread_low := 0.0
		var spread_high := 0.0
		for i in range(1000):
			spread_low += pow(P.match_variation(rng_low,35.0),2)
			spread_high += pow(P.match_variation(rng_high,95.0),2)
		assert(spread_low>spread_high and spread_high>0.0)
		var strong := roster(88.0,3000,"qa_strong")
		var weak := roster(34.0,650,"qa_weak")
		var mixed: Array = []
		for i in range(80):
			mixed.append(Batch.job(strong,weak,"MIRAGE",81000+i))
		var wins := 0
		for result in Batch.new().run(mixed,true):
			wins += int(result["won"])
		print("SKILL ADVANTAGE: ",wins,"/80 wins at 88 vs 34 OVR")
		assert(wins>=60)
	print("PASS: match variance and conserved kill/death ledger")
	quit()
