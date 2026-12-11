extends SceneTree

const Clock = preload("res://scripts/career_calendar.gd")
const Live = preload("res://scripts/live_faceit.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://rest_speed_test_%d.json" % Time.get_ticks_usec()
	saves.set("save_path", path)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path", "user://rest_speed_test_%d.cfg" % Time.get_ticks_usec())
	root.add_child(game)
	while not bool(game.get("startup_complete")):
		await process_frame
	game.call("_calendar_rest")
	assert(game.get_node_or_null("RestOptions")==null,"Rest allowed before required role selection")
	await process_frame
	await process_frame
	var role := game.find_child("PlayerRoleChoice",true,false) as Window
	assert(is_instance_valid(role))
	if is_instance_valid(role):
		(role.find_child("PlayerRoleConfirm",true,false) as Button).pressed.emit()
		await process_frame
		await process_frame
	game.call("_set_ui_preferences","ru",1.0,false,false)
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	game.set("clock_running",true)
	game.call("_calendar_rest")
	var dialog := game.get_node_or_null("RestOptions") as Window
	assert(dialog!=null)
	game.call("_calendar_rest")
	assert(game.get_node_or_null("RestOptions")==dialog)
	var count := 0
	for child in game.get_children():
		if child is Window and child.name=="RestOptions" and child.visible: count += 1
	assert(count==1,"Duplicate rest dialog")
	var c: Dictionary = game.get("career")
	var before_minute := int(Clock.state(c)["minute"])
	game.call("_process",10.0)
	assert(int(Clock.state(c)["minute"])==before_minute,"Clock advanced in dialog")
	var choice := dialog.find_child("RestSpeed",true,false) as OptionButton
	var duration := dialog.find_child("RestDuration",true,false) as HSlider
	assert(choice!=null and duration!=null)
	assert(choice.item_count==4 and choice.get_selected_id()==0)
	for speed in [0,1,2,4]: assert(choice.get_item_index(speed)>=0)
	assert(duration.min_value==60 and duration.max_value==240)
	choice.select(choice.get_item_index(2))
	await process_frame
	await process_frame
	assert(dialog.size.y<=400, "Rest dialog taller than expected: %s" % str(dialog.size))
	assert((dialog.find_child("RestConfirm",true,false) as Button).get_global_rect().end.y<=float(dialog.size.y), "Rest confirmation outside dialog")
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0])
	var before_cancel: Dictionary = c.duplicate(true)
	(dialog.find_child("RestCancel",true,false) as Button).pressed.emit()
	assert(bool(game.get("clock_running")))
	game.set("clock_running",false)
	await process_frame
	assert(game.get_node_or_null("RestOptions")==null and c==before_cancel and int(game.get("rest_speed"))==0)
	Clock.state(c)["energy"]=30
	var initial: Dictionary=c.duplicate(true)
	for invalid in [0,30,61,300]:
		await game.call("_calendar_rest_for",invalid,0)
	assert(c==initial,"Invalid duration changed career")
	await game.call("_calendar_rest_for",60,99)
	assert(c==initial,"Invalid speed changed career")
	# Manual clock and ordinary rest are available even after 23:00.
	Clock.state(c)["minute"]=Clock.NIGHT
	game.call("_toggle_clock")
	assert(bool(game.get("clock_running")),"Night must not disable manual time")
	game.call("_toggle_clock")
	assert(not bool(game.get("clock_running")))
	game.call("_calendar_rest")
	dialog=game.get_node_or_null("RestOptions") as Window
	assert(dialog!=null and (dialog.find_child("RestDuration",true,false) as HSlider).max_value==240)
	(dialog.find_child("RestCancel",true,false) as Button).pressed.emit()
	await process_frame
	# Crossing midnight through rest must not grant sleep or reset awake time.
	var night_day := int(c["day"])
	var awake_before := int(Clock.state(c)["awake_minutes"])
	var slept_before := int(Clock.state(c)["last_sleep_minutes"])
	await game.call("_calendar_rest_for",120,0)
	assert(int(c["day"])==night_day+1 and int(Clock.state(c)["minute"])==60)
	assert(int(Clock.state(c)["last_sleep_minutes"])==slept_before)
	assert(int(Clock.state(c)["awake_minutes"])>=awake_before)
	game.call("_toggle_clock")
	assert(bool(game.get("clock_running")),"Time must be resumable after midnight")
	game.call("_toggle_clock")
	var results: Array=[]
	for speed in [1,2,4,0]:
		game.set("career",initial.duplicate(true))
		game.set("live_world",Live.new())
		seed(12345)
		var started := Time.get_ticks_usec()
		if speed==4:
			game.call("_calendar_rest")
			dialog=game.get_node_or_null("RestOptions") as Window
			choice=dialog.find_child("RestSpeed",true,false) as OptionButton
			choice.select(choice.get_item_index(speed))
			(dialog.find_child("RestConfirm",true,false) as Button).pressed.emit()
			assert(bool(game.get("activity_busy")))
			game.call("_calendar_rest")
			while bool(game.get("activity_busy")):
				await process_frame
		else:
			await game.call("_calendar_rest_for",60,speed)
		c=game.get("career")
		print("REST_PROBE speed=",speed," us=",Time.get_ticks_usec()-started," minute=",Clock.state(c)["minute"]," energy=",Clock.state(c)["energy"])
		assert(int(Clock.state(c)["minute"])==int(Clock.state(initial)["minute"])+60)
		assert(int(Clock.state(c)["energy"])==48)
		assert(not bool(game.get("activity_busy")))
		assert(Clock.state(c)["history"][0]["activity"]=="REST")
		results.append(c.duplicate(true))
	for result in results:
		assert(result==results[0],"Rest pacing changed complete career state")
	game.call("_calendar_rest")
	dialog=game.get_node_or_null("RestOptions") as Window
	assert((dialog.find_child("RestSpeed",true,false) as OptionButton).get_selected_id()==0)
	(dialog.find_child("RestCancel",true,false) as Button).pressed.emit()
	await process_frame
	game.set("career",initial.duplicate(true))
	game.set("live_world",Live.new())
	seed(12345)
	await game.call("_calendar_rest_for",240,0)
	c=game.get("career")
	assert(int(Clock.state(c)["minute"])==int(Clock.state(initial)["minute"])+240)
	assert(int(Clock.state(c)["energy"])==100)
	assert(saves.queue_autosave(c))
	assert(await saves.flush_queued_saves())
	var restored: Dictionary = saves.load_career()
	assert(int(Clock.state(restored)["minute"])==int(Clock.state(c)["minute"]))
	assert(int(Clock.state(restored)["energy"])==int(Clock.state(c)["energy"]))
	assert(Clock.state(restored)["history"][0]["activity"]=="REST")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("PASS: four speeds, full state equality, invalid inputs, dialog freeze, duplicate guard, cancel, night boundary, four-hour rest and save flush")
	quit()
