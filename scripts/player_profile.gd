extends RefCounted

const World = preload("res://scripts/faceit_world.gd")
const Data = preload("res://scripts/game_data.gd")
const Art = preload("res://scripts/visual_assets.gd")

const RosterLookup = preload("res://scripts/roster_lookup.gd")

static func find(career: Dictionary, id: String, nickname: String = "") -> Dictionary:
	return RosterLookup.find(World.account_entries(career),id,nickname)

# A profile button only needs an identity, not a global ranking.
static func resolve_id(career: Dictionary,id: String,nickname: String="") -> String:
	var found := RosterLookup.find(World.account_entries(career),id,nickname,false)
	return str(found.get("player",{}).get("id",""))

