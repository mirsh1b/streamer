extends SceneTree

const Art = preload("res://scripts/visual_assets.gd")
const Names = preload("res://scripts/npc_nicknames.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")

func _initialize() -> void:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/facepack/manifest.json"))
	assert(manifest is Dictionary and manifest.get("portraits") is Array)
	var portraits: Array = manifest["portraits"]
	assert(portraits.size() == int(manifest["count"]) and portraits.size() >= 52)
	var unique := {}
	var new_sheet_tiles := {}
	var identities := {}
	for entry in portraits:
		var id := str(entry["id"])
		assert(not identities.has(id), "Duplicate manifest ID: " + id)
		identities[id] = true
		if entry.get("source_sheet", "") == "fictional_roster_50_01":
			var tile := int(entry.get("source_tile", 0))
			assert(tile >= 1 and tile <= 50 and not new_sheet_tiles.has(tile))
			assert(id.begins_with("npc_900") and entry["kind"] == "AI_FICTIONAL_CHARACTER")
			new_sheet_tiles[tile] = true
		var slot := int(id.trim_prefix("npc_"))
		var streamer := Streamers.roster_profile(id)
		var expected := str(streamer.get("name","")) if not streamer.is_empty() else Names.for_index(slot)
		assert(expected == str(entry["name"]), "Wrong NPC identity: " + id)
		var texture := Art.facepack_texture(id)
		assert(texture != null, "Missing bundled portrait: " + id)
		var size: Array = entry.get("size", manifest.get("size", [256, 256]))
		assert(size.size() == 2 and texture.get_width() == int(size[0]) and texture.get_height() == int(size[1]), "Wrong portrait dimensions: " + id)
		assert(Art.avatar(id) == texture and Art.portrait(id) == texture)
		var digest := texture.get_image().get_data().hex_encode().sha256_text()
		assert(not unique.has(digest), "Duplicate portrait: " + id)
		unique[digest] = true
	assert(unique.size() == portraits.size())
	assert(new_sheet_tiles.size() == 50, "Missing roster sheet portraits")
	assert(Art.facepack_texture("npc_alt_0030_1") == null)
	print("PASS: bundled 2D portraits: ",unique.size(),", avatar/profile identity, unique textures and alias privacy")
	quit()
