extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Sim = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var buyers: Array = c["faceit_players"].filter(func(p: Dictionary) -> bool: return bool(p.get("account_buyer", false)))
	assert(buyers.size() == World.ACCOUNT_BUYER_COUNT)
	var p: Dictionary = buyers[0]
	assert(float(p["skill"]) < 50.0 and int(p["matches"]) >= 20)
	for row in p["history"]:
		assert(int(row["engine_version"]) == 2)
	# Explicit diagnostic fixture, not a claim about generated match performance.
	assert(World.potential_account_buyer({"account_buyer": true, "elo": 3000}, {"count": 20, "kd": 0.6, "adr": 55.0}))
	assert(str(p["career_life"]["club"]).is_empty())
	var old_elo := int(p["elo"])
	var saved := c.duplicate(true)
	World.ensure_world(saved)
	assert(int(World.profile(saved, p["id"])["elo"]) == old_elo)
	var improved := p.duplicate(true)
	for row in improved["history"]:
		row["kills"] = row["deaths"]
	assert(not World.potential_account_buyer(improved))
	improved = p.duplicate(true)
	improved["elo"] = 2000
	assert(not World.potential_account_buyer(improved))
	var rng := RandomNumberGenerator.new()
	rng.seed = 71239
	var hits := 0
	for i in range(20000):
		hits += int(World.rare_account_buyer_roll(rng))
	assert(hits >= 200 and hits <= 400, "Rare roll must remain between 1 and 2 percent.")
	var hit_seed := -1
	var miss_seed := -1
	for seed in range(1000):
		rng.seed = seed
		if World.rare_account_buyer_roll(rng):
			hit_seed = seed
		else:
			miss_seed = seed
		if hit_seed >= 0 and miss_seed >= 0:
			break
	assert(hit_seed >= 0 and miss_seed >= 0)
	# Make one controlled suspect for the matchmaking test regardless of actual history.
	p["elo"] = 3000
	for row in p["history"]:
		row["kills"] = 5
		row["deaths"] = 20
		row["damage"] = 600
	c["elo"] = 3000
	Rules.social(c)["queue_hour"] = 19
	var lobby := World.make_lobby(c, [], "MIRAGE", hit_seed, -1)
	assert(lobby["ours"].size() == 5 and lobby["theirs"].size() == 5)
	var flagged: Array = []
	var seen := {}
	for member in lobby["ours"] + lobby["theirs"]:
		assert(not seen.has(member["id"]))
		seen[member["id"]] = true
		if bool(member.get("potential_account_buyer", false)):
			flagged.append(member)
	assert(flagged.size() == 1)
	assert(float(flagged[0]["skill"]) < 50.0)
	var result := Sim.new().simulate_match(c, "MIRAGE", 42, lobby)
	var board_flags := 0
	for row in result["scoreboard"]:
		board_flags += int(bool(row.get("potential_account_buyer", false)))
	assert(board_flags == 1)
	var ordinary := World.make_lobby(c, [], "MIRAGE", miss_seed, -1)
	for member in ordinary["ours"] + ordinary["theirs"]:
		assert(not bool(member.get("potential_account_buyer", false)))
	c["elo"] = 800
	var low := World.make_lobby(c, [], "MIRAGE", hit_seed, -1)
	for member in low["ours"] + low["theirs"]:
		assert(not bool(member.get("potential_account_buyer", false)))
	print("PASS: rare account-buyer roll %d/20000, stable identity, real low stats, one per lobby, no forced low-Elo mismatch, scoreboard flag." % hits)
	quit()
