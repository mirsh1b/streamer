extends SceneTree

const Aim = preload("res://scripts/aim_hub.gd")
const View = preload("res://scripts/aim_live_duel_view.gd")
const Data = preload("res://scripts/game_data.gd")

func _test_weapon_labels() -> void:
	assert(View.weapon_class_label({"weapon":"RIFLE"}) == "RIFLE")
	assert(View.weapon_class_label({"weapon":"PISTOL"}) == "PISTOL")
	assert(View.weapon_class_label({"weapon":"AWP"}) == "AWP")
	assert(View.weapon_class_label({"weapon":"AK-47","mode":"PISTOL"}) == "PISTOL")
	assert(View.weapon_class_label({"weapon":"Glock-18","mode":"AWP"}) == "AWP")
	assert(View.weapon_class_label({"weapon":"AK-47"}) == "RIFLE")
	assert(View.weapon_class_label({}) == "RIFLE")

func _test_damage_display() -> void:
	assert(View.effective_damage(100, 27, 4) == 100)
	assert(View.effective_damage(100, 200, 1) == 100)
	assert(View.effective_hit_damage(100, 200, 1) == 100)
	assert(View.effective_hit_damage(100, 27, 3) == 27)
	assert(View.effective_hit_damage(100, 27, 4) == 19)
	assert(View.effective_hit_damage(100, 85, 2) == 15)
	assert(View.effective_hit_damage(100, 459, 1) == 100)
	assert(View.effective_hit_damage(100, 21, 5) == 16)
	assert(View.effective_hit_damage(100, 26, 4) == 22)
	assert(View.effective_hit_damage(100, 27, 0) == 0)

	for mode in Aim.MODES:
		for zone in ["HEAD", "BODY", "LEGS"]:
			var damage := Aim._duel_visual_damage(mode, zone)
			var shots := ceili(100.0 / float(damage))
			assert(damage > 0)
			assert(View.effective_damage(100, damage, shots) == 100)
			assert(View.effective_hit_damage(100, damage, shots) <= damage)
			if zone == "LEGS":
				assert(damage < 100 and shots >= 2)
			if mode == "AWP" and zone == "BODY":
				assert(damage == 85 and shots == 2)
			if mode == "AWP" and zone == "HEAD":
				assert(damage == 459 and shots == 1)

func _test_generated_events() -> int:
	var checks := 0
	var zone_seen: Dictionary = {"RIFLE": {}, "PISTOL": {}, "AWP": {}}
	for mode in Aim.MODES:
		for seed_value in range(1, 65):
			for round_number in range(1, 26):
				var rounds: Array = []
				for index in range(round_number):
					rounds.append(index % 2)
				var winner := round_number % 2
				var event: Dictionary = Aim._duel_round_visual_event(
					{"mode": mode, "seed": seed_value, "rounds": rounds},
					winner
				)
				assert(event.get("mode") == mode)
				assert(event.get("weapon") == mode)
				assert(event.get("winner") == winner)
				assert(int(event.get("round", 0)) == round_number)
				assert(event.get("zone") in ["HEAD", "BODY", "LEGS"])
				zone_seen[mode][str(event["zone"])] = true
				var damage := int(event["damage_per_shot"])
				var shots := int(event["shots"])
				assert(damage == Aim._duel_visual_damage(mode, str(event["zone"])))
				assert(shots == ceili(100.0 / float(damage)))
				assert(int(event["total_damage"]) == 100)
				assert(int(event["target_hp"]) == 100)
				if event["zone"] == "LEGS":
					assert(damage < 100 and shots > 1)
				if mode == "AWP" and event["zone"] == "BODY":
					assert(damage < 100 and shots > 1)
				checks += 1
	for mode in Aim.MODES:
		assert(zone_seen[mode].size() == 3, "All hit zones must be reachable for " + mode)
	return checks

func _test_live_entrypoint_wires_visual_events() -> void:
	var main_source := FileAccess.get_file_as_string("res://scripts/main.gd")
	assert(main_source.contains('session["visual_events_enabled"] = true'))
	assert(main_source.contains('Aim.play_duel_round(session)'))
	assert(main_source.contains('session.get("last_event",{}).duplicate(true)'))

func _test_visuals_do_not_change_results() -> int:
	var a: Dictionary = Data.fresh_career()
	var b: Dictionary = Data.fresh_career()
	a["id"] = "aim_visual_qa_a"
	b["id"] = "aim_visual_qa_b"
	a["player_name"] = "VISUAL QA A"
	b["player_name"] = "VISUAL QA B"
	var rounds_checked := 0
	for mode in Aim.MODES:
		var without_visuals: Dictionary = Aim.create_duel_session(a.duplicate(true), b.duplicate(true), mode, 721991)
		var with_visuals: Dictionary = Aim.create_duel_session(a.duplicate(true), b.duplicate(true), mode, 721991)
		assert(not without_visuals.is_empty() and not with_visuals.is_empty())
		with_visuals["visual_events_enabled"] = true
		while not Aim.duel_finished(without_visuals):
			var plain_winner := Aim.play_duel_round(without_visuals)
			var visual_winner := Aim.play_duel_round(with_visuals)
			assert(plain_winner == visual_winner)
			assert(without_visuals["score"] == with_visuals["score"])
			assert(without_visuals["rounds"] == with_visuals["rounds"])
			var plain_rng: RandomNumberGenerator = without_visuals["rng"]
			var visual_rng: RandomNumberGenerator = with_visuals["rng"]
			assert(plain_rng.state == visual_rng.state, "Visual event must not consume match RNG")
			var event: Dictionary = with_visuals.get("last_event", {})
			assert(not event.is_empty())
			assert(event.get("weapon") == mode)
			assert(event.get("winner") == visual_winner)
			assert(int(event.get("round", 0)) == with_visuals["rounds"].size())
			assert(int(event.get("total_damage", 0)) == 100)
			rounds_checked += 1
		assert(Aim.duel_result(without_visuals) == Aim.duel_result(with_visuals))
	return rounds_checked

func _initialize() -> void:
	_test_weapon_labels()
	_test_damage_display()
	_test_live_entrypoint_wires_visual_events()
	var generated_checks := _test_generated_events()
	var parity_rounds := _test_visuals_do_not_change_results()
	print("PASS: AIM duel visuals; ", generated_checks, " generated events, ", parity_rounds, " live parity rounds, 3 modes, capped damage, nonlethal legs, clean weapon labels")
	quit(0)
