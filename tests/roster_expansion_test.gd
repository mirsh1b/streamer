extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const Bio = preload("res://scripts/player_bio.gd")
const Attributes = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	assert(World.POPULATION==1131 and c["faceit_players"].size()==1131)
	var ids := {}
	var names := {}
	var counts := {}
	var lore := {}
	for p in c["faceit_players"]:
		assert(not ids.has(p["id"]) and not names.has(str(p["name"]).to_lower()))
		ids[p["id"]]=true
		names[str(p["name"]).to_lower()]=true
		if int(p.get("population_slot",0))<Streamers.LEGACY_TOTAL: continue
		var source := Streamers.roster_profile(str(p["id"]))
		assert(p["npc_category"]==source["category"])
		assert(Attributes.talent_class(str(p["id"]))==("PRODIGY" if str(p["id"])=="npc_900130" else "ORDINARY"))
		assert(p.has("career_life") and p.has("development") and p.has("role_skills"))
		counts[p["npc_category"]]=int(counts.get(p["npc_category"],0))+1
		var ru := Bio.describe(p,"ru")
		var en := Bio.describe(p,"en")
		assert(str(ru["text"]).length()>=120 and str(en["text"]).length()>=120)
		assert(not lore.has(ru["text"]))
		lore[ru["text"]]=true
		assert(ru["kind"]==("FICTION" if p["npc_category"]=="FACEIT" or str(p["id"])=="npc_900130" else "REFERENCE"))
		assert(Bio.describe({"id":p["id"],"is_alias":true},"ru")["kind"]=="PRIVATE")
	assert(counts=={"STREAMER":31,"VETERAN":20,"FACEIT":50})
	var legacy: Dictionary=c.duplicate(true)
	legacy["faceit_players"]=legacy["faceit_players"].slice(0,1030)
	legacy.erase("roster_expansion_v1")
	var before: Array=legacy["faceit_players"].duplicate(true)
	World.ensure_world(legacy)
	assert(legacy["faceit_players"].size()==1131)
	for i in range(1030):
		assert(legacy["faceit_players"][i]==before[i],"Existing NPC changed: %d"%i)
	for i in range(1030,1131):
		assert(legacy["faceit_players"][i]["matches"]==0)
		assert(legacy["faceit_players"][i]["history"].is_empty())
	var saved: Dictionary=JSON.parse_string(JSON.stringify(legacy))
	World.ensure_world(saved)
	assert(saved["faceit_players"].size()==1131)
	for i in range(1131):
		assert(saved["faceit_players"][i]["id"]==legacy["faceit_players"][i]["id"])
	print("PASS: expanded roster 1131, 31 media, 20 veterans, 50 fictional, bilingual lore, preserved legacy slots")
	quit()
