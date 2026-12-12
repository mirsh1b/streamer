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
	if Cuda.mode==0 or OS.get_environment("NR_CUDA_WAVES")!="1": return null
	if not FileAccess.file_exists(SOURCE) or not FileAccess.file_exists(WAVE) or not FileAccess.file_exists(MANIFEST): return null
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary: return null
	if manifest.get("source_sha256","")!=FileAccess.get_sha256(SOURCE) or manifest.get("wave_sha256","")!=FileAccess.get_sha256(WAVE): return null
	var engine:=load(WAVE) as Script
	return engine if engine!=null and engine.can_instantiate() else null

static func run(jobs: Array,workers: int,tree: SceneTree) -> Array:
	var engine:=available_script()
	if engine==null or tree==null or OS.get_thread_caller_id()!=OS.get_main_thread_id(): return []
	var results: Array=[]
	results.resize(jobs.size())
	var lock:=Mutex.new()
	for offset in range(0,jobs.size(),MAX_WAVE):
		var count:=mini(MAX_WAVE,jobs.size()-offset)
		var sims: Array=[]
		sims.resize(count)
		var init_job:=func(i: int):
			var item: Dictionary=jobs[offset+i]
			var sim=engine.new()
			sim.start_match({},str(item["map"]),int(item["seed"]),item["lobby"])
			if not Cuda.npc_only(sim.result.get("scoreboard",[])): return
			lock.lock()
			sims[i]=sim
			lock.unlock()
		await Scheduler.run_cooperative(init_job,count,workers,tree,Scheduler.WORLD,"CUDA match initialization")
		while true:
			var active: Array[int]=[]
			for i in range(count):
				if sims[i]!=null and not sims[i].finished: active.append(i)
			if active.is_empty(): break
			var prepared: Array=[]
			prepared.resize(active.size())
			var prep_job:=func(i: int):
				var data: Dictionary=sims[active[i]].prepare_cuda_round()
				lock.lock()
				prepared[i]=data
				lock.unlock()
			await Scheduler.run_cooperative(prep_job,active.size(),workers,tree,Scheduler.WORLD,"CUDA round preparation")
			var packets: Array=[]
			var slots: Array[int]=[]
			var candidates: Array=[]
			candidates.resize(active.size())
			for i in range(active.size()):
				candidates[i]={}
				if not prepared[i] is Dictionary or prepared[i].is_empty():
					sims[active[i]]=null
					continue
				var input: PackedFloat64Array=prepared[i]["input"]
				if input.size()==934:
					packets.append(prepared[i])
					slots.append(i)
			if Cuda.mode==2 and not packets.is_empty():
				var box: Array=[[]]
				var dispatch:=func(_i: int): box[0]=Cuda.offer_wave(Cuda.FACEIT,packets)
				await Scheduler.run_cooperative(dispatch,1,1,tree,Scheduler.WORLD,"CUDA combat wave")
				var returned: Array=box[0]
				if returned.size()==slots.size():
					for i in range(slots.size()): candidates[slots[i]]=returned[i]
			var completed: Array=[]
			completed.resize(active.size())
			var finish_job:=func(i: int):
				var sim=sims[active[i]]
				if sim==null: return
				var output: Dictionary=sim.complete_cuda_round(candidates[i])
				lock.lock()
				completed[i]=output
				lock.unlock()
			await Scheduler.run_cooperative(finish_job,active.size(),workers,tree,Scheduler.WORLD,"CUDA round settlement")
			var observations: Array=[]
			for i in range(active.size()):
				if not completed[i] is Dictionary or completed[i].is_empty():
					sims[active[i]]=null
					continue
				var observation: Dictionary=completed[i].get("observation",{})
				if not observation.is_empty(): observations.append(observation)
			if not observations.is_empty():
				var observe:=func(_i: int): Cuda.observe_wave(Cuda.FACEIT,observations)
				await Scheduler.run_cooperative(observe,1,1,tree,Scheduler.WORLD,"CUDA reference wave")
		for i in range(count):
			if sims[i]!=null and sims[i].finished: results[offset+i]=sims[i].result
	return results
