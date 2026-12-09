extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Aim = preload("res://scripts/aim_hub.gd")

func _initialize() -> void:
	call_deferred("_run")

func _settle() -> void:
	await process_frame
	await process_frame
	await process_frame

func _press(game: Node, name: String) -> void:
	var button := game.find_child(name,true,false) as Button
	assert(button!=null and not button.disabled,"Unavailable button: "+name)
	assert(button.pressed.get_connections().size()>0,"Unconnected button: "+name)
	button.pressed.emit()
	await _settle()

func _run() -> void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1600,900)
	var saves := root.get_node("SaveManager")
	saves.set("save_path","user://platform_layout_test_%d.json"%Time.get_ticks_usec())
	var data := Data.fresh_career()
	data["player_name"]="UI TEST"
	assert(saves.call("save_career",data))
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("preferences_path","user://platform_layout_test.cfg")
	root.add_child(game)
	game.call("_set_ui_preferences","ru",1.0,false,false)
	await _settle()
	game.call("_open_career_page","FACEIT")
	await _settle()
	for resolution in [Vector2i(1600,900),Vector2i(1280,720)]:
		root.size=resolution
		game.call("_show_page","FACEIT")
		await _settle()
		var slots := game.find_child("FaceitPartySlots",true,false)
		assert(slots!=null and slots.get_child_count()==5)
		assert(game.find_child("FindMatch",true,false)!=null)
		assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible,"FACEIT overflow")
		await _press(game,"FaceitPartyInvitations")
		assert(game.get("active_page")=="SOCIAL")
		await _press(game,"FaceitNavPLAY")
		assert(game.get("active_page")=="FACEIT")
		await _press(game,"FaceitSeasonTop20")
		assert(game.get("active_page")=="FACEIT_SEASON")
		await _press(game,"FaceitNavPLAY")
	await _press(game,"ExitFaceit")
	game.call("_open_career_page","AIM")
	await _settle()
	var c: Dictionary=game.get("career")
	Aim.state(c)["played"]=5
	c["calendar"]["minute"]=840
	var events := Aim.daily_events(c)
	var id := str(events[1]["id"])
	for resolution in [Vector2i(1600,900),Vector2i(1280,720)]:
		root.size=resolution
		for tab in ["DUELS","CUPS","HISTORY","LADDER"]:
			await _press(game,"AimTab"+tab)
			assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible,"AIM overflow "+tab)
		await _press(game,"AimTabCUPS")
		await _press(game,"AimCupSelect_"+id)
		assert(game.find_child("AimCupBracket",true,false)!=null)
		assert(game.find_child("AimCupRegistration",true,false)!=null)
		await _press(game,"AimCupEnter")
		assert(Aim.sync_cups(c,id)["roster"].has("you"))
		await _press(game,"AimCupWithdraw")
		assert(not Aim.sync_cups(c,id)["roster"].has("you"))
	await _press(game,"AimBrowserClose")
	assert(game.get("active_page")!="AIM")
	print("PASS: FACEIT party slots, navigation, AIM tabs and registration at 1600x900 and 1280x720")
	quit()
