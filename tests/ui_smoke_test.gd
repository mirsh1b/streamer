extends SceneTree

const MAIN = preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var test_path := "user://ui_smoke_%d.json" % Time.get_ticks_usec()
	saves.set("save_path", test_path)
	var game := MAIN.instantiate() as Control
	root.add_child(game)
	await process_frame
	await process_frame
	var sizes: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1280, 720)]
	for size in sizes:
		root.mode = Window.MODE_WINDOWED
		root.size = size
		for page in ["OVERVIEW", "FACEIT", "ROSTER", "SCENE", "TRAINING"]:
			game.call("_show_page", page)
			await process_frame
			await process_frame
			await process_frame
			var scroll := game.get("page_scroll") as ScrollContainer
			var page_box := game.get("page_container") as Control
			assert(scroll.size.x > 0.0 and scroll.size.y > 0.0, "Scroll viewport collapsed.")
			assert(page_box.size.x <= scroll.size.x + 1.0, "Page wider than scroll viewport: %s" % page)
			assert(not scroll.get_h_scroll_bar().visible, "Horizontal overflow on %s" % page)
	root.size = Vector2i(1920, 1080)
	game.call("_show_page", "FACEIT")
	await process_frame
	await process_frame
	var button := game.get("find_match_button") as Button
	assert(button != null and not button.disabled)
	assert(button.size.x > 100.0 and button.size.y >= 43.0)
	game.call("_on_map_selected", 2)
	var click_pos := button.get_global_rect().get_center()
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = click_pos
		click.global_position = click_pos
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		click.pressed = down
		root.push_input(click, true)
	await process_frame
	assert(bool(game.get("match_busy")), "Click on Find Match did not enter busy state.")
	game.call("_run_match") # Repeated input must not queue a second match.
	await create_timer(1.0).timeout
	await process_frame
	var career: Dictionary = game.get("career")
	var last_match: Dictionary = career["last_match"]
	assert(not bool(game.get("match_busy")), "Search did not finish.")
	assert(int(career["matches"]) == 1, "Match should be counted exactly once.")
	assert(str(last_match["map"]) == "ANCIENT", "Selected map was not used.")
	assert(maxi(int(last_match["our_score"]), int(last_match["enemy_score"])) >= 13)
	assert((game.get("find_match_button") as Button).disabled == false)
	assert(int(saves.call("load_career")["matches"]) == 1, "Career was not saved.")
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		assert(screenshot.get_width() == 1920 and screenshot.get_height() == 1080, "Unexpected screenshot resolution.")
		assert(screenshot.save_png("res://test-output/faceit-1920x1080.png") == OK)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("PASS: navigation, responsive page widths, search, duplicate guard, selected map, result and save.")
	quit()
