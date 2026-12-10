extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Life = preload("res://scripts/living_world.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var initial: Dictionary
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		initial = Data.fresh_career()
		World.ensure_world(initial)
	else:
		initial = FileAccess.open(args[0],FileAccess.READ).get_var()
	initial["injury_seed"] = 123456
	var sync: Dictionary = initial.duplicate(true)
	var smooth: Dictionary = initial.duplicate(true)
	var day := int(initial["day"])+1
	sync["day"] = day
	smooth["day"] = day
	var excluded := [str(initial["faceit_players"][0]["id"])]
	seed(123456)
	Life.daily(sync,day,excluded)
	Chronicle.clear_index()
	seed(123456)
	var timing := {"frames":0,"max_us":0,"last_us":Time.get_ticks_usec()}
	var on_frame := func():
		var now := Time.get_ticks_usec()
		timing["max_us"] = maxi(int(timing["max_us"]),now-int(timing["last_us"]))
		timing["last_us"] = now
		timing["frames"] += 1
	process_frame.connect(on_frame)
	var started := Time.get_ticks_usec()
	await Life.daily(smooth,day,excluded,self)
	var duration := Time.get_ticks_usec()-started
	process_frame.disconnect(on_frame)
	timing["max_us"] = maxi(int(timing["max_us"]),Time.get_ticks_usec()-int(timing["last_us"]))
	print("CORE_BENCH population=%d day=%d frames=%d max_slice_us=%d elapsed_us=%d" % [initial["faceit_players"].size(),day,timing["frames"],timing["max_us"],duration])
	if sync != smooth:
		for key in sync:
			if sync[key]!=smooth.get(key): print("DIFFERENT ",key)
		push_error("Cooperative daily result differs from synchronous result")
		quit(1)
		return
	assert(int(timing["frames"])>0,"Daily simulation must yield on a populated world")
	print("STATE_SHA256 ",JSON.stringify(smooth).sha256_text())
	print("PASS: full synchronous/cooperative career dictionaries identical")
	quit()
