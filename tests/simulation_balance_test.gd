extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Balance = preload("res://scripts/elo_balance.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Generations = preload("res://scripts/npc_generations.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Roles = preload("res://scripts/role_system.gd")
const Market = preload("res://scripts/club_market.gd")

func _total(c: Dictionary) -> int:
	var total := int(Balance.snapshot(c["faceit_players"])["total_elo"])
	for a in Accounts.state(c)["npc"].values():
		total += int(a["elo"])
	return total - int(Accounts.state(c)["minted_elo"]) + int(c.get("faceit_season_clock", {}).get("npc_removed", 0)) + Generations.ledger_adjustment(c)

# godot --headless --path . --script res://tests/simulation_balance_test.gd -- --days=730
func _initialize() -> void:
	var days := 30
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--days="):
			days = clampi(int(arg.trim_prefix("--days=")), 1, 3650)
	var c := Data.fresh_career()
	World.ensure_world(c)
	var before := Balance.snapshot(c["faceit_players"])
	assert(c["world_prehistory"]["match_count"] >= 2000)
	assert(c["world_prehistory"]["initial_total_elo"] == c["world_prehistory"]["final_total_elo"])
	Rules.sync_season(c)
	var initial_total := _total(c)
	var started := Time.get_ticks_msec()
	print("BALANCE initial: ", JSON.stringify(before))
	for day in range(2, days + 2):
		c["day"] = day
		Rules.sync_season(c)
		World.advance_world(c)
		if day % 30 == 0 or day == days + 1:
			var report := Balance.snapshot(c["faceit_players"])
			assert(_total(c) == initial_total)
			assert(int(report["count"]) == World.POPULATION)
			var ids := {}
			for p in c["faceit_players"]:
				assert(not ids.has(p["id"]))
				ids[p["id"]] = true
				assert(int(p["elo"]) >= 400)
				assert(float(p["skill"]) >= 0.0 and float(p["skill"]) <= 100.0)
			report["season"] = Rules.season_number(c)
			report["season_removed_elo"] = int(c["faceit_season_clock"]["npc_removed"])
			var role_totals := {}
			var role_counts := {}
			var skill_bands := [0, 0, 0, 0, 0]
			for role in Roles.ROLES:
				role_totals[role] = 0.0
				role_counts[role] = 0
			for p in c["faceit_players"]:
				var role := str(p["preferred_role"])
				role_counts[role] = int(role_counts.get(role, 0)) + 1
				skill_bands[mini(4, floori(float(p["skill"]) / 20.0))] += 1
				for key in Roles.ROLES:
					var mastery := Roles.skill(p, key)
					assert(mastery >= 1.0 and mastery <= 100.0)
					role_totals[key] += mastery
			for role in Roles.ROLES:
				role_totals[role] = float(role_totals[role]) / float(World.POPULATION)
			report["role_mean_mastery"] = role_totals
			report["preferred_roles"] = role_counts
			report["skill_bands_20"] = skill_bands
			var club_cash := {}
			for tag in Market.state(c)["clubs"]:
				var club := Market.club(c, tag)
				club_cash[tag] = int(club["cash"])
			report["club_cash"] = club_cash
			print("BALANCE day ", day, ": ", JSON.stringify(report))
			var total := _total(c)
			World.advance_world(c)
			assert(_total(c) == total)
		Report.day(day-1,days,{"calendar_day":day,"population":c["faceit_players"].size(),"elapsed_ms":Time.get_ticks_msec()-started})
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	World.ensure_world(restored)
	assert(Balance.snapshot(restored["faceit_players"]) == Balance.snapshot(c["faceit_players"]))
	print("PASS: ", days, " days, Elo conservation, population identity, bounded attributes, daily idempotence and JSON migration. Elapsed ms: ", Time.get_ticks_msec() - started)
	quit()
