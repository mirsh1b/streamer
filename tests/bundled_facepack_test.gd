extends SceneTree

const Art = preload("res://scripts/visual_assets.gd")
const IDS = ["npc_0007","npc_0017","npc_0030","npc_0031","npc_0035","npc_0036","npc_0039","npc_0040","npc_0041","npc_0043","npc_0341","npc_0348","npc_0350","npc_0351","npc_0352","npc_0353","npc_0354","npc_0355","npc_0357","npc_0358","npc_0360","npc_0363","npc_0364","npc_0365","npc_0366","npc_0368","npc_0370","npc_0371","npc_0375","npc_0378","npc_0380","npc_0381","npc_0382","npc_0383","npc_0384","npc_0386","npc_0387","npc_0388","npc_0389","npc_0390","npc_0398","npc_0399","npc_0403","npc_0404","npc_0405","npc_0408","npc_900000","npc_900001","npc_900002","npc_900010","npc_900011","npc_900018"]

func _initialize() -> void:
	var unique := {}
	for id in IDS:
		var texture := Art.facepack_texture(id)
		assert(texture != null, "Missing bundled portrait: " + id)
		assert(texture.get_width() == 256 and texture.get_height() == 256)
		assert(Art.avatar(id) == texture and Art.portrait(id) == texture)
		var digest := texture.get_image().get_data().hex_encode().sha256_text()
		assert(not unique.has(digest), "Duplicate portrait: " + id)
		unique[digest] = true
	assert(unique.size() == 52)
	assert(Art.facepack_texture("npc_alt_0030_1") == null)
	print("PASS: 52 bundled 2D portraits, avatar/profile identity, unique textures and alias privacy")
	quit()
