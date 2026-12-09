extends SceneTree

const Art = preload("res://scripts/visual_assets.gd")

func _initialize() -> void:
	var hashes := {}
	for map_name in Art.MAPS:
		var texture := Art.map_art(map_name)
		assert(texture != null and texture.get_width() == 1920 and texture.get_height() == 1080,map_name + ": expected real screenshot, not fallback")
		assert(texture == Art.map_art(map_name.to_lower()))
		var digest := texture.get_image().get_data().hex_encode().sha256_text()
		assert(not hashes.has(digest))
		hashes[digest] = true
		var view := Art.view(texture,Vector2(96,48))
		assert(view.texture == texture and view.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		view.free()
		print(map_name,": ",texture.get_width(),"x",texture.get_height())
	assert(Art.map_photo("res://assets/maps/nonexistent_fixture.webp") == null)
	var fallback := Art.map_art("UNKNOWN_MAP_FIXTURE")
	assert(fallback != null and fallback.get_width() == 240)
	print("PASS: all five bundled CS2 map photos, cache, aspect and missing-file fallback")
	quit(0)
