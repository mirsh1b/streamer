extends SceneTree

const Art = preload("res://scripts/visual_assets.gd")

func _initialize() -> void:
	for mode in ["RIFLE","PISTOL","AWP"]:
		var texture := Art.aim_art(mode)
		assert(texture!=null and texture.get_width()>0 and texture.get_height()>0)
		assert(texture==Art.aim_art(mode))
	var fallback := Art.optional_webp("res://assets/aim/__missing_optional_fixture__.webp","NUKE")
	assert(fallback!=null and fallback.get_width()>0)
	var rect := Art.view(fallback,Vector2(200,118))
	assert(rect.texture==fallback)
	rect.free()
	var script := ResourceLoader.load("res://scripts/aim_hub_ui.gd","Script") as Script
	assert(script!=null and script.can_instantiate())
	print("PASS: optional AIM artwork, missing-resource fallback and independent portal compile")
	quit(0)
