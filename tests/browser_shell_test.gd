extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://browser_probe_%d.json" % Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"BrowserProbe","elo":1550,"day":12}))
	file.close()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	await process_frame
	await process_frame
	var browser := game.get("browser_shell") as Control
	assert(browser!=null)
	var mem: Dictionary = game.get("browser_state")
	assert(mem["active"]=="home")
	_assert_local_nav(game,["OVERVIEW","PROFILE","TRAINING","CALENDAR","AWARDS","INBOX"])
	assert(browser.find_children("BrowserBookmark_*","Button",true,false).is_empty())
	for site in ["team","scene","messages","market","settings"]:
		browser.call("open_site",site)
		match site:
			"team": _assert_local_nav(game,["CAREER","ROSTER"])
			"scene": _assert_local_nav(game,["SCENE","TOURNAMENTS","PRO_STATS"])
			_: _assert_local_nav(game,[])
		if site in ["messages","market","settings"]:
			assert(not game.get("shell_sidebar").visible)
	browser.call("open_site","home")
	_assert_local_nav(game,["OVERVIEW","PROFILE","TRAINING","CALENDAR","AWARDS","INBOX"])
	var day := int(game.get("career")["day"])
	browser.call("open_site","faceit")
	assert(game.get("active_page")=="FACEIT" and game.get("faceit_workspace"))
	assert(game.get("faceit_sidebar").is_visible_in_tree())
	_assert_local_nav(game,[])
	await process_frame
	await process_frame
	game.call("_show_page","LADDER")
	assert(mem["active"]=="faceit")
	browser.call("open_site","aim")
	assert(game.get("active_page")=="AIM" and not game.get("faceit_workspace"))
	await process_frame
	await process_frame
	browser.call("open_site","faceit")
	assert(game.get("active_page")=="LADDER")
	browser.call("go",-1)
	assert(game.get("active_page")=="FACEIT")
	browser.call("go",1)
	assert(game.get("active_page")=="LADDER")
	var count: int = mem["tabs"]["faceit"]["history"].size()
	browser.call("refresh")
	assert(mem["tabs"]["faceit"]["history"].size()==count)
	browser.call("_address_entered","next-round.local/home/training")
	assert(game.get("active_page")=="TRAINING")
	browser.call("_address_entered","https://example.com/")
	assert(game.get("active_page")=="TRAINING")
	game.set("match_busy",true)
	browser.call("open_site","aim")
	assert(game.get("active_page")=="TRAINING")
	game.set("match_busy",false)
	browser.call("open_site","market")
	assert(game.get("active_page")=="MARKET")
	browser.call("close_site","market")
	assert(not mem["tabs"].has("market") and mem["active"]=="home")
	assert(game.get("active_page")=="TRAINING")
	game.call("_set_ui_preferences","en",1.0,false,false)
	await process_frame
	browser = game.get("browser_shell") as Control
	assert(mem["tabs"].has("faceit") and game.get("active_page")=="TRAINING")
	assert(int(game.get("career")["day"])==day)
	print("PASS: browser tabs, history, reload, local address, busy guard, closing, preference rebuild, unchanged day")
	game.queue_free()
	await process_frame
	var music := root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
		await create_timer(0.2).timeout
	quit()

func _assert_local_nav(game: Control, expected: Array) -> void:
	var nav: Dictionary = game.get("nav_buttons")
	var actual: Array = []
	for key in nav:
		if nav[key].is_visible_in_tree():
			actual.append(key)
	assert(actual.size()==expected.size(),"Unexpected visible sidebar pages: "+str(actual))
	for key in expected:
		assert(key in actual,"Missing local sidebar page: "+str(key))
