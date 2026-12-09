extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const Bio = preload("res://scripts/player_bio.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Names = preload("res://scripts/npc_nicknames.gd")

func _initialize() -> void:
	_nickname_regression()
	var c := Data.fresh_career()
	World.ensure_world(c)
	assert(World.POPULATION==1151 and c["faceit_players"].size()==1151)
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
	assert(counts=={"STREAMER":42,"VETERAN":29,"FACEIT":50})
	var legacy: Dictionary=c.duplicate(true)
	legacy["faceit_players"]=legacy["faceit_players"].slice(0,1030)
	legacy.erase("roster_expansion_v1")
	var before: Array=legacy["faceit_players"].duplicate(true)
	World.ensure_world(legacy)
	assert(legacy["faceit_players"].size()==1151)
	for i in range(1030):
		assert(legacy["faceit_players"][i]==before[i],"Existing NPC changed: %d"%i)
	for i in range(1030,1151):
		assert(legacy["faceit_players"][i]["matches"]==0)
		assert(legacy["faceit_players"][i]["history"].is_empty())
	# Previous 1131-slot roster migrates in place, preserving all existing players.
	var previous: Dictionary=c.duplicate(true)
	previous["faceit_players"]=previous["faceit_players"].slice(0,1131)
	var old_players: Array=previous["faceit_players"].duplicate(true)
	World.ensure_world(previous)
	assert(previous["faceit_players"].size()==1151)
	for i in range(1131):
		assert(previous["faceit_players"][i]==old_players[i],"Legend migration changed existing slot: %d"%i)
	for i in range(1131,1141):
		var p: Dictionary=previous["faceit_players"][i]
		var source := Streamers.roster_profile(str(p["id"]))
		assert(p["matches"]==0 and p["history"].is_empty())
		assert(source.has("legend_stats") and p["development"]["birth_reference_quality"]=="PUBLIC BIRTH DATE")
		assert(Attributes.ProGame.level(p["development"])>=80.0)
		assert(p["preferred_role"]==source["role"])
		var before_stats: Dictionary=p["development"]["attributes"].duplicate(true)
		Attributes.ensure(p)
		assert(p["development"]["attributes"]==before_stats)
		assert(Bio.describe(p,"ru")["kind"]=="REFERENCE")
	# Preserve the complete previous 1141-player roster when media players join.
	var media_save: Dictionary=c.duplicate(true)
	media_save["faceit_players"]=media_save["faceit_players"].slice(0,1141)
	var media_before: Array=media_save["faceit_players"].duplicate(true)
	World.ensure_world(media_save)
	assert(media_save["faceit_players"].size()==1151)
	for i in range(1141):
		assert(media_save["faceit_players"][i]==media_before[i],"Media migration changed existing slot: %d"%i)
	for i in range(1141,1151):
		var p: Dictionary=media_save["faceit_players"][i]
		var source := Streamers.roster_profile(str(p["id"]))
		assert(p["npc_category"]=="STREAMER" and p["matches"]==0 and p["history"].is_empty())
		assert(source.has("legend_stats") and p["preferred_role"]==source["role"])
		assert(p["development"]["signature_style"]==source["legend_stats"]["style"])
		assert(Bio.describe(p,"ru")["kind"]=="REFERENCE")
		var before_stats: Dictionary=p["development"]["attributes"].duplicate(true)
		Attributes.ensure(p)
		assert(p["development"]["attributes"]==before_stats)
	var saved: Dictionary=JSON.parse_string(JSON.stringify(legacy))
	World.ensure_world(saved)
	assert(saved["faceit_players"].size()==1151)
	for i in range(1151):
		assert(saved["faceit_players"][i]["id"]==legacy["faceit_players"][i]["id"])
	print("PASS: expanded roster 1151, 42 media, 29 veterans, 50 fictional, bilingual lore, preserved legacy slots")
	quit()


func _nickname_regression() -> void:
	var keys := {}
	for slot in range(Streamers.TOTAL):
		var id := "npc_%04d"%slot if slot<Streamers.BASE_POPULATION else Streamers.identity(slot)
		var nickname := Names.for_index(slot) if slot<Streamers.BASE_POPULATION else str(Streamers.roster_profile(id)["name"])
		var key := Names.similarity_key(nickname)
		assert(not key.is_empty())
		if keys.has(key):
			assert(keys[key]=="npc_0000" and id=="npc_0115","Similar roster name: "+nickname)
		else:
			keys[key]=id
	assert(Names.SIMILAR_NICK_OLD.size()==61)
	var c := {"faceit_players":[],"player_name":"DeltaFlick","faceit_accounts":{"own":{"a":{"name":"KotikNaB"}},"npc":{"b":{"name":"CrowPulse"}}},"npc_generations":{"retired":{},"retired_aliases":{}}}
	for id in Names.SIMILAR_NICK_OLD:
		var old := str(Names.SIMILAR_NICK_OLD[id])
		c["faceit_players"].append({"id":id,"name":old,"elo":2345,"skill":71.2,"matches":77,"history":[{"name":old,"score":13}],"faceit_name":old})
	c["faceit_players"].append({"id":"npc_0210","name":"alpha","elo":3000})
	var snapshot: Array = c["faceit_players"].duplicate(true)
	Names.migrate_similar(c)
	var used := {}
	for i in range(c["faceit_players"].size()):
		var p: Dictionary = c["faceit_players"][i]
		var old: Dictionary = snapshot[i]
		var key := Names.similarity_key(str(p["name"]))
		assert(not used.has(key))
		used[key]=true
		assert(p["id"]==old["id"] and p["elo"]==old["elo"])
		if Names.SIMILAR_NICK_OLD.has(p["id"]):
			assert(p["name"]!=old["name"] and p["faceit_name"]==p["name"])
			assert(p["matches"]==old["matches"] and p["skill"]==old["skill"] and p["history"]==old["history"])
		else: assert(p==old)
	assert(not used.has(Names.similarity_key("DeltaFlick")) and not used.has(Names.similarity_key("KotikNaB")) and not used.has(Names.similarity_key("CrowPulse")))
	var migrated: Array = c["faceit_players"].duplicate(true)
	Names.migrate_similar(c)
	assert(c["faceit_players"]==migrated)
	print("PASS: nickname normalization, 61 targeted migrations, preserved histories and reserved accounts")
