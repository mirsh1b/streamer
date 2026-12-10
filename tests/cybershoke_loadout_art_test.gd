extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Art = preload("res://scripts/dm_loadout_art.gd")

func _initialize() -> void:
	var seen := {}
	for weapon in DM.WEAPONS:
		var path := str(Art.FILES.get(weapon,""))
		assert(not path.is_empty() and ResourceLoader.exists(path,"Texture2D"))
		var original := load(path) as Texture2D
		assert(original!=null and original.get_width()>=256 and original.get_height()>=128)
		var rendered := Art.texture(weapon)
		assert(rendered!=null and rendered==Art.texture(weapon))
		assert(rendered.get_width()<=original.get_width() and rendered.get_height()<=original.get_height())
		assert(rendered.get_width()>0 and rendered.get_height()>0)
		var icon := Art.icon(weapon)
		assert(icon!=null and icon.get_size()==Vector2(56,28) and icon==Art.icon(weapon))
		assert(icon.get_image().get_used_rect().has_area())
		assert(not seen.has(path))
		seen[path]=true
	assert(seen.size()==DM.WEAPONS.size())
	assert(Art.texture("unknown")!=null)
	print("PASS: seven original inventory textures and offline fallback")
	quit()
