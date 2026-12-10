extends SceneTree
const Clock = preload("res://scripts/career_calendar.gd")
const Data = preload("res://scripts/game_data.gd")
const Choice = preload("res://scripts/role_choice.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://qa_input_%d.json" % Time.get_ticks_usec()
	saves.set("save_path",path)
	var fresh := Data.fresh_career()
	Choice.choose(fresh,"RIFLER")
	fresh["player_name"] = "InputQA"
	fresh["day"] = 7
	Clock.state(fresh)["minute"] = 600
	assert(saves.call("save_career",fresh))
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	root.add_child(game)
	await process_frame
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	var c: Dictionary = game.get("career")
	var toggle := game.find_child("GlobalTimeToggle",true,false) as Button
	assert(is_instance_valid(toggle) and not toggle.disabled)
	# A previous save may still be writing when the user pauses.
	assert(saves.call("queue_autosave",c))
	toggle.pressed.emit()
	assert(game.get("clock_running"))
	Clock.state(c)["minute"] = 603
	var start := Time.get_ticks_usec()
	toggle.pressed.emit()
	print("Pause handler ms: ",(Time.get_ticks_usec()-start)/1000.0)
	assert(not game.get("clock_running"))
	assert(int(game.get("clock_pause_save_frame"))>Engine.get_process_frames(),"Pause must schedule, not block on disk")
	# Rapid resume/pause coalesces to the most recent career, not the old snapshot.
	toggle.pressed.emit()
	assert(game.get("clock_running"))
	Clock.state(c)["minute"] = 606
	toggle.pressed.emit()
	assert(not game.get("clock_running"))
	for frame in range(5): await process_frame
	assert(int(game.get("clock_pause_save_frame"))==-1)
	assert(saves.call("_finish_autosave",true))
	assert(int(saves.call("_read",path)["calendar"]["minute"])==606)
	assert(not saves.call("_read",path+".bak").is_empty())
	var browser := game.get("browser_shell") as Control
	var page := game.get("page_container") as Control
	browser.call("open_site","cybershoke")
	assert(game.get("active_page")=="CYBERSHOKE")
	var retained := page.get_child(0)
	browser.call("open_site","cybershoke")
	assert(page.get_child(0)==retained,"Selected tab should not destroy controls")
	browser.call("refresh")
	assert(page.get_child(0)!=retained,"Explicit reload must still rebuild")
	browser.call("open_site","home")
	assert(game.get("active_page")=="OVERVIEW")
	# Closing immediately, before the next-frame snapshot, must still save.
	toggle.pressed.emit()
	Clock.state(c)["minute"] = 609
	toggle.pressed.emit()
	assert(game.call("prepare_close"))
	assert(int(saves.call("_read",path)["calendar"]["minute"])==609)
	game.queue_free()
	await process_frame
	assert(saves.call("_finish_autosave",true))
	print("PASS: pause without waiting, newest snapshot, backup, repeated tab, explicit reload, immediate close")
	quit()
