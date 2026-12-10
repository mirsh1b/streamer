extends SceneTree
const Parties = preload("res://scripts/npc_parties.gd")

# Original exhaustive solver retained as an independent test oracle.
func balance_old(players:Array,members:Array) -> Array:
	var a: Array = []
	var rest: Array = []
	for p in players:
		if str(p["id"]) in members:
			a.append(p)
		else:
			rest.append(p)
	var best: Array = []
	var best_gap := INF
	var total := 0.0
	for p in players:
		total += float(p["elo"])
	for mask in range(1 << rest.size()):
		var ours := a.duplicate()
		var theirs: Array = []
		for i in range(rest.size()):
			if mask & (1 << i):
				ours.append(rest[i])
			else:
				theirs.append(rest[i])
		if ours.size()!=5 or theirs.size()!=5:
			continue
		var sum := 0.0
		for p in ours:
			sum += float(p["elo"])
		var gap := absf(2.0*sum-total)
		if gap < best_gap:
			best_gap = gap
			best = [ours,theirs]
	return best

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=12345678
	var old_us := 0
	var actual_us := 0
	for trial in range(2400):
		var players: Array = []
		var members: Array = []
		for i in range(10):
			var id := "npc_%d"%i
			var elo := float(rng.randi_range(400,4000)) if trial%3==0 else (1500.0 if trial%3==1 else rng.randf_range(400.0,4000.0))
			players.append({"id":id,"elo":elo})
			if i<trial%6: members.append(id)
		var shuffled: Array = []
		while not players.is_empty(): shuffled.append(players.pop_at(rng.randi_range(0,players.size()-1)))
		var before := shuffled.duplicate(true)
		var started := Time.get_ticks_usec()
		var expected := balance_old(shuffled,members)
		old_us+=Time.get_ticks_usec()-started
		started=Time.get_ticks_usec()
		var actual := Parties.balance(shuffled,members)
		actual_us+=Time.get_ticks_usec()-started
		assert(actual==expected,"Exact team order changed in trial %d"%trial)
		assert(shuffled==before,"Team solver mutated the lobby")
	assert(Parties.balance([],[]).is_empty())
	var invalid: Array = []
	var all: Array = []
	for i in range(10):
		invalid.append({"id":str(i),"elo":1000.0})
		all.append(str(i))
	assert(Parties.balance(invalid,all).is_empty())
	assert(Parties.balance(invalid.slice(0,9),[]).is_empty())
	print("PASS exact 2400 party balance cases, ties, fractional Elo, invalid sizes, unchanged input; native=",ClassDB.class_exists(&"NRNativeCoreV1")," oracle_us=",old_us," actual_us=",actual_us)
	quit()
