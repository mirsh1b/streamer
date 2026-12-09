extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Balance = preload("res://scripts/elo_balance.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")

func _total(c: Dictionary) -> int:
	var total := int(Balance.snapshot(c["faceit_players"])["total_elo"])
	for a in Accounts.state(c)["npc"].values():
		total += int(a["elo"])
	return total - int(Accounts.state(c)["minted_elo"]) + int(c.get("faceit_season_clock", {}).get("npc_removed", 0))

# godot --headless --path . --script res://tests/simulation_balance_test.gd -- --days=730
func _initialize() -> void:
	var days := 30
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--days="):
			days = clampi(int(arg.trim_prefix("--days=")), 1, 3650)
	var c := Data.fresh_career()
	World.ensure_world(c)
	var before := Balance.snapshot(c["faceit_players"])
	assert(before["bands"] == Balance.TARGET)
	Rules.sync_season(c)
	var initial_total := _total(c)
	var started := Time.get_ticks_msec()
	print("BALANCE initial: ", JSON.stringify(before))
	for day in range(2, days + 2):
		c["day"] = day
		World.advance_world(c)
		Rules.sync_season(c)
		if day % 30 == 0 or day == days + 1:
			var report := Balance.snapshot(c["faceit_players"])
			assert(_total(c) == initial_total)
			assert(int(report["count"]) == 1000)
			var ids := {}
			for p in c["faceit_players"]:
				assert(not ids.has(p["id"]))
				ids[p["id"]] = true
				assert(int(p["elo"]) >= 400)
				assert(float(p["skill"]) >= 0.0 and float(p["skill"]) <= 100.0)
			report["season"] = Rules.season_number(c)
			report["season_removed_elo"] = int(c["faceit_season_clock"]["npc_removed"])
			print("BALANCE day ", day, ": ", JSON.stringify(report))
			var total := _total(c)
			World.advance_world(c)
			assert(_total(c) == total)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	World.ensure_world(restored)
	assert(Balance.snapshot(restored["faceit_players"]) == Balance.snapshot(c["faceit_players"]))
	print("PASS: ", days, " days, Elo conservation, population identity, bounded attributes, daily idempotence and JSON migration. Elapsed ms: ", Time.get_ticks_msec() - started)
	quit()
