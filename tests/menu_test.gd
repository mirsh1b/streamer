extends SceneTree

const SaveScript = preload("res://scripts/save_manager.gd")
const Settings = preload("res://scripts/game_settings.gd")
const Menu = preload("res://scenes/menu.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var folder := "user://menu_test_%d" % Time.get_ticks_usec()
	saves.set("slot_directory", folder)
	saves.set("legacy_path", folder.path_join("legacy.json"))
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) == OK)
	var old := SaveScript.new()
	old.save_path = folder.path_join("legacy.json")
	var legacy := {"player_name": "legacy", "elo": 1550, "matches": 42, "day": 7, "future_field": "keep"}
	assert(old.save_career(legacy))
	old.free()
	saves.call("migrate_legacy")
	assert(saves.call("slot_info", 1)["elo"] == 1550)
	assert(FileAccess.file_exists(folder.path_join("legacy.json")))
	assert(not saves.call("create_slot", 1, "overwrite"))
	assert(not saves.call("create_slot", 2, " "))
	assert(saves.call("create_slot", 2, "  alpha  "))
	var first: Dictionary = saves.call("load_career")
	assert(first["player_name"] == "alpha")
	first["elo"] = 1200
	assert(saves.call("save_career", first))
	assert(saves.call("create_slot", 3, "beta"))
	assert(saves.call("load_career")["elo"] == 650)
	assert(saves.call("open_slot", 2))
	assert(saves.call("load_career")["elo"] == 1200)
	var slot2_path: String = saves.call("slot_path", 2)
	var damaged := FileAccess.open(slot2_path, FileAccess.WRITE)
	damaged.store_string("broken")
	damaged.close()
	assert(saves.call("load_career")["elo"] == 650, "Backup should recover prior save.")
	assert(saves.call("open_slot", 1))
	assert(saves.call("load_career")["future_field"] == "keep")
	assert(not saves.call("delete_slot", 1))
	saves.call("leave_slot")
	assert(saves.call("delete_slot", 1))
	saves.call("migrate_legacy")
	assert(not saves.call("slot_info", 1)["occupied"])
	var settings_file := folder.path_join("settings.cfg")
	var prefs := Settings.defaults()
	prefs["mode"] = 0
	prefs["fps"] = 3
	prefs["volume"] = 35
	assert(Settings.save_settings(prefs, settings_file))
	assert(Settings.load_settings(settings_file) == prefs)
	var menu := Menu.instantiate() as Control
	menu.set("settings_path", settings_file)
	var ui_prefs_file := folder.path_join("ui.cfg")
	menu.set("preferences_path", ui_prefs_file)
	root.add_child(menu)
	var menu_deadline := Time.get_ticks_msec()+30000
	while not bool(menu.get("menu_boot_complete")) and Time.get_ticks_msec()<menu_deadline:
		await process_frame
	assert(bool(menu.get("menu_boot_complete")), "Main menu startup failed: "+str(menu.get("menu_boot_stage")))
	assert(menu.find_child("MainMenuShell",true,false)!=null)
	assert(menu.find_child("PrimaryCareerAction",true,false)!=null)
	await process_frame
	for window_size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.mode = Window.MODE_WINDOWED
		root.size = window_size
		for view in ["HOME", "SLOTS", "SETTINGS", "ABOUT"]:
			menu.call("_show_view", view)
			await process_frame
			await process_frame
			var body := menu.get("content") as Control
			assert(body.size.x > 0 and body.get_global_rect().end.x <= menu.size.x + 1.0, "Menu layout overflow: " + view)
			var layout: Script = load("res://scripts/interface_ui.gd") as Script
			var defects: PackedStringArray = layout.call("layout_defects",body)
			assert(defects.is_empty(),"Collapsed menu text: "+"; ".join(defects))
	root.size = Vector2i(1920, 1080)
	menu.call("_show_view", "HOME")
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/main-menu-1920x1080.png") == OK)
	menu.call("_show_view", "SLOTS")
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/save-slots-1920x1080.png") == OK)
	menu.call("_start_create", 1)
	await process_frame
	var input := menu.get("name_input") as LineEdit
	assert(input != null and input.max_length == 20)
	menu.call("_show_view", "SETTINGS")
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/settings-1920x1080.png") == OK)
	(menu.get("language_option") as OptionButton).select(1)
	(menu.get("scale_option") as OptionButton).select(2)
	(menu.get("animation_toggle") as CheckButton).set_pressed_no_signal(false)
	menu.call("_apply_settings")
	await process_frame
	assert(menu.get("ui_language") == "ru" and is_equal_approx(float(menu.get("ui_scale")), 0.9))
	assert(menu.call("_t", "MAIN MENU") == "ГЛАВНОЕ МЕНЮ")
	menu.call("_show_view", "HOME")
	await process_frame
	var home := menu.get("content") as Control
	assert(is_equal_approx(home.modulate.a, 1.0), "Disabled transitions must not fade the menu.")
	var primary := home.find_child("PrimaryCareerAction", true, false) as Button
	assert(primary != null and not primary.disabled, "Home must offer an actionable career button.")
	menu.queue_free()
	await process_frame
	saves.call("leave_slot")
	for slot in range(1, 4):
		assert(saves.call("delete_slot", slot))
	for filename in ["legacy.json", "legacy.json.bak", ".legacy_imported", "settings.cfg", "ui.cfg"]:
		var path := ProjectSettings.globalize_path(folder.path_join(filename))
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("PASS: legacy migration, three isolated slots, nickname validation, deletion, settings round trip and menu navigation.")
	quit()
