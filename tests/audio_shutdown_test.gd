extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var music := root.get_node("Soundtrack")
	music.set("settings_path","user://qa_audio_shutdown.cfg")
	music.call("set_enabled",true)
	music.call("select_track",0)
	await create_timer(0.3).timeout
	assert(music.player.playing)
	var menu := (load("res://scenes/menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene=menu
	menu.call("_quit_safely")
	assert(not music.player.playing and music.player.stream==null)
	assert(not auto_accept_quit)
	print("PASS: active audio stops and releases stream before window close; main menu uses shared quit path")
