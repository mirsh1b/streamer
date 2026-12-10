extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Life = preload("res://scripts/living_world.gd")
const Gen = preload("res://scripts/npc_generations.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Market = preload("res://scripts/club_market.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Schema = preload("res://scripts/save_schema.gd")

func _ledger(c: Dictionary) -> int:
	var total := 0
	for p in c["faceit_players"]:
		total += int(p["elo"])
	for a in Accounts.state(c)["npc"].values():
		total += int(a["elo"])
	return total + Gen.ledger_adjustment(c)

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	Market.state(c)
	var original := _ledger(c)
	var p: Dictionary = c["faceit_players"][0]
	var id := str(p["id"])
	var old_name := str(p["name"])
	var old_matches := int(p["matches"])
	Rules.set_friend(c, id, true)
	assert(Gen.replace(c, 0, 28))
	assert(c["faceit_players"].size() == World.POPULATION)
	var rookie: Dictionary = c["faceit_players"][0]
	assert(rookie["id"] != id and rookie["population_slot"] == 0)
	assert(int(rookie["matches"]) == 0 and int(rookie["elo"]) == Accounts.START_ELO and bool(rookie["elo_calibrated_v2"]))
	assert(int(rookie["generation_v2"]["version"])==2 and rookie["generation_v2"]["kind"]==rookie["development"]["talent_class"])
	assert(int(rookie["development"]["age"]) >= 16 and int(rookie["development"]["age"]) <= 19)
	assert(World.profile(c, id)["name"] == old_name and World.profile(c,id)["matches"] == old_matches)
	assert(World.profile(c,id).has("retired_day") and Rules.is_friend(c,id))
	assert(World.make_lobby(c,[id],"MIRAGE",42).is_empty())
	var retired_alias: String = str(Accounts.state(c)["npc"].keys()[0])
	var owner := Accounts.owner_id(retired_alias)
	for i in range(c["faceit_players"].size()):
		if c["faceit_players"][i]["id"] == owner:
			assert(Gen.replace(c,i,28))
			break
	assert(not Accounts.state(c)["npc"].has(retired_alias))
	assert(World.profile(c,retired_alias).has("retired_day"))
	assert(_ledger(c) == original)
	for tag in Market.state(c)["clubs"]:
		assert(Market.lineup(c,str(tag),false).size() == 5)
	for active in World.account_ladder(c):
		assert(not active.has("retired_day"))
	var restored := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	World.ensure_world(restored)
	assert(restored["faceit_players"][0]["id"] == rookie["id"])
	var saved_spec: Dictionary=restored["faceit_players"][0]["generation_v2"]
	var original_spec: Dictionary=rookie["generation_v2"]
	assert(saved_spec.size()==original_spec.size())
	for key in original_spec:
		if original_spec[key] is int or original_spec[key] is float:
			assert(is_equal_approx(float(saved_spec[key]),float(original_spec[key])))
		else:
			assert(saved_spec[key]==original_spec[key])
	assert(str(Gen.state(restored)["birth_seed_v2"])==str(Gen.state(c)["birth_seed_v2"]))
	var next_a := Gen.newcomer(c,0,100)
	var next_b := Gen.newcomer(restored,0,100)
	assert(next_a["id"]==next_b["id"] and next_a["name"]==next_b["name"] and next_a["generation_v2"]==next_b["generation_v2"])
	assert(World.profile(restored,id)["name"] == old_name)
	assert(_ledger(restored) == original)
	assert(Gen.retirement_probability(22,false,40.0) == 0.0)
	assert(Gen.retirement_probability(45,true,90.0) == 1.0)
	assert(Gen.review(restored,29) == 0)
	var count := int(Gen.state(restored)["retired_count"])
	Gen.state(restored)["last_review"] = 56
	assert(Gen.review(restored,56) == 0 and Gen.state(restored)["retired_count"] == count)
	var eligible: Dictionary = restored["faceit_players"][10]
	var eligible_id := str(eligible["id"])
	eligible["development"]["age"] = 45
	var reserved: Array = []
	for active in restored["faceit_players"]:
		if active["id"] != eligible_id:
			reserved.append(active["id"])
	restored["day"] = 84
	# A LIVE match prevents removal even if the caller omits its ID.
	restored["live_faceit"]={"active":[{"lobby":{"ours":[{"id":eligible_id}],"theirs":[]}}]}
	assert(Gen.review(restored,84,reserved) == 0)
	assert(Gen.state(restored)["pending_retirements_v2"].has(eligible_id))
	restored["live_faceit"]={"active":[]}
	assert(Gen.review(restored,85,reserved) == 1)
	assert(World.profile(restored,eligible_id).has("retired_day"))
	assert(Gen.review(restored,85,reserved) == 0)
	assert(not Gen.state(restored)["pending_retirements_v2"].has(eligible_id))
	assert(_ledger(restored) == original)
	var report := Gen.distribution(restored,85)
	var total := 0
	for n in report["bands"]: total+=int(n)
	assert(total==World.POPULATION)
	print("PASS: new unique identities, archived profiles/aliases, stable population, roster integrity, Elo accounting and save migration.")
	quit()
