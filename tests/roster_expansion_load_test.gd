extends SceneTree

const Expansion = preload("res://scripts/roster_expansion.gd")
const Special = preload("res://scripts/special_npc.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const World = preload("res://scripts/faceit_world.gd")

func _initialize() -> void:
	assert(Expansion.DATA.size() == Expansion.COUNT, "Roster expansion COUNT does not match DATA")
	assert(Special != null, "Special NPC catalog failed to preload")
	for slot in range(Streamers.BASE_POPULATION, Streamers.TOTAL):
		var id := Streamers.identity(slot)
		var profile := Streamers.roster_profile(id)
		assert(profile.has("name"), "Missing catalog name at slot %d id %s" % [slot, id])
	var career := {"day": 1, "faceit_players": []}
	var first := World._streamer(career, Streamers.BASE_POPULATION)
	assert(first.has("name"), "First legacy streamer did not initialize")
	assert(not first.has("life_preferences"), "Absent optional life_preferences should stay absent")
	career["faceit_players"].append(first)
	var second := World._streamer(career, Streamers.BASE_POPULATION + 1)
	assert(second.has("name"), "Second legacy streamer did not initialize")
	career["faceit_players"].append({})
	var third := World._streamer(career, Streamers.BASE_POPULATION + 2)
	assert(third.has("name"), "Malformed saved NPC must not break duplicate-name validation")
	print("PASS: ", Streamers.TOTAL - Streamers.BASE_POPULATION, " catalog slots; optional metadata; malformed-save name checks")
	quit()
