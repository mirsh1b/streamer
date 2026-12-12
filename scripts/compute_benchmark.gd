extends RefCounted
# Local, read-only production-kernel benchmark. No live career, game world or
# fake CUDA timing. Both processes replay the same deterministic private inputs.
const Cuda = preload("res://scripts/cuda_hybrid.gd")
const Scheduler = preload("res://scripts/compute_scheduler.gd")
const NATIVE := &"NRNativeRoundV1"
const FACEIT_BATCH := 256
const DM_BATCH := 64
var batch_size := FACEIT_BATCH
const WARM_US := 2000000
const SAMPLE_US := 12000000
var fixtures: Array = []
var references: Array = []
var output: Array = []
var guard := Mutex.new()
var kind := 0
var mode := "cpu"
var report_path := ""
var workers := 1
var last_report_at := 0
var reference_digest := ""
var sequence := 0

func fixture(i:int,r:RandomNumberGenerator) -> PackedFloat64Array:
	var model:=4
	var d:=PackedFloat64Array([model,i%2,i%3,(i+1)%3,int(i%41==0 and model<4),i%2,r.randf_range(0.05,1),r.randf_range(0.05,1),r.randf_range(-4,4),r.randf_range(-4,4),i%2,int(i%3!=0)])
	for j in range(100): d.append(r.randf_range(0.75,1.25))
	d.append(r.randf()); d.append(r.randf())
	for j in range(10):
		var p:=PackedFloat64Array([r.randi_range(0,3),r.randi_range(0,1),r.randi_range(0,1),r.randi_range(0,7),r.randf_range(-8,8),r.randf_range(-42,42),r.randf_range(-30,20),r.randf_range(0,12),r.randf_range(10,99),r.randf_range(0.6,1.3),r.randf_range(0.15,0.65),int(j%5==3),r.randf(),r.randf_range(0.65,1.25),r.randf_range(0.65,1.7),r.randf(),r.randf(),r.randf(),r.randf_range(0.8,1.2),r.randf_range(0.1,1),r.randf_range(-15,65),r.randf_range(0,200)])
		for phase in range(3):
			for k in range(20):
				p.append(r.randf_range(10,120) if k==0 else (r.randf_range(0.8,1.2) if k==16 or k==19 else r.randf_range(-3,6)))
		d.append_array(p)
	assert(d.size()==934)
	return d

func dm_fixture(i: int,r: RandomNumberGenerator) -> PackedFloat64Array:
	var n := 20
	var input := PackedFloat64Array([n,500+i%4*100,0.0,1.0])
	var total := 0.0
	for j in range(n):
		var weight := r.randf_range(0.35,1.75)
		total+=weight
		input.append_array(PackedFloat64Array([total,weight,r.randf_range(25,92),j%7,r.randf_range(0.03,0.25),int(j%3==0),0,0]))
	input[2]=total
	return input

func cpu(job: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.state=int(job["state"])
	var method := &"combat_checked" if kind==0 else &"dm_slice_v1"
	var started := Time.get_ticks_usec()
	var trace: Variant=ClassDB.class_call_static(NATIVE,method,job["input"],rng)
	var us := maxi(1,Time.get_ticks_usec()-started)
	return {"input":job["input"],"state":job["state"],"trace":trace,"next":rng.state,"cpu_us":us}

func cpu_slot(i: int) -> void:
	var result := cpu(fixtures[i])
	guard.lock()
	output[i]=result
	guard.unlock()

func prepare(k: int) -> bool:
	kind=k
	batch_size=FACEIT_BATCH if k==0 else DM_BATCH
	fixtures.clear()
	references.clear()
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	var gen := RandomNumberGenerator.new()
	gen.seed=44313+k
	var rng := RandomNumberGenerator.new()
	for i in range(batch_size):
		rng.seed=8832+i+k*1000
		var data := fixture(i,gen) if k==0 else dm_fixture(i,gen)
		var job := {"input":data,"state":rng.state}
		var expected := cpu(job)
		if not expected["trace"] is PackedFloat64Array or expected["trace"].is_empty(): return false
		fixtures.append(job)
		references.append(expected)
		digest.update(var_to_bytes([expected["trace"],int(expected["next"])]))
	reference_digest=digest.finish().hex_encode()
	return true

func wave(hybrid: bool) -> Dictionary:
	var start := Time.get_ticks_usec()
	var candidates: Array=[]
	if hybrid:
		var capacity := Cuda.wave_capacity(kind)
		for offset in range(0,batch_size,capacity):
			candidates.append_array(Cuda.offer_wave(kind,fixtures.slice(offset,mini(offset+capacity,batch_size))))
	output=[]
	output.resize(batch_size)
	var missing: Array[int]=[]
	var accepted:=0
	var mismatch:=0
	for i in range(batch_size):
		var candidate: Dictionary=candidates[i] if candidates.size()==batch_size else {}
		if candidate.is_empty():
			missing.append(i)
		else:
			accepted+=1
			if candidate["trace"]!=references[i]["trace"] or int(candidate["state"])!=int(references[i]["next"]):
				mismatch+=1
				Cuda.reject(kind)
	var groups := mini(missing.size(),workers)
	if groups>0:
		var chunk := ceili(float(missing.size())/float(groups))
		var task := func(group: int):
			for index in range(group*chunk,mini((group+1)*chunk,missing.size())): cpu_slot(missing[index])
		Scheduler.run_sync(task,groups,groups,Scheduler.WORLD,"FTL benchmark")
	var observe: Array=[]
	for i in missing:
		var result: Dictionary=output[i] if output[i] is Dictionary else {}
		if result.is_empty() or result["trace"]!=references[i]["trace"] or result["next"]!=references[i]["next"]:
			mismatch+=1
		elif hybrid:
			observe.append(result)
	if hybrid and observe.size()==batch_size:
		var capacity := Cuda.wave_capacity(kind)
		for offset in range(0,batch_size,capacity):
			Cuda.observe_wave(kind,observe.slice(offset,mini(offset+capacity,batch_size)))
	return {"us":maxi(1,Time.get_ticks_usec()-start),"accepted":accepted,"mismatch":mismatch}

func publish(data: Dictionary) -> void:
	sequence+=1
	data["protocol"]=1
	data["mode"]=mode
	data["sequence"]=sequence
	var temporary := report_path+".tmp"
	var file:=FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:
		push_error("Benchmark report cannot be opened: "+temporary)
		return
	file.store_string(JSON.stringify(data))
	file.flush()
	file.close()
	# Keep a second atomic destination if Windows has the current file open.
	for attempt in range(5):
		if DirAccess.rename_absolute(temporary,report_path)==OK: return
		if DirAccess.rename_absolute(temporary,report_path+".next.json")==OK: return
		OS.delay_msec(10)
	push_error("Benchmark report cannot be replaced: "+report_path)

func sample(k: int,hybrid: bool,completed: Dictionary) -> Dictionary:
	var phase := "faceit" if k==0 else "dm"
	publish({"state":"running","phase":phase,"step":"reference","progress":float(k)*0.5,"jobs":0,"results":completed})
	if not prepare(k): return {"error":"Native kernel rejected the "+phase+" reference fixtures"}
	var warm_start := Time.get_ticks_usec()
	publish({"state":"running","phase":phase,"step":"warmup","progress":float(k)*0.5,"jobs":0,"results":completed})
	while Time.get_ticks_usec()-warm_start<WARM_US:
		var warm := wave(hybrid)
		if int(warm["mismatch"])>0: return {"error":"Trace or RNG mismatch during warmup"}
		var now := Time.get_ticks_usec()
		if now-last_report_at>=350000:
			last_report_at=now
			publish({"state":"running","phase":phase,"step":"warmup","progress":clampf((float(k)*(WARM_US+SAMPLE_US)+now-warm_start)/(2.0*(WARM_US+SAMPLE_US)),0.0,1.0),"jobs":0,"results":completed})
	publish({"state":"running","phase":phase,"step":"sample","progress":(float(k)*(WARM_US+SAMPLE_US)+WARM_US)/(2.0*(WARM_US+SAMPLE_US)),"jobs":0,"results":completed})
	var started:=Time.get_ticks_usec()
	var jobs:=0
	var gpu_jobs:=0
	var mismatch:=0
	var latencies: Array[int]=[]
	var duration:=0
	var events_per_wave:=0
	if k==1:
		for job in fixtures: events_per_wave+=int(job["input"][1])
	var events:=0
	while duration<SAMPLE_US:
		var result:=wave(hybrid)
		jobs+=batch_size
		events+=events_per_wave
		gpu_jobs+=int(result["accepted"])
		mismatch+=int(result["mismatch"])
		if latencies.size()<4096: latencies.append(int(result["us"]))
		var now:=Time.get_ticks_usec()
		duration=now-started
		if mismatch>0: return {"error":"Trace or RNG mismatch during measurement"}
		if now-last_report_at>=350000:
			last_report_at=now
			publish({"state":"running","phase":phase,"step":"sample","progress":clampf((float(k)*(WARM_US+SAMPLE_US)+WARM_US+duration)/(2.0*(WARM_US+SAMPLE_US)),0.0,1.0),"jobs":jobs,"gpu_jobs":gpu_jobs,"results":completed})
	latencies.sort()
	var metrics:=Cuda.metrics() if hybrid else {}
	var counters: Dictionary=metrics.get("faceit" if k==0 else "dm",{})
	return {"reference_sha256":reference_digest,"batch_size":batch_size,"cuda_wave_capacity":Cuda.wave_capacity(kind) if hybrid else 0,"jobs":jobs,"seconds":duration/1000000.0,"per_second":jobs*1000000.0/maxi(1,duration),"events_per_second":events*1000000.0/maxi(1,duration),"gpu_jobs":gpu_jobs,"gpu_share":float(gpu_jobs)/maxi(1,jobs),"p95_ms":latencies[mini(latencies.size()-1,floori(latencies.size()*0.95))]/1000.0,"mismatch":mismatch+int(counters.get("mismatch",0)),"shadow_matched":int(counters.get("matched",0)),"quarantined":bool(counters.get("quarantined",0))}

func run(request: String,path: String) -> int:
	mode=request
	report_path=path
	workers=Scheduler.capacity()
	publish({"state":"running","step":"startup","progress":0.0,"jobs":0})
	if not ClassDB.class_exists(NATIVE) or not ClassDB.class_has_method(NATIVE,&"combat_checked") or not ClassDB.class_has_method(NATIVE,&"dm_slice_v1"):
		publish({"state":"error","error":"Native CPU kernels unavailable"})
		return 2
	if mode=="cuda" and Cuda.mode!=2:
		publish({"state":"unavailable","error":"CUDA runtime did not activate"})
		return 3
	var hybrid:=mode=="cuda"
	Scheduler.register_coordinator()
	var results: Dictionary={}
	for k in range(2):
		var result:=sample(k,hybrid,results)
		if result.has("error"):
			Scheduler.unregister_coordinator()
			publish({"state":"error","error":result["error"],"results":results})
			return 4
		results["faceit" if k==0 else "dm"]=result
	Scheduler.unregister_coordinator()
	publish({"state":"done","progress":1.0,"results":results,"workers":workers,"cpu":OS.get_processor_name(),"metrics":Cuda.metrics() if hybrid else {}})
	return 0
