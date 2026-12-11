extends SceneTree
# Explicitly requested verification only. No career-day loop.
const Compute=preload("res://scripts/match_compute_group.gd")
const Sim=preload("res://scripts/match_simulator.gd")
const Batch=preload("res://scripts/npc_match_batch.gd")
const TL=preload("res://scripts/team_life.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var serial: Array=[]
	var parallel: Array=[]
	var inputs: Array=[]
	for i in range(4):
		var roster: Array=[]
		for j in range(10):
			roster.append({"id":"npc_%04d"%(i*10+j),"name":"QA%d"%(i*10+j),"elo":1250+j*90,"skill":35.0+j*4.0})
		var job:=Batch.job(roster.slice(0,5),roster.slice(5,10),"MIRAGE",72109+i)
		job["lobby"]["pro_tier"]="T2"
		inputs.append(job)
	var frozen:=inputs.duplicate(true)
	for job in inputs:
		var a:=Sim.new()
		var b:=Sim.new()
		a.start_match({},job["map"],job["seed"],job["lobby"])
		b.start_match({},job["map"],job["seed"],job["lobby"])
		serial.append(a)
		parallel.append(b)
	Compute.finish_group(serial,false)
	Compute.finish_group(parallel,true)
	for i in range(serial.size()):
		_assert_engine(serial[i],parallel[i])
	assert(inputs==frozen,"Prepared engines modified frozen inputs")
	var single:=Sim.new()
	var job: Dictionary=inputs[0]
	single.start_match({},job["map"],job["seed"],job["lobby"])
	await Compute.finish_one_cooperative(single,self)
	_assert_engine(serial[0],single)
	# Duplicate engine references must not be sent to multiple threads.
	var same:=Sim.new()
	same.start_match({},job["map"],job["seed"],job["lobby"])
	Compute.finish_group([same,same],true)
	_assert_engine(serial[0],same)
	var first: Array=[]
	var second: Array=[]
	for i in range(5):
		first.append("npc_%04d"%i)
		second.append("npc_%04d"%(i+5))
	var session: Dictionary={"kind":"SCRIM","teams":[{"key":"qa_a","ids":first},{"key":"qa_b","ids":second}]}
	assert(TL._parallel_scrim_ids(session)==first+second)
	for bad in ["you","npc_alt_0000_1",first[0],17]:
		var altered:=session.duplicate(true)
		altered["teams"][1]["ids"][0]=bad
		assert(TL._parallel_scrim_ids(altered).is_empty())
	var altered:=session.duplicate(true)
	altered["teams"][1]["key"]="qa_a"
	assert(TL._parallel_scrim_ids(altered).is_empty())
	altered=session.duplicate(true)
	altered["kind"]="TRAIN"
	assert(TL._parallel_scrim_ids(altered).is_empty())
	print("PASS: prepared parallel maps and cooperative official worker exact full result, RNG, player state, immutable inputs and scrim barriers")
	quit()

func _assert_engine(a: Sim,b: Sim) -> void:
	assert(a.finished and b.finished)
	assert(a.result==b.result and a.players==b.players and a.rng.state==b.rng.state)
