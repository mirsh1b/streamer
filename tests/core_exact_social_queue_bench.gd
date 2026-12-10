extends SceneTree
const Parties = preload("res://scripts/npc_parties.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Live = preload("res://scripts/live_faceit.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var c: Dictionary
	if args.is_empty() or args[0].is_empty():
		c = Data.fresh_career()
		World.ensure_world(c)
	else:
		c = FileAccess.open(args[0],FileAccess.READ).get_var()
	var players: Array = c["faceit_players"]
	print("POPULATION ",players.size())
	# Dense deterministic test-only cooperation records to exercise valid and
	# stale chemistry, legacy relations, and explicit bonds under load.
	var graph := {}
	for i in range(players.size()):
		var id := str(players[i]["id"])
		var links := {}
		for j in range(1,13):
			var other := str(players[(i+j)%players.size()]["id"])
			links[other]=[12+j,8,j,j*2,50,1,55.0+float(j)]
		graph[id]=links
	c[Chemistry.FIELD]=graph
	c[Chemistry.BALANCE_KEY]=Chemistry.BALANCE_VERSION
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	var t := Time.get_ticks_usec()
	var groups_total := 0
	for day in [1,2,7,30,120,365]:
		for minute in [120,480,1080,1320]:
			var groups := Parties.form(players,day,minute,c)
			groups_total += groups.size()
			digest.update(var_to_str(groups.map(func(g): return Parties.ids(g))).to_utf8_buffer())
	print("PARTIES_US ",Time.get_ticks_usec()-t," GROUPS ",groups_total," HASH ",digest.finish().hex_encode())
	t=Time.get_ticks_usec()
	for day in range(1,29):
		for p in players: Chronicle.observe(p,day,day%7==0)
	print("CHRONICLE_US ",Time.get_ticks_usec()-t," HASH ",var_to_str(players.map(func(p): return p["career_chronicle"])).sha256_text())
	# Between arrival ticks a cooperative refresh must still remove expired,
	# reserved and busy owners. Compare all queue fields with synchronous path.
	var sync: Dictionary = c.duplicate(true)
	var smooth: Dictionary = c.duplicate(true)
	Queue.refresh(sync,1,1080)
	Queue.refresh(smooth,1,1080)
	var same_tick: Array = []
	for i in range(500): same_tick.append(1080+(i%5)*3)
	var busy: Array = [str(players[0]["id"]),str(players[1]["id"])]
	for at in same_tick: Queue.refresh(sync,1,int(at),busy)
	t=Time.get_ticks_usec()
	for at in same_tick: await Queue.refresh(smooth,1,int(at),busy,[],self)
	print("QUEUE_SAME_TICK_US ",Time.get_ticks_usec()-t," HASH ",var_to_str(Queue.state(smooth)).sha256_text())
	if Queue.state(sync)!=Queue.state(smooth):
		push_error("Queue differs from synchronous baseline")
		quit(1)
		return
	# Real LIVE maps on the full career fixture. Keep RNG and all results.
	var live := Live.new()
	var start := Time.get_ticks_usec()
	seed(45678)
	await live.advance(smooth,1080,90,[],self)
	print("LIVE_US ",Time.get_ticks_usec()-start," MAPS ",live.state(smooth)["completed_maps"]," ROUNDS ",live.state(smooth)["completed_rounds"]," HASH ",var_to_str(smooth).sha256_text())
	print("PASS exact social, history, same-tick queue and LIVE benchmark")
	quit()
