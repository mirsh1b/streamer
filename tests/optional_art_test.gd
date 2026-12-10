extends SceneTree

const Art = preload("res://scripts/visual_assets.gd")

func _initialize() -> void:
	for mode in ["RIFLE","PISTOL","AWP"]:
		var texture := Art.aim_art(mode)
		assert(texture!=null and texture.get_width()>0 and texture.get_height()>0)
		assert(texture==Art.aim_art(mode))
		var arena := Art.aim_arena_art(mode)
		assert(arena!=null and arena.get_size()==Vector2(640,280))
		assert(arena==Art.aim_arena_art(mode))
	var fixture := "user://arena_fixture_%d.svg"%Time.get_ticks_usec()
	var file := FileAccess.open(fixture,FileAccess.WRITE)
	assert(file!=null)
	file.store_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="28"><rect width="64" height="28" fill="#ff922f"/></svg>')
	file.close()
	assert(Art.aim_arena_art("AWP",fixture).get_size()==Vector2(64,28))
	assert(Art.aim_arena_art("PISTOL",fixture+".missing.svg")==Art.aim_art("PISTOL"))
	file=FileAccess.open(fixture+".invalid.svg",FileAccess.WRITE)
	assert(file!=null)
	file.store_string("not SVG")
	file.close()
	assert(Art.aim_arena_art("AWP",fixture+".invalid.svg")==Art.aim_art("AWP"))
	for path in [fixture,fixture+".invalid.svg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: optional arena SVG previews, cache and fallback")
	var fallback := Art.optional_webp("res://assets/aim/__missing_optional_fixture__.webp","NUKE")
	assert(fallback!=null and fallback.get_width()>0)
	var rect := Art.view(fallback,Vector2(200,118))
	assert(rect.texture==fallback)
	rect.free()
	var script := ResourceLoader.load("res://scripts/aim_hub_ui.gd","Script") as Script
	assert(script!=null and script.can_instantiate())
	print("PASS: optional AIM artwork, missing-resource fallback and independent portal compile")
	quit(0)
