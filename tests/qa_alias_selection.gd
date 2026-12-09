extends SceneTree
const P = preload("res://scripts/world_prehistory.gd")
func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var base: Array = []
	for i in range(1030):
		base.append({"elo":rng.randi_range(40,400)*10,"id":"npc_%04d"%i})
	var old_us := 0
	var new_us := 0
	var cases := 0
	for wave in range(30):
		var old := base.duplicate()
		var next := base.duplicate()
		for alias in range(24):
			var target := rng.randi_range(400,4000)
			var at := Time.get_ticks_usec()
			old.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
				var da := absi(int(a["elo"])-target)
				var db := absi(int(b["elo"])-target)
				return da<db if da!=db else str(a["id"])<str(b["id"]))
			var expected := old.slice(0,9)
			for i in range(9):
				old.pop_front()
			old_us += Time.get_ticks_usec()-at
			at = Time.get_ticks_usec()
			var actual := P.nearest_nine(next,target)
			for p in actual:
				next.erase(p)
			new_us += Time.get_ticks_usec()-at
			assert(expected==actual)
			cases += 1
	assert(P.nearest_nine([],1200).is_empty())
	print("PASS: ",cases," identical groups; full sort ms=",float(old_us)/1000.0,"; partial selection ms=",float(new_us)/1000.0)
	quit()
