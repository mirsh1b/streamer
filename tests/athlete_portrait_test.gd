extends SceneTree
const Art = preload("res://scripts/visual_assets.gd")

func _initialize() -> void:
	var hashes := {}
	for id in ["npc_900151","npc_900152","npc_900153","npc_900154","npc_900352"]:
		var path: String = "res://assets/characters/"+id+".webp"
		var expected := load(path) as Texture2D
		assert(expected!=null and expected.get_size()==Vector2(320,320))
		var actual := Art.avatar(id)
		assert(actual!=null and actual.get_size()==Vector2(320,320))
		var hash := actual.get_image().get_data().hex_encode().sha256_text()
		assert(hash==expected.get_image().get_data().hex_encode().sha256_text())
		assert(not hashes.has(hash))
		hashes[hash]=true
		assert(Art.portrait(id)==actual)
	print("PASS: imported athlete photos and Egor Creed character portrait")
	quit()
