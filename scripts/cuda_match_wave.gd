extends RefCounted
# Optional source-tree experiment. No generated resource in standard builds.
# Every engine owns a frozen lobby; no career object is shared with GPU work.
const Cuda = preload("res://scripts/cuda_hybrid.gd")
const Scheduler = preload("res://scripts/compute_scheduler.gd")
const SOURCE := "res://scripts/match_simulator.gd"
const WAVE := "res://generated/cuda_runtime/match_simulator_wave.gd"
const MANIFEST := "res://generated/cuda_runtime/wave_manifest.json"
const MAX_WAVE := 64

static func available_script() -> Script:
	if Cuda.mode==0 or OS.get_environment("NR_CUDA_WAVES")!="1" or not Cuda.available(Cuda.FACEIT): return null
	if not FileAccess.file_exists(SOURCE) or not FileAccess.file_exists(WAVE) or not FileAccess.file_exists(MANIFEST): return null
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary: return null
	if manifest.get("source_sha256","")!=FileAccess.get_sha256(SOURCE) or manifest.get("wave_sha256","")!=FileAccess.get_sha256(WAVE): return null
	var engine:=load(WAVE) as Script
	return engine if engine!=null and engine.can_instantiate() else null

# One session owns all private engines in a wave. Both drivers reuse these
# stages; the generation driver runs on its registered non-UI coordinator.
class WaveSession:
	const Cuda = preload("res://scripts/cuda_hybrid.gd")
	var engine: Script
	var jobs: Array
	var offset: int
	var count: int
	var lock:=Mutex.new()
	var sims: Array=[]
	var active: Array[int]=[]
	var prepared: Array=[]
	var candidates: Array=[]
	var packets: Array=[]
	var slots: Array[int]=[]
	var completed: Array=[]
	var observations: Array=[]

	func _init(script: Script,source_jobs: Array,start: int,size: int) -> void:
		engine=script
		jobs=source_jobs
		offset=start
		count=size
		sims.resize(count)

	func init_job(i: int) -> void:
		var item: Dictionary=jobs[offset+i]
		var sim=engine.new()
		sim.start_match({},str(item["map"]),int(item["seed"]),item["lobby"])
		if not Cuda.npc_only(sim.result.get("scoreboard",[])): return
		lock.lock()
		sims[i]=sim
		lock.unlock()

	func begin_round() -> bool:
		active.clear()
		for i in range(count):
			if sims[i]!=null and not sims[i].finished: active.append(i)
		if active.is_empty(): return false
		prepared=[]
		prepared.resize(active.size())
		candidates=[]
		candidates.resize(active.size())
		packets.clear()
		slots.clear()
		completed=[]
		completed.resize(active.size())
		observations.clear()
		return true

	func prepare_job(i: int) -> void:
		var data: Dictionary=sims[active[i]].prepare_cuda_round()
		lock.lock()
		prepared[i]=data
		lock.unlock()

	func gather() -> void:
		for i in range(active.size()):
			candidates[i]={}
			if not prepared[i] is Dictionary or prepared[i].is_empty():
				sims[active[i]]=null
				continue
			var input: PackedFloat64Array=prepared[i]["input"]
			if input.size()==934:
				packets.append(prepared[i])
				slots.append(i)

	func dispatch(_i: int=0) -> void:
		if Cuda.mode!=2 or packets.is_empty(): return
		var returned:=Cuda.offer_wave(Cuda.FACEIT,packets)
		if returned.size()==slots.size():
			for i in range(slots.size()): candidates[slots[i]]=returned[i]

	func finish_job(i: int) -> void:
		var sim=sims[active[i]]
		if sim==null: return
		var output: Dictionary=sim.complete_cuda_round(candidates[i])
		lock.lock()
		completed[i]=output
		lock.unlock()

	func collect() -> void:
		for i in range(active.size()):
			if not completed[i] is Dictionary or completed[i].is_empty():
				sims[active[i]]=null
				continue
			var observation: Dictionary=completed[i].get("observation",{})
			if not observation.is_empty(): observations.append(observation)

	func observe(_i: int=0) -> void:
		if not observations.is_empty(): Cuda.observe_wave(Cuda.FACEIT,observations)

	func publish(store: Callable) -> void:
		for i in range(count):
			if sims[i]!=null and sims[i].finished: store.call(offset+i,sims[i].result)
		sims.clear()

static func run(jobs: Array,workers: int,tree: SceneTree,store: Callable) -> bool:
	var engine:=available_script()
	if engine==null or tree==null or OS.get_thread_caller_id()!=OS.get_main_thread_id(): return false
	for offset in range(0,jobs.size(),MAX_WAVE):
		# Stop starting expensive split rounds after a quarantine. The caller
		# retries only unpublished matches through the original CPU engine.
		if not Cuda.available(Cuda.FACEIT): break
		var wave:=WaveSession.new(engine,jobs,offset,mini(MAX_WAVE,jobs.size()-offset))
		await Scheduler.run_cooperative(wave.init_job,wave.count,workers,tree,Scheduler.WORLD,"CUDA match initialization")
		while wave.begin_round():
			await Scheduler.run_cooperative(wave.prepare_job,wave.active.size(),workers,tree,Scheduler.WORLD,"CUDA round preparation")
			wave.gather()
			if Cuda.mode==2 and not wave.packets.is_empty():
				await Scheduler.run_cooperative(wave.dispatch,1,1,tree,Scheduler.WORLD,"CUDA combat wave")
			await Scheduler.run_cooperative(wave.finish_job,wave.active.size(),workers,tree,Scheduler.WORLD,"CUDA round settlement")
			wave.collect()
			if not wave.observations.is_empty():
				await Scheduler.run_cooperative(wave.observe,1,1,tree,Scheduler.WORLD,"CUDA reference wave")
		wave.publish(store)
	return true

static func run_sync(jobs: Array,workers: int,store: Callable) -> bool:
	if OS.get_thread_caller_id()==OS.get_main_thread_id() or not Scheduler.can_dispatch() or not Scheduler.generation_coordinator(): return false
	var engine:=available_script()
	if engine==null: return false
	for offset in range(0,jobs.size(),MAX_WAVE):
		# Stop starting expensive split rounds after a quarantine. The caller
		# retries only unpublished matches through the original CPU engine.
		if not Cuda.available(Cuda.FACEIT): break
		var wave:=WaveSession.new(engine,jobs,offset,mini(MAX_WAVE,jobs.size()-offset))
		Scheduler.run_sync(wave.init_job,wave.count,workers,Scheduler.GENERATION,"CUDA match initialization")
		while wave.begin_round():
			Scheduler.run_sync(wave.prepare_job,wave.active.size(),workers,Scheduler.GENERATION,"CUDA round preparation")
			wave.gather()
			wave.dispatch()
			Scheduler.run_sync(wave.finish_job,wave.active.size(),workers,Scheduler.GENERATION,"CUDA round settlement")
			wave.collect()
			wave.observe()
		wave.publish(store)
	return true
