extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Balance = preload("res://scripts/elo_balance.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Parties = preload("res://scripts/npc_parties.gd")

func _ledger(c: Dictionary) -> int:
	var total := int(Balance.snapshot(c["faceit_players"])["total_elo"])
	for account in Accounts.state(c)["npc"].values():
		total += int(account["elo"])
	return total - int(Accounts.state(c)["minted_elo"])

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	_verify_hot_paths(c)
	_verify_worker_budget()
	var jobs: Array = []
	for i in range(24):
		var start := 10 + i * 10
		var a: Array = c["faceit_players"].slice(start, start + 5)
		var b: Array = c["faceit_players"].slice(start + 5, start + 10)
		jobs.append(Batch.job(a, b, "MIRAGE", 8000 + i))
	jobs[0]["lobby"]["ours"][0]["ranked_psychology"]={"reaction":"CHASE","until":2,"losses":5}
	var tilted_job := Batch.job(jobs[0]["lobby"]["ours"],jobs[0]["lobby"]["theirs"],"MIRAGE",8000)
	assert(tilted_job["lobby"]["ours"][0]["ranked_psychology"]["losses"]==5)
	var frozen := jobs.duplicate(true)
	var started := Time.get_ticks_usec()
	var serial: Array = Batch.new().run(jobs, false, true)
	var serial_usec := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var batch := Batch.new()
	batch.collect_worker_metrics = true
	var parallel: Array = batch.run(jobs, true, true)
	var parallel_usec := Time.get_ticks_usec() - started
	assert(jobs == frozen, "Workers must never mutate input snapshots.")
	assert(serial == parallel, "Thread count must not change any round or scoreboard.")
	var metrics := batch.worker_metrics()
	assert(int(metrics["jobs"])==jobs.size(),"Completed batch retains scalar diagnostics")
	assert(batch._jobs.is_empty() and batch._results.is_empty() and batch._retry_indices.is_empty(),"Completed runner must not retain full snapshots")
	assert(parallel==serial and jobs==frozen,"Reference release must not clear caller arrays")
	assert(int(metrics["peak"])>=1 and int(metrics["peak"])<=int(metrics["budget"]))
	print("WORKERS actual ",metrics)
	for limit in [1,2,6,12,24,48]:
		var limited := Batch.new()
		limited.worker_limit=limit
		limited.collect_worker_metrics=true
		var replay: Array = limited.run(jobs,true,true)
		assert(replay==serial and jobs==frozen,"Worker limit changed match events: %d"%limit)
		assert(int(limited.worker_metrics()["peak"])<=limit)
	var single: Array = await Batch.new().run_cooperative(jobs.slice(0,1),self,true)
	assert(single==serial.slice(0,1),"Single worker must retain exact full round ledger")
	var cooperative: Array = await Batch.new().run_cooperative(jobs.slice(0,4),self,true)
	assert(cooperative==serial.slice(0,4) and jobs==frozen,"Cooperative matches must preserve order, seeds and input")
	var compact: Array = Batch.new().run(jobs, true)
	for i in range(jobs.size()):
		var reference := Sim.new()
		reference.power_cache_enabled = false
		var direct := reference.simulate_match({}, str(jobs[i]["map"]), int(jobs[i]["seed"]), jobs[i]["lobby"])
		assert(direct == serial[i], "Optimized rounds must match the uncached live engine.")
		assert(compact[i]["scoreboard"] == direct["scoreboard"])
		assert(int(compact[i]["round_count"]) == direct["rounds"].size())
		var kills := 0
		var deaths := 0
		for row in direct["scoreboard"]:
			kills += int(row["kills"])
			deaths += int(row["deaths"])
		assert(kills == deaths)
		assert(direct["rounds"].size() == int(direct["our_score"]) + int(direct["enemy_score"]))
	var total := _ledger(c)
	c["day"] = 2
	World.advance_world(c)
	assert(_ledger(c) == total)
	var count := 0
	for p in c["faceit_players"] + Accounts.state(c)["npc"].values():
		var history: Array = p["history"]
		if not history.is_empty() and int(history.back().get("day", 0)) == 2:
			assert(int(history.back()["engine_version"]) == 2)
			assert(history.back().has("map") and history.back().has("score"))
			count += 1
	var stats: Dictionary = c["background_simulation"].duplicate(true)
	assert(count == int(stats["last_maps"]) * 10 and count > 0)
	World.advance_world(c)
	assert(c["background_simulation"] == stats)
	print("PASS: serial/parallel/uncached full-ledger parity, immutable snapshots, Elo ledger, actual NPC scoreboards. Serial ms %.1f, parallel ms %.1f, daily maps %d, rounds %d." % [float(serial_usec)/1000.0, float(parallel_usec)/1000.0, int(stats["last_maps"]), int(stats["last_rounds"])])
	quit()

func _verify_hot_paths(c: Dictionary) -> void:
	# Reference the former full sort. Check ties and every active public alias.
	var old := World.ladder(c)
	old.append_array(Accounts.npc_profiles(c))
	old.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return int(a["elo"])>int(b["elo"]) if int(a["elo"])!=int(b["elo"]) else str(a["id"])<str(b["id"]))
	assert(World.account_ladder(c)==old,"Single sort changed ladder order")
	for i in range(old.size()):
		var id := str(old[i]["id"])
		assert(World.account_rank(c,id)==i+1,"Rank mismatch: "+id)
		assert(World.profile(c,id)==old[i],"Profile mismatch: "+id)
	assert(World.account_rank(c,"npc_99999999")==0)
	# Replacement and reordered saves may not map the numeric ID to its index.
	var original: Array = c["faceit_players"].duplicate()
	c["faceit_players"].reverse()
	for p in original.slice(0,20):
		assert(World.profile(c,str(p["id"]))==p)
	c["faceit_players"]=original
	# Compare the old per-NPC social lookup against a single-query snapshot.
	var day := int(c["day"])
	var minute := int(c.get("calendar",{}).get("minute",Rules.queue_hour(c)*60))
	var live := World.live_ids(c)
	var candidates: Array = []
	for p in original:
		var id := str(p["id"])
		if not live.has(id) and not Rules.is_blocked(c,id) and not Moderation.banned(c,id,day) and not World.potential_account_buyer(p) and Activity.can_play(c,p,day,minute):
			candidates.append(p)
	var expected := Parties.form(candidates,day,minute).map(func(group: Array) -> Array: return Parties.ids(group))
	assert(World.open_npc_parties(c)==expected,"Party proposals changed")
	print("PASS: optimized ladder and profiles, exact ranks and party proposals across ",old.size()," accounts")

func _verify_worker_budget() -> void:
	for pair in [[1,1],[2,1],[3,2],[4,3],[8,7],[12,11],[16,15],[24,23],[32,31],[64,63],[128,127]]:
		assert(Batch.worker_budget(pair[0],256)==pair[1],"Unexpected CPU budget: "+str(pair))
	assert(Batch.worker_budget(64,3)==3)
	assert(Batch.worker_budget(64,100,8)==8)
	assert(Batch.worker_budget(64,100,-1,6)==6)
	assert(Batch.worker_budget(64,0)==0)
	print("PASS: adaptive worker budgets for 1 through 128 logical CPUs, pool and job caps")
