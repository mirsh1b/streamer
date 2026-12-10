extends SceneTree
const Sim = preload("res://scripts/match_simulator.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Live = preload("res://scripts/live_faceit.gd")
const Meta = preload("res://scripts/cs_meta.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")
const Save = preload("res://scripts/save_manager.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const MAPS := ["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"]
const TACTICS := ["AUTO_META","FAST","DEFAULT","BALANCED"]
const BUYS := ["AUTO","FORCE","SAVE"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var c: Dictionary
	if args.is_empty() or args[0].is_empty():
		c = Data.fresh_career()
		World.ensure_world(c)
	else:
		c = FileAccess.open(args[0],FileAccess.READ).get_var()
	var a := Sim.new()
	var b := Sim.new()
	b.round_terms_enabled = false
	var profiles: Array = c["faceit_players"]
	var rounds := 0
	for n in range(60):
		# Compare against both the previous match cache and the uncached oracle.
		b.match_constants_enabled = n%2==0
		var first := (n*10)%(profiles.size()-10)
		var map_name: String = MAPS[n%MAPS.size()]
		var job := Batch.job(profiles.slice(first,first+5),profiles.slice(first+5,first+10),map_name,84000+n)
		var lobby: Dictionary = job["lobby"]
		lobby["round_balance_model"] = 1+n%4
		lobby["rating_model_version"] = 1+floori(float(n)/4.0)%2
		lobby["overtime_rules_version"] = 1+floori(float(n)/3.0)%3
		lobby["ranked_grief_v1"] = true
		for person in lobby["ours"]+lobby["theirs"]: person["grief_protected"] = false
		Meta.freeze(lobby,1+(n%4)*120)
		if n%3==0:
			Chemistry.freeze(c,lobby,1)
			var scores: Array = lobby["chemistry"]["scores"]
			for i in range(10):
				for j in range(i+1,10):
					if (i<5)==(j<5):
						var v := float(25+(i*17+j*11+n)%61)
						scores[i*10+j]=v
						scores[j*10+i]=v
		# Exercise the new NPC service condition as well as ordinary lobbies.
		if n%4==0: lobby["ours"][0]["darknet_deboost"] = true
		a.start_match({},map_name,int(job["seed"]),lobby)
		b.start_match({},map_name,int(job["seed"]),lobby)
		var step := 0
		while not a.finished:
			var tactic: String = TACTICS[step%TACTICS.size()]
			var buy: String = BUYS[step%BUYS.size()]
			assert(a.play_round(tactic,buy)==b.play_round(tactic,buy))
			assert(a.players==b.players and a.rng.state==b.rng.state and a.morale==b.morale and a.cohesion==b.cohesion and a.score==b.score)
			step+=1
		assert(a.result==b.result and b.finished)
		rounds+=step
		# Legacy rooms default to their original rules without changing the saved lobby.
		if n%10==0:
			var frozen := lobby.duplicate(true)
			frozen.erase("round_balance_model")
			frozen.erase("rating_model_version")
			frozen["map"]=map_name
			var game := {"id":"probe","lobby":frozen,"seed":int(job["seed"]),"rounds":8}
			var live := Live.new()
			var restored := live.engine(game)
			var expected := frozen.duplicate(true)
			expected["round_balance_model"]=1
			expected["rating_model_version"]=Sim.RatingV2.LEGACY
			b.start_match({},map_name,int(job["seed"]),expected)
			for i in range(8): b.play_round()
			assert(restored.result==b.result and not game["lobby"].has("round_balance_model") and not game["lobby"].has("rating_model_version"))
	print("PASS 60 matches / ",rounds," rounds, identical purchases, ledger, RNG, player state, chemistry, grief policy and legacy replay")
	var save := Save.new()
	var archive := {"match_count":1,"maps":[{"id":"pre_1","rows":[{"id":"npc_0","kills":19}]}]}
	var career := {"player_name":"Probe","elo":650,"world_prehistory":archive,"faceit_players":[{"id":"npc_0","history":[{"kills":20}]}]}
	var expected_json := JSON.stringify(career)
	var snap := save._career_snapshot(career)
	assert(JSON.stringify(snap)==expected_json and is_same(snap["world_prehistory"],archive))
	assert(archive.is_read_only() and archive["maps"].is_read_only() and archive["maps"][0].is_read_only() and archive["maps"][0]["rows"].is_read_only() and archive["maps"][0]["rows"][0].is_read_only())
	career["faceit_players"][0]["history"][0]["kills"]=21
	assert(snap["faceit_players"][0]["history"][0]["kills"]==20)
	var mutable_copy := career.duplicate(true)
	mutable_copy["world_prehistory"]["maps"][0]["rows"][0]["kills"]=99
	assert(archive["maps"][0]["rows"][0]["kills"]==19)
	var path := "user://core_snapshot_test_%d.json"%Time.get_ticks_usec()
	save.save_path=path
	var before := JSON.stringify(career)
	assert(save.queue_autosave(career))
	career["faceit_players"][0]["history"][0]["kills"]=22
	career["world_prehistory"]={"match_count":1,"maps":[{"id":"new"}]}
	var second := save._career_snapshot(career)
	assert(not is_same(second["world_prehistory"],archive) and second["world_prehistory"]["maps"][0]["id"]=="new")
	assert(save._finish_autosave(true))
	assert(Save.Codec.read_text(path)==before)
	# Unknown legacy types are copied normally, not partially frozen.
	var unknown := {"match_count":1,"maps":[{"bad":Vector2(1,2)}]}
	career["world_prehistory"]=unknown
	var fallback := save._career_snapshot(career)
	assert(not unknown.is_read_only() and not unknown["maps"].is_read_only() and not is_same(fallback["world_prehistory"],unknown))
	# Missing and malformed archives remain compatible with the old snapshot path.
	career["world_prehistory"]={"match_count":{},"maps":[]}
	assert(save._career_snapshot(career)==career)
	career.erase("world_prehistory")
	assert(save._career_snapshot(career)==career)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	save.free()
	print("PASS immutable prehistory, nested mutable isolation, replacement, disk checkpoint and legacy fallback")
	quit()
