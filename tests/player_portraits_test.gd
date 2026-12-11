extends SceneTree

const Portraits = preload("res://scripts/player_portraits.gd")
const Art = preload("res://scripts/visual_assets.gd")

func _initialize() -> void:
	call_deferred("_run")

func _press(node: Node, name: String) -> void:
	var button := node.find_child(name,true,false) as Button
	assert(button != null and not button.disabled, "Missing or disabled: " + name)
	if button.toggle_mode: button.set_pressed_no_signal(true)
	button.pressed.emit()

func _frames(count: int = 5) -> void:
	for i in range(count): await process_frame

func _capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
		root.get_texture().get_image().save_png("res://test-output/" + name + ".png")

func _run() -> void:
	assert(Portraits.available(), "All thirty actual textures must be imported")
	var hashes := {}
	for index in range(Portraits.COUNT):
		var texture := Portraits.texture(index)
		assert(texture.get_width()==512 and texture.get_height()==512)
		var digest := texture.get_image().get_data().hex_encode().sha256_text()
		assert(not hashes.has(digest), "Duplicate portrait")
		hashes[digest]=true
	assert(not Portraits.valid(-1) and not Portraits.valid(Portraits.COUNT) and not Portraits.valid(1.5) and not Portraits.valid("3"))
	assert(Portraits.texture(Portraits.choice({"player_name":"old"})) != null)
	assert(Portraits.choice({"player_name":"old"}) == posmod("old".hash(), 10))
	assert(Portraits.valid(29))
	for previous in range(20): assert(Portraits.choice({Portraits.FIELD:previous}) == previous)
	print("PASS: thirty distinct 512x512 textures and legacy fallback")
	var saves := root.get_node("SaveManager")
	var folder := "user://portrait_test_%d" % Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("none.json"))
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) == OK)
	var old := {"player_name":"donkprime","elo":545,"day":9,"matches":4,"future_field":{"keep":[1,2,3]},"preferred_role":"AWP","role_choice_confirmed":true}
	var path: String = saves.call("slot_path",1)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(not saves.call("set_slot_portrait",2,0))
	assert(not saves.call("set_slot_portrait",1,Portraits.COUNT))
	var menu := (load("res://scenes/menu.tscn") as PackedScene).instantiate() as Control
	menu.set("settings_path",folder.path_join("settings.cfg"))
	menu.set("preferences_path",folder.path_join("ui.cfg"))
	root.add_child(menu)
	current_scene=menu
	var deadline := Time.get_ticks_msec()+30000
	while not bool(menu.get("menu_boot_complete")) and Time.get_ticks_msec()<deadline: await process_frame
	assert(menu.get("menu_boot_complete"))
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i.ZERO
	root.size=Vector2i(1600,900)
	menu.call("_show_view","SLOTS")
	await _frames()
	var button := menu.find_child("MenuSlotPortrait1",true,false) as Button
	assert(button != null and button.icon != null)
	await _capture("portrait_old_slot")
	_press(menu,"MenuSlotPortrait1")
	await _frames()
	var dialog := menu.find_child("PlayerPortraitDialog",true,false) as ConfirmationDialog
	assert(dialog != null and dialog.visible)
	var grid := dialog.find_child("PlayerPortraitGrid",true,false) as GridContainer
	assert(grid.get_child_count()==Portraits.COUNT)
	var portrait_scroll := dialog.find_child("PlayerPortraitScroll",true,false) as ScrollContainer
	assert(portrait_scroll != null and dialog.size.y <= root.size.y)
	assert(portrait_scroll.get_v_scroll_bar().visible)
	for tile in grid.get_children(): assert(tile.icon != null and not tile.disabled)
	var preview := dialog.find_child("PlayerPortraitPreview",true,false) as TextureRect
	var selection := dialog.find_child("PlayerPortraitSelection",true,false) as Label
	assert(preview != null and selection != null)
	_press(dialog,"PlayerPortraitSeries0")
	await _frames()
	assert(portrait_scroll.scroll_vertical == 0)
	_press(dialog,"PlayerPortrait0")
	assert(preview.texture == Portraits.texture(0))
	assert(grid.get_child(0).text.begins_with("✓"))
	_press(dialog,"PlayerPortraitSeries2")
	await _frames()
	assert(portrait_scroll.scroll_vertical > 0)
	_press(dialog,"PlayerPortrait29")
	assert(preview.texture == Portraits.texture(29) and selection.text.contains("30"))
	assert(not grid.get_child(0).text.begins_with("✓"))
	portrait_scroll.ensure_control_visible(grid.get_child(29))
	await _frames()
	await _capture("portrait_picker")
	dialog.get_cancel_button().pressed.emit()
	await _frames()
	assert(JSON.parse_string(FileAccess.get_file_as_string(path)) == original)
	_press(menu,"MenuSlotPortrait1")
	await _frames()
	dialog = menu.find_child("PlayerPortraitDialog",true,false) as ConfirmationDialog
	_press(dialog,"PlayerPortrait29")
	dialog.get_ok_button().pressed.emit()
	await _frames()
	var changed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(int(changed["player_portrait"])==29)
	changed.erase("player_portrait")
	assert(changed==original,"Legacy save changed outside portrait field")
	assert(int(saves.call("slot_info",1)["player_portrait"])==29)
	button = menu.find_child("MenuSlotPortrait1",true,false) as Button
	assert(button.icon == Portraits.texture(29))
	print("PASS: legacy save UI opens picker, cancellation preserves save, confirmation changes only portrait and refreshes slot icon")
	_press(menu,"MenuCreateSlot2")
	await _frames()
	var input := menu.get("name_input") as LineEdit
	input.text="PortraitQA"
	input.text_changed.emit(input.text)
	_press(menu,"PlayerPortrait24")
	await _frames()
	assert(int(menu.get("creation_portrait"))==24)
	var creation_grid := menu.find_child("PlayerPortraitGrid",true,false) as GridContainer
	var creation_scroll := menu.find_child("PlayerPortraitScroll",true,false) as ScrollContainer
	assert(creation_grid != null and creation_scroll != null)
	assert(creation_grid.columns>=6,"Wide creation gallery must use more than five columns")
	assert(creation_grid.size.x>=creation_scroll.size.x-40.0,"Gallery must fill its available width")
	await _capture("portrait_new_career")
	root.size=Vector2i(1280,720)
	await _frames()
	var shell := menu.get("menu_shell") as ScrollContainer
	assert(not shell.get_h_scroll_bar().visible,"Portrait grid must fit at 720p")
	assert(creation_grid.size.x>=creation_scroll.size.x-40.0)
	assert(creation_grid.size.x<=creation_scroll.size.x+1.0,"Gallery must shrink with window width")
	assert(creation_scroll.scroll_horizontal==0)
	assert(int(menu.get("creation_portrait"))==24,"Resizing must preserve the selected portrait")
	await _capture("portrait_new_career_720")
	_press(menu,"MenuCreateConfirm")
	deadline=Time.get_ticks_msec()+120000
	while current_scene==menu and Time.get_ticks_msec()<deadline: await process_frame
	assert(current_scene!=menu,"New career didn't enter game")
	var game := current_scene as Control
	assert(game.get("startup_complete"))
	game.set("clock_running",false)
	game.call("_set_ui_preferences","ru",1.0,false,false)
	game.call("_open_career_page","OVERVIEW")
	root.size=Vector2i(1600,900)
	await _frames(8)
	var c: Dictionary=game.get("career")
	assert(int(c["player_portrait"])==24)
	assert(int(saves.call("load_career")["player_portrait"])==24)
	assert(Art.account_avatar(c,"you")==Portraits.texture(24))
	var hero := game.find_child("ChangePlayerPortrait",true,false) as Button
	assert(hero!=null and hero.icon==Portraits.texture(24))
	await _capture("portrait_career_before_change")
	_press(game,"ChangePlayerPortrait")
	await _frames()
	dialog=game.find_child("PlayerPortraitDialog",true,false) as ConfirmationDialog
	_press(dialog,"PlayerPortrait28")
	dialog.get_ok_button().pressed.emit()
	await _frames(8)
	assert(int(c["player_portrait"])==28)
	assert(int(saves.call("load_career")["player_portrait"])==28)
	assert(int(saves.call("slot_info",1)["player_portrait"])==29)
	hero=game.find_child("ChangePlayerPortrait",true,false) as Button
	assert(hero!=null and hero.icon==Portraits.texture(28))
	await _capture("portrait_career_after_change")
	print("PASS: selected portrait persists from new-career creation, changes from hub, survives disk reload, and leaves other slot intact")
	quit()
