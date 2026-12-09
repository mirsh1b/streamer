extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	Clock.state(c)["minute"] = 1080
	var bands := [650, 1500, 2000, 2800, 3400, 4000, 4500]
	var eligible := 0
	for p in c["faceit_players"]:
		if Rules.available(c,str(p["id"]),1,1080) and not Moderation.banned(c,str(p["id"]),1) and not World.potential_account_buyer(p):
			p["elo"] = bands[eligible % bands.size()]
			eligible += 1
	assert(eligible >= 70)
	var mean_spreads := []
	var elite_mixed := 0
	var elite_2800 := 0
	var start := Time.get_ticks_msec()
	for rating in [650, 2000, 4000]:
		c["elo"] = rating
		var radius := int(Rules.search_ranges(c)[0])
		var spread_sum := 0.0
		var max_gap := 0.0
		for seed_value in range(30):
			var lobby := World.make_lobby(c,[],"MIRAGE",seed_value,radius)
			assert(lobby.get("ours",[]).size()==5 and lobby.get("theirs",[]).size()==5)
			var owners := {}
			var ratings: Array = []
			for p in lobby["ours"]+lobby["theirs"]:
				var owner := Accounts.owner_id(str(p["id"]))
				assert(not owners.has(owner))
				owners[owner] = true
				assert(absi(int(p["elo"])-rating)<=radius)
				ratings.append(int(p["elo"]))
			var spread := int(ratings.max())-int(ratings.min())
			spread_sum += spread
			max_gap = maxf(max_gap,absf(float(lobby["our_avg"])-float(lobby["enemy_avg"])))
			if rating == 4000:
				elite_mixed += int(spread >= 1000)
				elite_2800 += int(lobby["ours"].any(func(p: Dictionary) -> bool: return int(p["elo"])==2800))
		mean_spreads.append(spread_sum/30.0)
		print("ELO=",rating," initial=",radius," mean spread=",spread_sum/30.0," max team-average gap=",max_gap)
	print("Elite mixed >=1000=",elite_mixed,"/30; 2800 teammate=",elite_2800,"/30; duration_ms=",Time.get_ticks_msec()-start)
	assert(mean_spreads[0] < mean_spreads[1] and mean_spreads[1] < mean_spreads[2])
	assert(elite_mixed >= 24 and elite_2800 >= 10)
	assert(Rules.search_ranges(c)[0] >= 1200)
	Clock.state(c)["minute"] = 120
	assert(Rules.search_ranges(c)[0] >= 2000)
	assert(Rules.search_ranges(c).back() == 999999)
	print("PASS: Elo-dependent lobby diversity, same-team 2800/4000, unique owners and night expansion")
	quit()
