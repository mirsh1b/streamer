extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Roles = preload("res://scripts/role_system.gd")
const Attr = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for role in Roles.ROLES:
		var c := Data.fresh_career()
		var p := Roles.player_data(c)
		var before := Roles.skill(p, role)
		var development := Attr.ensure(c)
		var training_before := int(development["training_sessions"])
		Roles.train(p, role, 2.4)
		Attr.train_role(c, role)
		if Roles.skill(Roles.player_data(c), role) <= before or int(Attr.ensure(c)["training_sessions"]) != training_before + 1:
			push_error("Role progression failed: " + role)
			quit(1)
			return
	var saves := root.get_node("SaveManager")
	var path := "user://release_ui_%d.json" % Time.get_ticks_usec()
	saves.set("save_path", path)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path", path + ".cfg")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920,1080)
	root.add_child(game)
	var boot_deadline := Time.get_ticks_msec()+120000
	while not bool(game.get("startup_complete")):
		if bool(game.get("startup_finished")) or Time.get_ticks_msec()>=boot_deadline:
			push_error("UI benchmark startup failed: "+str(game.get("startup_stage")))
			quit(1)
			return
		await process_frame
	await process_frame
	var role_window := game.find_child("PlayerRoleChoice",true,false) as Window
	if is_instance_valid(role_window):
		var confirm := role_window.find_child("PlayerRoleConfirm",true,false) as Button
		assert(is_instance_valid(confirm) and not confirm.disabled)
		confirm.pressed.emit()
		await process_frame
	game.call("_set_ui_preferences", "ru", 1.0, false, false)
	Engine.max_fps = 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("BENCH CPU: ", OS.get_processor_name(), "; GPU: ", RenderingServer.get_video_adapter_name(), "; resolution: ", root.size, "; renderer: ", RenderingServer.get_current_rendering_method())
	var pages := ["OVERVIEW", "FACEIT", "LADDER", "STATS", "PROFILE", "SOCIAL", "CALENDAR", "TRAINING", "CAREER", "TOURNAMENTS", "CLUBS"]
	var baseline_nodes := 0
	var baseline_memory := 0
	var page_samples := {}
	var page_frame_samples := {}
	for cycle in range(12):
		for page in pages:
			if game.get("faceit_workspace") and page not in ["FACEIT","PROFILE","LADDER","STATS","SOCIAL","LIVE","FACEIT_SEASON"]:
				game.call("_exit_faceit_workspace")
			var navigation_deadline := Time.get_ticks_msec()+120000
			while bool(game.get("planner_running")):
				if Time.get_ticks_msec()>=navigation_deadline:
					push_error("UI benchmark navigation remained locked before "+page)
					quit(1)
					return
				await process_frame
			var page_start := Time.get_ticks_usec()
			game.call("_show_page", page)
			if game.get("active_page")!=page:
				push_error("UI benchmark navigation failed for "+page)
				quit(1)
				return
			if not page_samples.has(page):
				page_samples[page]=[]
				page_frame_samples[page]=[]
			page_samples[page].append(float(Time.get_ticks_usec()-page_start)/1000.0)
			await process_frame
			await process_frame
			page_frame_samples[page].append(float(Time.get_ticks_usec()-page_start)/1000.0)
		game.call("_show_page", "FACEIT")
		for i in range(10):
			await process_frame
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var memory := OS.get_static_memory_usage()
		print("BENCH cycle ", cycle, ": nodes=", nodes, " memory_bytes=", memory)
		if cycle == 2:
			baseline_nodes = nodes
			baseline_memory = memory
		if cycle == 11 and nodes > baseline_nodes + 20:
			push_error("Persistent UI node growth after repeated navigation")
			quit(1)
			return
	for page in pages:
		var samples: Array = page_samples[page]
		var frames: Array = page_frame_samples[page]
		samples.sort()
		frames.sort()
		print("BENCH navigation ",page,": build_median_ms=",samples[floori(float(samples.size())/2.0)]," build_max_ms=",samples.back()," two_frame_max_ms=",frames.back())
	var durations: Array[float] = []
	var started := Time.get_ticks_usec()
	for i in range(240):
		var frame_start := Time.get_ticks_usec()
		await process_frame
		durations.append(float(Time.get_ticks_usec() - frame_start) / 1000.0)
	durations.sort()
	var elapsed := float(Time.get_ticks_usec() - started) / 1000000.0
	print("BENCH FACEIT average_fps=", 240.0 / maxf(elapsed, 0.001), " p95_ms=", durations[227], " memory_delta_bytes=", OS.get_static_memory_usage() - baseline_memory)
	game.queue_free()
	await process_frame
	for suffix in ["", ".bak", ".tmp", ".cfg"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("PASS: role development and repeated UI navigation node-count check. FPS/memory are environment-specific measurements.")
	quit(0)
