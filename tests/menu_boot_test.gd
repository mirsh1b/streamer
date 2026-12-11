extends SceneTree

const MENU_PATH := "res://scenes/menu.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var folder := "user://menu_boot_probe_%d" % Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("no_legacy.json"))
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK)
	# A minimal existing career avoids generating the full match history.
	var path: String = saves.call("slot_path",1)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"BootProbe","elo":1550,"day":12}))
	file.close()
	var packed := load(MENU_PATH) as PackedScene
	assert(packed!=null)
	var menu := packed.instantiate() as Control
	var settings_path := folder.path_join("settings.cfg")
	var damaged_settings := ConfigFile.new()
	damaged_settings.set_value("settings", "mode", {"invalid": true})
	damaged_settings.set_value("settings", "fps", [1, 2])
	damaged_settings.set_value("settings", "vsync", "false")
	damaged_settings.set_value("settings", "resolution", 1)
	damaged_settings.set_value("settings", "volume", 35)
	assert(damaged_settings.save(settings_path) == OK)
	menu.set("settings_path",settings_path)
	menu.set("preferences_path",folder.path_join("ui.cfg"))
	root.add_child(menu)
	assert(menu.find_child("MenuBootNotice",true,false)!=null)
	var deadline := Time.get_ticks_msec()+15000
	while not bool(menu.get("menu_boot_complete")) and Time.get_ticks_msec()<deadline:
		await process_frame
	if not bool(menu.get("menu_boot_complete")):
		push_error("Menu failed to recover malformed settings at: " + str(menu.get("menu_boot_stage")))
		quit(1)
		return
	var settings: Dictionary = menu.get("settings_values")
	if settings != {"mode": 1, "resolution": 1, "vsync": true, "fps": 1, "volume": 35}:
		push_error("Malformed settings were not recovered: " + str(settings))
		quit(1)
		return
	print("PASS: malformed settings recovered; valid resolution and volume preserved.")
	await process_frame
	var shell := menu.find_child("MainMenuShell",true,false) as Control
	var action := menu.find_child("PrimaryCareerAction",true,false) as Button
	assert(shell!=null and shell.is_visible_in_tree() and shell.size.x>0.0 and shell.size.y>0.0)
	assert(action!=null and action.is_visible_in_tree() and not action.disabled)
	assert(root.title == "From faceit to legend")
	assert(menu.find_child("BrandHomeSettings",true,false)!=null)
	assert(menu.find_child("BrandHomeExit",true,false)!=null)
	var art := menu.find_child("HomeBrand",true,false) as TextureRect
	assert(art!=null and art.is_visible_in_tree() and art.texture!=null and art.texture.get_size()==Vector2(1265,797))
	assert(art.expand_mode==TextureRect.EXPAND_IGNORE_SIZE and art.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED and art.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	action.pressed.emit()
	assert(menu.get("current_view")=="SLOTS")
	# Inspect creation without submitting a nickname or generating a world.
	menu.call("_start_create",2)
	await process_frame
	var choices := menu.find_child("MenuWorldDays",true,false) as HFlowContainer
	var gallery := menu.find_child("PlayerPortraitGallery",true,false) as Control
	assert(choices!=null and gallery!=null)
	assert(choices.get_global_rect().position.y<gallery.get_global_rect().position.y,"History choice must precede portraits")
	assert(menu.get("creation_world_days")==1)
	assert(choices.get_child_count()==6)
	var start_day := menu.find_child("MenuWorldStartDay",true,false) as Label
	assert(start_day!=null)
	for days in [7,14,30,90,360,1]:
		var option := choices.find_child("WorldDays%d"%days,true,false) as Button
		assert(option!=null and not option.disabled)
		option.set_pressed_no_signal(true)
		option.pressed.emit()
		assert(menu.get("creation_world_days")==days)
		assert(start_day.text.ends_with(str(days+1)))
		assert(option.button_pressed)
		var selected := 0
		for item in choices.get_children(): selected+=int(item.button_pressed)
		assert(selected==1)
	assert(not menu.get("transitioning") and menu.get("generation_task")==null)
	print("PASS: six world lengths, one-day default, preview and visible order without simulation")
	menu.call("_show_view","HOME")
	var nav: Dictionary = menu.get("nav")
	assert(nav.size()==4)
	for view in ["SLOTS","SETTINGS","ABOUT","HOME"]:
		menu.call("_show_view",view)
		await process_frame
		var content := menu.get("content") as Control
		assert(content.get_child_count()>0 and content.is_visible_in_tree(),"Blank view: "+view)
	assert(FileAccess.file_exists(path),"Menu boot must not remove saves.")
	menu.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("PASS: main menu boot, visible shell, career action and all menu pages without world simulation.")
	quit()
