extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Balance = preload("res://scripts/elo_balance.gd")

func _ledger(c: Dictionary) -> int:
	var total := int(Balance.snapshot(c["faceit_players"])["total_elo"])
	for account in Accounts.state(c)["npc"].values():
		total += int(account["elo"])
	return total - int(Accounts.state(c)["minted_elo"])

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var jobs: Array = []
	for i in range(24):
		var start := 10 + i * 10
		var a: Array = c["faceit_players"].slice(start, start + 5)
		var b: Array = c["faceit_players"].slice(start + 5, start + 10)
		jobs.append(Batch.job(a, b, "MIRAGE", 8000 + i))
	var frozen := jobs.duplicate(true)
	var started := Time.get_ticks_usec()
	var serial: Array = Batch.new().run(jobs, false, true)
	var serial_usec := Time.get_ticks_usec() - started
	started = Time.get_ticks_usec()
	var parallel: Array = Batch.new().run(jobs, true, true)
	var parallel_usec := Time.get_ticks_usec() - started
	assert(jobs == frozen, "Workers must never mutate input snapshots.")
	assert(serial == parallel, "Thread count must not change any round or scoreboard.")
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
