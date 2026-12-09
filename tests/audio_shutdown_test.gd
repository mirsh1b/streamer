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
	music.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert(not music.player.playing and music.player.stream==null)
	assert(not auto_accept_quit)
	print("PASS: active audio stops and releases stream before window close")
