extends SceneTree

const Art = preload("res://scripts/visual_assets.gd")
const Profiles = preload("res://scripts/player_profile.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var a := Art.avatar("npc_0000")
	var b := Art.avatar("npc_0001")
	assert(a != null and b != null)
	assert(a == Art.avatar("npc_0000"))
	assert(a.get_image().get_data() != b.get_image().get_data())
	var images := {}
	for map_name in Art.MAPS:
		var tex := Art.map_art(map_name)
		assert(tex != null and tex.get_width() == 240)
		var data := tex.get_image().get_data()
		assert(not images.has(hash(data)))
		images[hash(data)] = true
	for division in Data.scene_rosters():
		for team in division["teams"]:
			assert(Art.logo(team["tag"]) != null)
			for nickname in team["players"]:
				assert(not Profiles.find(c, "", nickname).is_empty())
	var p := Profiles.find(c, "npc_0000")
	assert(int(p["rank"]) > 0 and p["player"]["name"] == "f0x")
	assert(Profiles.find(c, "you")["player"]["name"] == "ROOKIE")
	assert(Profiles.find(c, "missing").is_empty())
	print("PASS: deterministic male portraits, team logos, map artwork and persistent player profiles.")
	quit()
