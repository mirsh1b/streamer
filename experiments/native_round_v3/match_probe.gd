extends SceneTree

const Sim = preload("res://scripts/match_simulator.gd")
const RoundSim = preload("res://tests/native_round_engine.gd")
const Data = preload("res://scripts/game_data.gd")
const Meta = preload("res://scripts/cs_meta.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")
const Special = preload("res://scripts/special_npc.gd")
const MAPS = ["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"]
const COUNT := 180
var jobs: Array = []
var reference_hashes: Array = []
var worker_results: Array = []

func _initialize() -> void:
	call_deferred("_run")

func make_jobs() -> void:
	for k in range(COUNT):
		var profiles: Array = []
		for i in range(10):
			profiles.append({"id":"npc_%04d" % (400+k%80*10+i),"name":"QA_%d"%i,"elo":650+(k%7)*300+(i%5)*60,"skill":30.0+(k%7)*8+i,"matches":100,"role":Sim.ROLES[i%5],"role_skill":42.0+i*4,"condition":{"form":float(k%21+40),"fatigue":float(i*3),"confidence":55.0}})
		if k%4==0:
			profiles[0]["id"]="you"
		elif k%4==3:
			profiles[0]["id"]=Special.ID
			profiles[0]["name"]=Special.NAME
			profiles[0]["development"]={"arthas_arc_elapsed":750}
		var job := Batch.job(profiles.slice(0,5),profiles.slice(5,10),MAPS[k%MAPS.size()],10000+k)
		var lobby: Dictionary=job["lobby"]
		lobby["round_balance_model"]=1+floori(float(k)/3.0)%3
		lobby["overtime_rules_version"]=1+k%3
		if k%4==1: lobby["pro_tier"]=["T1","T2","T3"][k%3]
		if k%3==0: Meta.freeze(lobby,120+k)
		if k%4==3:
			lobby["ranked_grief_v1"]=true
			lobby["grief_day"]=751
			for p in lobby["ours"]+lobby["theirs"]: p["grief_protected"]=p["id"]==Special.ID
		if k%3==1:
			Chemistry.freeze({},lobby,1)
			for side in range(2):
				for a in range(side*5,side*5+5):
					for b in range(a+1,side*5+5):
						var value:=float(25+(a*7+b*11+k)%61)
						lobby["chemistry"]["scores"][a*10+b]=value
						lobby["chemistry"]["scores"][b*10+a]=value
		jobs.append(job)

func simulate(job: Dictionary, mode: int, detailed: bool = true) -> Dictionary:
	var sim = RoundSim.new() if mode==4 else Sim.new()
	sim.round_terms_enabled=mode!=0
	var career:=Data.fresh_career()
	career["day"]=int(job["seed"])%73+1
	sim.start_match(career,str(job["map"]),int(job["seed"]),job["lobby"])
	while not sim.finished:
		if int(job["seed"])%4==0:
			var n: int=sim.result["rounds"].size()
			sim.play_round(["BALANCED","FAST","DEFAULT"][n%3],["AUTO","SAVE","FORCE"][n%3])
		else:
			sim.play_round()
	return {"result":sim.result,"rng":sim.rng.state,"players":sim.players,"pair_opportunities":sim.pair_opportunities,"pair_trades":sim.pair_trades,"pair_assists":sim.pair_assists} if detailed else sim.result

func digest(result: Dictionary) -> String:
	return JSON.stringify(result).sha256_text()

func run_worker(i: int) -> void:
	worker_results[i]=digest(simulate(jobs[i],4))

func check_native_batches() -> void:
	var input := PackedFloat64Array()
	var ids := PackedInt64Array()
	var keep: Array = []
	var states: Array[int] = []
	var reference: Array = []
	var endings: Array[int] = []
	for k in range(24):
		var sim:=RoundSim.new()
		var job: Dictionary=jobs[k]
		sim.start_match({},str(job["map"]),int(job["seed"]),job["lobby"])
		for i in range(10): sim._buy(i,"PISTOL",true,i<5)
		var record:=sim._native_round_input(k%2,"BALANCED","FAST",false)
		input.append_array(record)
		ids.append(sim.rng.get_instance_id())
		keep.append(sim)
		states.append(sim.rng.state)
		reference.append(NativeMatchKernel.combat_round(record,ids[-1]))
		assert(not reference[-1].is_empty())
		endings.append(sim.rng.state)
	for workers in [0,1,2,3,5,12,32,64,128]:
		for i in range(keep.size()): keep[i].rng.state=states[i]
		var out:=NativeMatchKernel.combat_batch(input,ids,workers)
		assert(not out.is_empty() and out[0]==keep.size())
		var cursor:=1
		for i in range(keep.size()):
			var count:=out[cursor]
			cursor+=1
			assert(out.slice(cursor,cursor+count)==reference[i])
			assert(keep[i].rng.state==endings[i])
			cursor+=count
		assert(cursor==out.size())
		print("PASS native round batch rooms=24 workers=",workers)
	for i in range(keep.size()): keep[i].rng.state=states[i]
	var duplicate:=ids.duplicate()
	duplicate[1]=duplicate[0]
	assert(NativeMatchKernel.combat_batch(input,duplicate,3).is_empty())
	for bad in [NAN, INF, -INF]:
		for position in [0, 3, 4, 17, input.size()-1]:
			var malformed:=input.duplicate()
			malformed[position]=bad
			assert(NativeMatchKernel.combat_batch(malformed,ids,0).is_empty())
	assert(NativeMatchKernel.combat_batch(input,ids,-1).is_empty())
	assert(NativeMatchKernel.combat_batch(input,ids,129).is_empty())
	for i in range(keep.size()): assert(keep[i].rng.state==states[i])
	assert(NativeMatchKernel.buy_batch(PackedInt32Array()).is_empty())
	assert(NativeMatchKernel.settle_numbers(PackedFloat64Array()).is_empty())
	print("PASS native batch invalid input preserves all RNG states")

func _run() -> void:
	var weights:=PackedFloat64Array([1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0])
	var powers:=PackedFloat64Array([50.0,50.0,50.0,50.0,50.0,50.0,50.0,50.0,50.0,50.0])
	var a:=PackedInt32Array([0,1,2,3,4])
	var b:=PackedInt32Array([5,6,7,8,9])
	for version in [1,2]:
		assert(NativeMatchKernel.duel_packed(a,b,weights,powers,0.0,0.0,0.499,version)==(5<<4))
		assert(NativeMatchKernel.duel_packed(a,b,weights,powers,1.0,1.0,0.5,version)==(4|(9<<4)|(9<<8)))
		assert(NativeMatchKernel.duel_packed(PackedInt32Array(),b,weights,powers,0.0,0.0,0.0,version)==-1)
		assert(NativeMatchKernel.duel_packed(PackedInt32Array([5]),b,weights,powers,0.0,0.0,0.0,version)==-1)
		assert(NativeMatchKernel.duel_packed(PackedInt32Array([0,0]),b,weights,powers,0.0,0.0,0.0,version)==-1)
		assert(NativeMatchKernel.duel_packed(a,b,PackedFloat64Array(),powers,0.0,0.0,0.0,version)==-1)
	assert(NativeMatchKernel.duel_packed(a,b,weights,powers,0.0,0.0,0.0,99)==-1)
	assert(is_nan(NativeMatchKernel.round_power(PackedFloat64Array(),0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0)))
	make_jobs()
	check_native_batches()
	var frozen:=jobs.duplicate(true)
	var rounds:=0
	var overtime:=0
	var mr15:=0
	var grief:=0
	# Full structured equality: not just aggregate scores, also internal engine state.
	for job in jobs:
		var old:=simulate(job,0)
		var gd:=simulate(job,1)
		var cpp:=simulate(job,4)
		assert(old==gd and gd==cpp,"Match diverged: %d"%job["seed"])
		assert(old["rng"]==cpp["rng"])
		rounds+=gd["result"]["rounds"].size()
		if gd["result"]["rounds"].size()>(30 if int(job["lobby"]["overtime_rules_version"])==3 else 24): overtime+=1
		if int(job["lobby"]["overtime_rules_version"])==3: mr15+=1
		for round in gd["result"]["rounds"]:
			for event in round["events"]:
				if event["type"]=="grief": grief+=1
		reference_hashes.append(digest(gd))
	assert(jobs==frozen)
	assert(mr15==60 and overtime>0 and grief>0)
	print("PARITY matches=",COUNT," rounds=",rounds," overtime=",overtime," MR15=",mr15," grief_events=",grief)
	for run in range(3):
		for mode in [1,4] if run%2==0 else [4,1]:
			var start:=Time.get_ticks_usec()
			var check:=0
			for job in jobs:
				var result:=simulate(job,mode,false)
				check+=result["rounds"].size()
			print("MATCH_BENCH mode=",mode," run=",run," us=",Time.get_ticks_usec()-start," rounds=",check)
			assert(check==rounds)
	worker_results.resize(COUNT)
	for threads in [1,3,5]:
		var task:=WorkerThreadPool.add_group_task(run_worker,COUNT,threads,true,"native parity")
		WorkerThreadPool.wait_for_group_task_completion(task)
		assert(worker_results==reference_hashes,"Threaded native match differs")
		print("PASS worker parity threads=",threads)
	assert(jobs==frozen)
	print("PASS: exact full results, RNG state, players and pair ledgers; 1-, 3- and 5-worker replay identical")
	quit()
