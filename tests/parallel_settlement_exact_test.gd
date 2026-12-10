extends SceneTree

const Live = preload("res://scripts/live_faceit.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Meta = preload("res://scripts/cs_meta.gd")
const Fans = preload("res://scripts/faceit_followers.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var profiles: Array = []
	for i in range(240):
		profiles.append({"id":"npc_%04d"%(400+i),"name":"QA%d"%i,"elo":650+(i%40)*85,"skill":34.0+(i%50)})
	var jobs: Array = []
	for i in range(24):
		var job := Batch.job(profiles.slice(i*10,i*10+5),profiles.slice(i*10+5,i*10+10),["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"][i%5],73000+i)
		var lobby: Dictionary = job["lobby"]
		lobby["overtime_rules_version"] = 1+i%3
		lobby["ranked_grief_v1"] = true
		lobby["grief_day"] = 1+i*30
		lobby["party_groups"] = [[lobby["ours"][0]["id"],lobby["ours"][1]["id"]]]
		Meta.freeze(lobby,1+i*30)
		jobs.append(job)
	var frozen := jobs.duplicate(true)
	var serial: Array = Batch.new().run(jobs,false,true)
	var compact: Array = Batch.new().run(jobs,false,false)
	assert(serial.size()==jobs.size() and compact.size()==jobs.size())
	for limit in [1,2,6,12]:
		var batch := Batch.new()
		batch.worker_limit = limit
		batch.collect_worker_metrics = true
		var detailed: Array = batch.run(jobs,true,true)
		var result: Array = batch.run(jobs,true,false)
		assert(detailed==serial and result==compact and jobs==frozen)
		assert(int(batch.worker_metrics()["peak"])<=limit)
		result[0]["lobby"]["party_groups"][0].append("isolation_probe")
		detailed[0]["lobby"]["party_groups"][0].append("isolation_probe")
		assert(jobs==frozen,"A worker result must never alias the caller's lobby")
	var cooperative := Batch.new()
	cooperative.worker_limit = 2
	var waited: Array = await cooperative.run_cooperative(jobs.slice(0,8),self,true)
	assert(waited==serial.slice(0,8) and jobs==frozen)
	for i in range(jobs.size()):
		assert(compact[i]["round_count"]==serial[i]["rounds"].size())
		assert(compact[i]["round_order"].length()==compact[i]["round_count"])
		assert(compact[i]["scoreboard"]==serial[i]["scoreboard"])
		assert(compact[i]["overtime_rules_version"]==1+i%3)
	var rooms: Array = []
	for i in range(12): rooms.append({"id":str(i)})
	assert(Live._round_group_size(rooms,1)==1)
	assert(Live._round_group_size(rooms.slice(0,7),3)==1)
	assert(Live._round_group_size(rooms,3)==Live.ROUND_GROUP_SIZE)
	rooms[-1]["id"] = rooms[0]["id"]
	assert(Live._round_group_size(rooms,3)==1,"Duplicate room IDs must not run on separate workers")
	for count in [4,7,8,12]:
		_check_rounds(jobs,count)
	_check_ranks()
	print("PASS: exact worker counts, compact output isolation, real round order, duplicate-room guard and post-match rank ties")
	quit()

func _check_rounds(jobs: Array, count: int) -> void:
	var serial: Array = []
	var parallel: Array = []
	for i in range(count):
		var job: Dictionary = jobs[i]
		var a := Live.Simulator.new()
		var b := Live.Simulator.new()
		a.start_match({},job["map"],job["seed"],job["lobby"])
		b.start_match({},job["map"],job["seed"],job["lobby"])
		for j in range(i%5):
			a.play_round()
			b.play_round()
		serial.append(a)
		parallel.append(b)
	var live := Live.new()
	var ticks := 0
	while serial.any(func(sim): return not sim.finished):
		live._play_round_group(serial,1)
		live._play_round_group(parallel,3)
		for i in range(count):
			assert(serial[i].result==parallel[i].result and serial[i].players==parallel[i].players and serial[i].rng.state==parallel[i].rng.state and serial[i].finished==parallel[i].finished)
		ticks+=1
		assert(ticks<500)

func _check_ranks() -> void:
	# Deliberately tie every account across the rank-300 cutoff. Change Elo
	# between results so any stale leaderboard cache would fail this oracle.
	var players: Array = []
	for i in range(350): players.append({"id":"npc_%04d"%i,"elo":2000})
	var c := {"elo":2000,"faceit_players":players,"faceit_accounts":{"npc":{"npc_alt_0299_1":{"id":"npc_alt_0299_1","owner":"npc_0299","elo":2000}}},"npc_generations":{"retired":{"npc_0001":{}}}}
	var ids := ["npc_0000","npc_0001","npc_0297","npc_0298","npc_0299","npc_0300","npc_0301","npc_0349","npc_alt_0299_1","you"]
	for trial in range(30):
		var board: Array = []
		for i in range(ids.size()):
			board.append({"id":ids[i],"rating":1.8 if i<trial%11 else 0.9})
		var expected := {}
		var full := Fans.ranks(c)
		for row in board:
			if float(row["rating"])>=1.30 and full.has(row["id"]): expected[row["id"]]=full[row["id"]]
		assert(Fans.match_ranks(c,{"scoreboard":board,"round_count":24})==expected)
		players[trial]["elo"] = 2000+trial*7
