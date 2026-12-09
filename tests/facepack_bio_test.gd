extends SceneTree
const Bio = preload("res://scripts/player_bio.gd")
const Art = preload("res://scripts/visual_assets.gd")
func _initialize() -> void:
	var real := Bio.describe({"id":"npc_0030"},"ru")
	assert(real["kind"]=="VERIFIED" and not str(real["source"]).is_empty())
	assert(Bio.describe({"id":"npc_0038"},"en")["kind"]=="VERIFIED")
	assert(Bio.describe({"id":"npc_0019"},"ru")["kind"]=="VERIFIED")
	var f := {"id":"npc_0000","preferred_role":"ENTRY"}
	assert(Bio.describe(f,"ru")==Bio.describe(f,"ru"))
	assert(Bio.describe(f,"ru")["kind"]=="FICTION")
	assert(str(Bio.describe(f,"ru")["text"]).begins_with("s0n1c"))
	assert(Bio.describe({"id":"npc_0030","is_alias":true},"ru")["kind"]=="PRIVATE")
	assert(Bio.describe({"id":"npc_900000"},"ru")["kind"]=="PENDING_REAL")
	assert(Art.facepack_texture("npc_alt_0030_1")==null)
	assert(Art.facepack_texture("npc_../../outside")==null)
	assert(Art.avatar("npc_0000")!=null)
	var distinct := {}
	for id in ["npc_0000","npc_0001","npc_0002","npc_0003"]:
		var illustration := Art.character_texture(id)
		assert(illustration != null and illustration.get_width()==300)
		assert(Art.character_texture(id)==illustration)
		var digest := illustration.get_image().get_data().hex_encode().sha256_text()
		assert(not distinct.has(digest))
		distinct[digest] = true
	assert(Art.character_texture("npc_0030")==null)
	assert(Art.character_texture("npc_alt_0000_1")==null)
	assert(Bio.describe({"id":"npc_0023"},"ru")["kind"]=="VERIFIED")
	print("PASS: verified and fictional biography separation, alias privacy, optional facepack fallback")
	quit()
