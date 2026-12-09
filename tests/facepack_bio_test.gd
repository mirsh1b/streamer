extends SceneTree
const Bio = preload("res://scripts/player_bio.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Nicknames = preload("res://scripts/npc_nicknames.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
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
	assert(Bio.describe({"id":"npc_900000"},"ru")["kind"]=="VERIFIED")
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
	var fictional_ru := {}
	var fictional_en := {}
	var factual_count := 0
	var reference_count := 0
	for slot in range(Streamers.TOTAL):
		var id := "npc_%04d" % slot if slot < Streamers.BASE_POPULATION else Streamers.identity(slot)
		var is_real := Nicknames.REAL_PROFILES.has(id) or not Streamers.lookup_profile(id).is_empty()
		var p := {"id":id,"preferred_role":"ENTRY"}
		var ru := Bio.describe(p,"ru")
		var en := Bio.describe(p,"en")
		assert(str(ru["text"]).length()>40 and str(en["text"]).length()>40)
		assert(ru["kind"]==en["kind"])
		assert(Bio.describe({"id":id,"preferred_role":"AWP"},"ru")==ru)
		if is_real:
			assert(ru["kind"] in ["VERIFIED","REFERENCE"])
			if ru["kind"]=="VERIFIED":
				assert(not str(ru["source"]).is_empty())
				factual_count += 1
			else:
				assert(str(ru["text"]).contains("NEXT ROUND"))
				reference_count += 1
		else:
			assert(ru["kind"]=="FICTION")
			assert(not fictional_ru.has(ru["text"]) and not fictional_en.has(en["text"]))
			fictional_ru[ru["text"]] = true
			fictional_en[en["text"]] = true
	assert(factual_count+reference_count+fictional_ru.size()==Streamers.TOTAL)
	assert(factual_count==396 and reference_count==0 and fictional_ru.size()==634)
	assert(Bio.describe({"id":"npc_9000999"},"ru")["kind"]=="FICTION")
	assert(Bio.describe({"id":"npc_alt_0000_1"},"en")["kind"]=="PRIVATE")
	print("LORE COVERAGE: ",factual_count," verified, ",reference_count," reference, ",fictional_ru.size()," distinct fictional")
	print("PASS: verified and fictional biography separation, alias privacy, optional facepack fallback")
	quit()
