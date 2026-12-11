extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Awards = preload("res://scripts/faceit_season_awards.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const World = preload("res://scripts/faceit_world.gd")
const SeasonUI = preload("res://scripts/faceit_season_ui.gd")

func _initialize() -> void:
	assert(SeasonUI.top_page_size(720)==6)
	assert(SeasonUI.top_page_size(900)==9)
	assert(SeasonUI.top_page_size(1080)==12)
	var c := Data.fresh_career()
	World.ensure_world(c)
	Rules.sync_season(c)
	c["elo"] = 4500
	c["matches"] = 25
	for i in range(25):
		var npc: Dictionary = c["faceit_players"][i]
		npc["elo"] = 4400 - i * 10
		npc["matches"] = int(npc["matches"]) + 10
	var banned: Dictionary = c["faceit_players"][25]
	banned["elo"] = 6000
	banned["matches"] = int(banned["matches"]) + 20
	c["faceit_moderation"] = {"bans": {str(banned["id"]): 999}}
	assert(Accounts.create(c, "season_alt"))
	Rules.sync_season(c)
	c["elo"] = 4600
	c["matches"] = 11
	var rows := Awards.standings(c)
	assert(rows[0]["id"] == "you:alt_1" and rows[1]["id"] == "you:main")
	assert(rows.size() == 27)
	c["day"] = Rules.SEASON_DAYS + 1
	Rules.sync_season(c)
	var archive: Dictionary = Awards.state(c)["archive"]["1"]
	assert(archive["top"].size() == 20 and archive["top"][0]["elo"] == 4600)
	assert(archive["top"][1]["elo"] == 4500 and archive["own"]["you:main"]["rank"] == 2)
	assert(int(c["elo"]) == 3000)
	assert(Awards.honors(c, "you")["champion"] == 1)
	assert(Accounts.switch(c, "main"))
	Rules.sync_season(c)
	assert(Awards.honors(c, "you")["top20"] == 1 and Awards.honors(c, "you")["champion"] == 0)
	assert(Awards.state(c)["archive"].size() == 1)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	Rules.sync_season(restored)
	assert(Awards.state(restored)["archive"]["1"]["top"][0]["elo"] == 4600)
	assert(Awards.honors(restored, "you")["top20"] == 1)
	var legacy := Data.fresh_career()
	legacy["day"] = 100
	World.ensure_world(legacy)
	Rules.sync_season(legacy)
	legacy["elo"] = 6000
	legacy["matches"] = 20
	legacy["day"] = Rules.SEASON_DAYS + 1
	Rules.sync_season(legacy)
	assert(Awards.state(legacy)["archive"]["1"]["partial"])
	assert(Awards.honors(legacy, "you").is_empty())
	print("PASS: top 20 before reset, minimum activity, banned exclusion, account isolation, partial legacy seasons and JSON archive.")
	quit()
