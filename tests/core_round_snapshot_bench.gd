extends SceneTree
const Sim = preload("res://scripts/match_simulator.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Meta = preload("res://scripts/cs_meta.gd")
const Save = preload("res://scripts/save_manager.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const MAPS := ["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"]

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
	var count := int(args[1]) if args.size()>1 else 120
	var profiles: Array = c["faceit_players"]
	var start_us := 0
	var round_us := 0
	var round_count := 0
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	var sim := Sim.new()
	for n in range(count):
		var map_name: String = MAPS[n%MAPS.size()]
		var first := (n*10)%(profiles.size()-10)
		var job := Batch.job(profiles.slice(first,first+5),profiles.slice(first+5,first+10),map_name,73100+n)
		var lobby: Dictionary = job["lobby"]
		lobby["round_balance_model"] = 1+n%2
		Meta.freeze(lobby,1+(n%4)*90)
		var t := Time.get_ticks_usec()
		sim.start_match({},map_name,int(job["seed"]),lobby)
		start_us += Time.get_ticks_usec()-t
		t = Time.get_ticks_usec()
		while not sim.finished:
			sim.play_round()
		round_us += Time.get_ticks_usec()-t
		round_count += sim.result["rounds"].size()
		digest.update(var_to_str(sim.result).to_utf8_buffer())
	print("MATCHES=",count," ROUNDS=",round_count," START_US=",start_us," ROUND_US=",round_us," HASH=",digest.finish().hex_encode())
	var save := Save.new()
	var path := "user://core_round_snapshot_%d.json"%Time.get_ticks_usec()
	save.save_path = path
	var snapshots: Array[int] = []
	var totals: Array[int] = []
	for n in range(4):
		c["probe_revision"] = n
		var t := Time.get_ticks_usec()
		if not save.queue_autosave(c):
			push_error("Unable to enqueue save")
			quit(1)
			return
		snapshots.append(Time.get_ticks_usec()-t)
		c["probe_revision"] = -1
		if not save._finish_autosave(true):
			push_error("Unable to finish save")
			quit(1)
			return
		totals.append(Time.get_ticks_usec()-t)
		assert(int(save._read(path)["probe_revision"])==n)
	print("SNAPSHOT_US=",snapshots," TOTAL_SAVE_US=",totals," BYTES=",FileAccess.open(path,FileAccess.READ).get_length())
	for suffix in ["",".bak",".tmp",".pre_compression.bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	save.free()
	print("PASS benchmark")
	quit()
