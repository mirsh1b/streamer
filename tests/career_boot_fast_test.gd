extends SceneTree

# The real menu-to-career path, without generating thousands of prehistory maps.
# Uses only a temporary save directory, not the user's career slots.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var folder := "user://fast_career_probe_%d" % Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("no_legacy.json"))
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK)
	var path: String = saves.call("slot_path",1)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"RecoveryProbe","elo":1550,"day":12}))
	file.close()
	var packed := load("res://scenes/menu.tscn") as PackedScene
	assert(packed!=null)
	var menu := packed.instantiate() as Control
	menu.set("settings_path",folder.path_join("settings.cfg"))
	menu.set("preferences_path",folder.path_join("ui.cfg"))
	root.add_child(menu)
	current_scene = menu
	var deadline := Time.get_ticks_msec()+30000
	while not bool(menu.get("menu_boot_complete")) and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(bool(menu.get("menu_boot_complete")))
	menu.call("_open_slot",1)
	deadline = Time.get_ticks_msec()+120000
	while current_scene==menu and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(current_scene!=menu and current_scene!=null)
	var game := current_scene
	assert(bool(game.get("startup_complete")))
	assert(int(game.get("career")["elo"])==1550)
	var body := game.get("page_container") as Control
	assert(body!=null and body.get_child_count()>0)
	game.call("_show_page","AIM")
	for tab in ["DUELS","CUPS","HISTORY","LADDER"]:
		game.call("_aim_switch_tab",tab)
		await process_frame
		await process_frame
		assert(game.get("active_page")=="AIM")
		assert(body.find_child("AimTab"+tab,true,false)!=null,"Missing AIM tab "+tab)
		assert(body.get_child_count()>0)
	game.call("_aim_close")
	await process_frame
	assert(game.get("active_page")!="AIM")
	game.queue_free()
	await process_frame
	saves.call("leave_slot")
	assert(saves.call("delete_slot",1))
	print("PASS: fast saved-career boot and four AIM tabs")
	quit(0)
