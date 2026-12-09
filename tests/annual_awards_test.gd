extends SceneTree

const A = preload("res://scripts/annual_awards.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Cups = preload("res://scripts/tournaments.gd")

func _event(c: Dictionary, day: int, edition: int, tier: String = "T1") -> Dictionary:
	var e := {"tier": tier, "name": "Test Cup", "edition": edition, "start": day - 3, "teams": ["AAA", "BBB"], "champion": "AAA", "runner_up": "BBB", "finished": true, "matches": []}
	var ours: Array = []
	var theirs: Array = []
	var board: Array = []
	for i in range(10):
		var id := "you" if i == 0 else "test_%02d" % i
		var p := {"id": id, "name": id, "development": {"age": 19 if i == 0 else 24}}
		if i < 5:
			ours.append(p)
		else:
			theirs.append(p)
		board.append({"id": id, "team": 0 if i < 5 else 1, "rating": 1.45 if i == 0 else 1.0})
	for i in range(4):
		A.track_map(e, board, ours, theirs, "AAA", "BBB", true, i >= 2)
		e["matches"].append({"maps": [{"map": "MIRAGE"}]})
	assert(A.complete_event(c, e, day))
	assert(e["mvp"]["id"] == "you")
	assert(not A.complete_event(c, e, day))
	return e

func _initialize() -> void:
	var c := Data.fresh_career()
	assert(A.year_at(1) == 2026)
	assert(A.year_at(361) == 2026 and A.year_at(362) == 2027)
	_event(c, 10, 1)
	assert(A.standings(c, 2026).is_empty())
	_event(c, 24, 2)
	_event(c, 38, 3)
	var ranked := A.standings(c, 2026)
	assert(ranked.size() == 10 and ranked[0]["id"] == "you" and int(ranked[0]["maps"]) == 12)
	assert(A.honors(c, "you")["mvps"] == 3)
	A.close_before(c, 361)
	assert(A.state(c)["years"].is_empty())
	A.close_before(c, 362)
	assert(A.state(c)["years"]["2026"]["top"][0]["id"] == "you")
	assert(A.state(c)["years"]["2026"]["young"]["id"] == "you")
	assert(A.state(c)["years"]["2026"]["team"] == "AAA")
	assert(A.honors(c, "you")["number_one"] == 1)
	A.close_before(c, 362)
	assert(A.honors(c, "you")["number_one"] == 1)
	_event(c, 380, 4)
	_event(c, 394, 5)
	_event(c, 408, 6)
	A.close_before(c, 727)
	assert(A.honors(c, "you")["number_one"] == 2)
	assert(A.state(c)["hall"]["you"]["year"] == 2027)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	A.close_before(restored, 727)
	assert(A.honors(restored, "you")["mvps"] == 6 and A.honors(restored, "you")["number_one"] == 2)
	assert(A.state(restored)["hall"]["you"]["year"] == 2027)
	var legacy := Data.fresh_career()
	assert(not A.complete_event(legacy, {"tier":"T1", "edition": 1, "start": 1, "finished": true, "matches": [{"maps": [{}]}]}, 4))
	assert(A.honors(legacy, "you").is_empty())
	# End-to-end: NPC-only real cup scheduler provides ten actual identities
	# per simulated map and an MVP for every completed division.
	var world := Data.fresh_career()
	World.ensure_world(world)
	Cups.state(world)
	world["day"] = 6
	Cups.advance(world)
	var medals := A.events(world, 2026)
	assert(medals.size() == 3)
	for e in Cups.state(world)["archive"]:
		assert(e.has("mvp") and not World.profile(world, str(e["mvp"]["id"])).is_empty())
	Cups.advance(world)
	assert(A.events(world, 2026).size() == 3)
	print("PASS: official cup ledger, MVP, minimum sample, annual archive, youth and club awards, duplicate guards, Hall of Fame, legacy saves and NPC cup integration.")
	quit()
