extends SceneTree
# Real calendar, LIVE ranked matches, CYBERSHOKE, tournaments and daily NPC life.
# User args: optional binary career fixture, number of days (default 365),
# optional wall-time limit in seconds (0 = unlimited). Never skip a game day.
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const Live = preload("res://scripts/live_faceit.gd")
const DM = preload("res://scripts/cybershoke.gd")
const Market = preload("res://scripts/club_market.gd")
const Save = preload("res://scripts/save_manager.gd")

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
	var days := maxi(1,int(args[1])) if args.size()>1 else 365
	var budget := maxi(0,int(args[2])) if args.size()>2 else 0
	c["injury_seed"] = 123456
	seed(123456)
	var live := Live.new()
	var clock := Clock.state(c)
	clock["minute"] = 480
	var started := Time.get_ticks_usec()
	var progress := func(start: int, minutes: int, excluded: Array):
		var dm_occupied := DM.advance(c,start,minutes,excluded)
		await live.advance(c,start,minutes,excluded+dm_occupied,self)
	var samples: Array[int] = []
	var save := Save.new()
	save.save_path = "user://core_year_probe_%d.json"%started
	print("PROFILE_START target_days=%d population=%d" % [days,c["faceit_players"].size()])
	var initial_day := int(c["day"])
	for i in range(days):
		var t := Time.get_ticks_usec()
		await Clock.advance(c,1440,true,[],self,progress)
		Clock.complete_sleep(c,480)
		assert(int(c["day"])==initial_day+i+1 and int(clock["minute"])==480,"Calendar did not advance one full day")
		assert(int(c["living_world"]["last_day"])==int(c["day"]))
		assert(int(Market.state(c)["last_day"])==int(c["day"]))
		var elapsed := Time.get_ticks_usec()-t
		samples.append(elapsed)
		var maps := int(live.state(c)["completed_maps"])
		print("DAY %d elapsed_us=%d population=%d completed_live_maps=%d memory_bytes=%d" % [i+1,elapsed,c["faceit_players"].size(),maps,OS.get_static_memory_usage()])
		if (i+1)%7==0 or i+1==days:
			var saved := Time.get_ticks_usec()
			assert(save.queue_autosave(c))
			assert(save._finish_autosave(true))
			print("SAVE day=%d elapsed_us=%d" % [i+1,Time.get_ticks_usec()-saved])
		if budget>0 and Time.get_ticks_usec()-started>=budget*1000000: break
	var total := 0
	for us in samples: total+=us
	samples.sort()
	print("PROFILE_RESULT completed_days=%d target_days=%d total_us=%d mean_us=%d p95_us=%d max_us=%d" % [samples.size(),days,Time.get_ticks_usec()-started,roundi(float(total)/samples.size()),samples[floori(float(samples.size()-1)*0.95)],samples[-1]])
	for suffix in ["",".bak",".tmp"]:
		var path: String = save.save_path+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	save.free()
	if samples.size()!=days:
		print("PARTIAL: wall-time budget reached; full-year result not established")
		quit(2)
	else:
		print("PASS full continuous calendar profile")
		quit(0)
