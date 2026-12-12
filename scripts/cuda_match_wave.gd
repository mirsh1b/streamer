extends RefCounted
# Optional experimental engine. The export carries verified source as raw text
# because the normal PCK strips .gd sources. Every engine owns a frozen lobby.
const Cuda = preload("res://scripts/cuda_hybrid.gd")
const Scheduler = preload("res://scripts/compute_scheduler.gd")
const SOURCE := "res://scripts/match_simulator.gd"
const WAVE := "res://generated/cuda_runtime/match_simulator_wave.gd"
const PACKED_WAVE := "res://generated/cuda_runtime/match_simulator_wave.txt"
const MANIFEST := "res://generated/cuda_runtime/wave_manifest.json"
const NATIVE_MANIFEST := "res://generated/native_runtime/manifest.json"
const MIN_WAVE := 8
static var _engine: Script
static var _primed := false

# Compile/load once on the main thread before any coordinator can use it.
static func prime() -> void:
	if _primed or Cuda.mode==0 or OS.get_thread_caller_id()!=OS.get_main_thread_id(): return
	if OS.get_environment("NR_CUDA_WAVES")!="1": return
	_primed=true
	if not FileAccess.file_exists(MANIFEST): return
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary: return
	var digest := str(manifest.get("wave_sha256",""))
	var source_digest := str(manifest.get("source_sha256",""))
	if digest.length()!=64 or source_digest.length()!=64: return
	if FileAccess.file_exists(SOURCE) and FileAccess.file_exists(WAVE):
		if source_digest!=FileAccess.get_sha256(SOURCE) or digest!=FileAccess.get_sha256(WAVE): return
		_engine=load(WAVE) as Script
	elif FileAccess.file_exists(PACKED_WAVE) and FileAccess.file_exists(NATIVE_MANIFEST):
		var native: Variant=JSON.parse_string(FileAccess.get_file_as_string(NATIVE_MANIFEST))
		if not native is Dictionary or native.get("wave_sha256","")!=digest or native.get("wave_source_sha256","")!=source_digest: return
		if FileAccess.get_sha256(PACKED_WAVE)!=digest: return
		# Prefer the export-compiled resource; the raw companion provides the
		# verified source and a compatibility fallback for source-only payloads.
		if ResourceLoader.exists(WAVE,"Script"):
			_engine=load(WAVE) as Script
		else:
			var generated := GDScript.new()
			generated.source_code=FileAccess.get_file_as_string(PACKED_WAVE)
			if generated.reload()!=OK: return
			_engine=generated
	if _engine!=null and not _engine.can_instantiate(): _engine=null

static func available_script() -> Script:
	if Cuda.mode==0 or OS.get_environment("NR_CUDA_WAVES")!="1" or not Cuda.available(Cuda.FACEIT): return null
	if OS.get_thread_caller_id()==OS.get_main_thread_id(): prime()
	return _engine

# A bounded rolling window keeps stable slots until their match ends, then
# refills with the next already-independent job. Results retain original indices.
class WaveSession:
	const Cuda = preload("res://scripts/cuda_hybrid.gd")
	var engine: Script
	var jobs: Array
	var count: int
	var next_job := 0
	var lock := Mutex.new()
	var sims: Array=[]
	var job_indices: Array[int]=[]
	var refill_slots: Array[int]=[]
	var active: Array[int]=[]
	var prepared: Array=[]
	var candidates: Array=[]
	var packets: Array=[]
	var slots: Array[int]=[]
	var completed: Array=[]
	var observations: Array=[]

	func _init(script: Script,source_jobs: Array,size: int) -> void:
		engine=script
		jobs=source_jobs
		count=size
		sims.resize(count)
		job_indices.resize(count)
		job_indices.fill(-1)

	func refill() -> int:
		refill_slots.clear()
		for i in range(count):
			if next_job>=jobs.size(): break
			if sims[i]!=null: continue
			job_indices[i]=next_job
			next_job+=1
			refill_slots.append(i)
		return refill_slots.size()

	func init_job(i: int) -> void:
		var slot := refill_slots[i]
		var item: Dictionary=jobs[job_indices[slot]]
		var sim=engine.new()
		sim.start_match({},str(item["map"]),int(item["seed"]),item["lobby"])
		if not Cuda.npc_only(sim.result.get("scoreboard",[])): return
		lock.lock()
		sims[slot]=sim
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

	func dispatch() -> void:
		if Cuda.mode!=2 or packets.size()<8: return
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

	func observe() -> void:
		# Do not train a smaller packet from partial GPU acceptance.
		if observations.size()>=8 and observations.size()==packets.size():
			Cuda.observe_wave(Cuda.FACEIT,observations)

	func publish(store: Callable) -> void:
		for i in range(count):
			if sims[i]!=null and sims[i].finished:
				store.call(job_indices[i],sims[i].result)
				sims[i]=null
				job_indices[i]=-1

# Group contiguous slots per task instead of dispatching one engine operation
# per scheduler ticket. All phases join before the next phase; no career access.
static func _stage(work: Callable,count: int,workers: int,priority: int,title: String) -> void:
	if count<=0: return
	var groups := mini(count,maxi(1,workers))
	var chunk := ceili(float(count)/float(groups))
	var execute := func(group: int):
		for i in range(group*chunk,mini(count,(group+1)*chunk)): work.call(i)
	Scheduler.run_sync(execute,groups,groups,priority,title)

static func _drive(engine: Script,jobs: Array,workers: int,store: Callable,priority: int) -> bool:
	var capacity := mini(Cuda.wave_capacity(Cuda.FACEIT),jobs.size())
	if capacity<MIN_WAVE: return false
	var wave := WaveSession.new(engine,jobs,capacity)
	_stage(wave.init_job,wave.refill(),workers,priority,"CUDA match initialization")
	while wave.begin_round():
		_stage(wave.prepare_job,wave.active.size(),workers,priority,"CUDA round preparation")
		wave.gather()
		# GPU wait stays on the coordinator, never the main thread or pool.
		wave.dispatch()
		_stage(wave.finish_job,wave.active.size(),workers,priority,"CUDA round settlement")
		wave.collect()
		wave.observe()
		wave.publish(store)
		# After pressure/quarantine, finish active private matches on CPU.
		# Never start another split match while the GPU is unavailable.
		if Cuda.available(Cuda.FACEIT):
			_stage(wave.init_job,wave.refill(),workers,priority,"CUDA match refill")
	return true

static func run(jobs: Array,workers: int,tree: SceneTree,store: Callable) -> bool:
	var engine := available_script()
	if engine==null or tree==null or OS.get_thread_caller_id()!=OS.get_main_thread_id(): return false
	var coordinator := Thread.new()
	var drive := func() -> bool:
		Scheduler.register_coordinator()
		var used := _drive(engine,jobs,workers,store,Scheduler.WORLD)
		Scheduler.unregister_coordinator()
		return used
	if coordinator.start(drive)!=OK: return false
	# Wait only once for the whole private batch, rather than at least three
	# rendered frames per round. Existing ordered settlement waits for the join.
	while coordinator.is_alive(): await tree.process_frame
	return bool(coordinator.wait_to_finish())

static func run_sync(jobs: Array,workers: int,store: Callable) -> bool:
	if OS.get_thread_caller_id()==OS.get_main_thread_id() or not Scheduler.can_dispatch() or not Scheduler.generation_coordinator(): return false
	var engine := available_script()
	if engine==null: return false
	return _drive(engine,jobs,workers,store,Scheduler.GENERATION)
