extends RefCounted
# Optional experimental bridge. Ordinary CPU payloads expose none of these
# methods and do no CUDA work. Shadow mode never publishes a candidate result.
const NATIVE := &"NRNativeRoundV1"
const ComputeScheduler = preload("res://scripts/compute_scheduler.gd")
const FACEIT := 0
const DM := 1
static var mode := 0
static var faceit_wave_capacity := 64

static func wave_capacity(kind: int) -> int:
	return faceit_wave_capacity if kind==FACEIT else 64

static func initialize() -> void:
	mode=0
	faceit_wave_capacity=64
	if not ClassDB.class_exists(NATIVE): return
	for method in [&"cuda_mode",&"cuda_offer",&"cuda_observe",&"cuda_pressure",&"cuda_metrics",&"cuda_offer_wave",&"cuda_observe_wave",&"cuda_reject",&"cuda_available"]:
		if not ClassDB.class_has_method(NATIVE,method): return
	# Use the actual scheduler, not a duplicate reserve formula that can drift.
	# Generation is the higher CPU ceiling; compare conservatively against it.
	var workers:=ComputeScheduler.capacity(true)
	var value: Variant=ClassDB.class_call_static(NATIVE,&"cuda_mode",PackedFloat64Array([workers]))
	if value is PackedFloat64Array and value.size()==1:
		mode=clampi(int(value[0]),0,2)
	if mode!=0 and ClassDB.class_has_method(NATIVE,&"cuda_wave_capacity"):
		var cap: Variant=ClassDB.class_call_static(NATIVE,&"cuda_wave_capacity",PackedFloat64Array([FACEIT]))
		if cap is PackedFloat64Array and cap.size()==1 and cap[0] in [64.0,128.0,256.0]:
			faceit_wave_capacity=int(cap[0])

static func available(kind: int) -> bool:
	if mode==0: return false
	var value: Variant=ClassDB.class_call_static(NATIVE,&"cuda_available",PackedFloat64Array([kind]))
	return value is PackedFloat64Array and value.size()==1 and value[0]==1.0

static func npc_only(board: Array) -> bool:
	if board.size()!=10: return false
	for row in board:
		# Only real NPC account IDs enter this experimental route. The human,
		# local fallback profiles, and unknown identity shapes remain on CPU.
		if not row is Dictionary or not str(row.get("id","")).begins_with("npc_"): return false
	return true

static func _words(state: int) -> PackedFloat64Array:
	return PackedFloat64Array([float(state & 0xffffffff),float((state >> 32) & 0xffffffff)])

static func _state(lo: float,hi: float) -> int:
	return int(lo) | (int(hi) << 32)

static func offer(kind: int,input: PackedFloat64Array,state: int) -> Dictionary:
	# Active candidates are only permitted in an explicitly cooperative/private
	# worker scope. Callers must never stall the UI waiting for the GPU.
	if mode!=2 or OS.get_thread_caller_id()==OS.get_main_thread_id() or not available(kind): return {}
	var packet:=PackedFloat64Array([kind])
	packet.append_array(_words(state))
	packet.append_array(input)
	var response: Variant=ClassDB.class_call_static(NATIVE,&"cuda_offer",packet)
	if not response is PackedFloat64Array or response.size()<3: return {}
	for i in range(2):
		var value: float=response[i]
		if not is_finite(value) or value<0.0 or value>4294967295.0 or value!=floorf(value): return {}
	return {"state":_state(response[0],response[1]),"trace":response.slice(2)}

static func observe(kind: int,input: PackedFloat64Array,state: int,trace: PackedFloat64Array,next: int,cpu_us: int) -> void:
	if trace.is_empty() or not available(kind): return
	var packet:=PackedFloat64Array([kind])
	packet.append_array(_words(state))
	packet.append_array(_words(next))
	packet.append_array(PackedFloat64Array([clampi(cpu_us,1,1000000000),input.size()]))
	packet.append_array(input)
	packet.append_array(trace)
	# The native side copies the packet and may drop only this optional
	# observation if the diagnostic queue is full. The game result is final.
	ClassDB.class_call_static(NATIVE,&"cuda_observe",packet)

static func pressure(busy: bool) -> void:
	if mode!=0: ClassDB.class_call_static(NATIVE,&"cuda_pressure",PackedFloat64Array([int(busy)]))

static func metrics() -> Dictionary:
	if mode==0: return {}
	var values: Variant=ClassDB.class_call_static(NATIVE,&"cuda_metrics",PackedFloat64Array())
	if not values is PackedFloat64Array or values.size()!=30: return {}
	var result: Dictionary={"mode":mode}
	var names:=["observed","matched","mismatch","dropped","offered","accepted","fallback","batches","jobs","cpu_mean_us","gpu_batch_mean_us","quarantined"]
	for k in range(2):
		var section: Dictionary={}
		for i in range(names.size()): section[names[i]]=int(values[k*12+i])
		result["faceit" if k==0 else "dm"]=section
	result["queue"]=int(values[24])
	result["pressure"]=bool(values[25])
	result["vram_bytes"]=int(values[26])
	result["gpu_batches"]=int(values[27])
	result["uploaded_bytes"]=int(values[28])
	result["downloaded_bytes"]=int(values[29])
	return result

static func reject(kind: int) -> void:
	if mode!=0: ClassDB.class_call_static(NATIVE,&"cuda_reject",PackedFloat64Array([kind]))

static func offer_wave(kind: int,jobs: Array) -> Array:
	var result: Array=[]
	result.resize(jobs.size())
	for i in range(result.size()): result[i]={}
	if mode!=2 or jobs.is_empty() or jobs.size()>wave_capacity(kind) or OS.get_thread_caller_id()==OS.get_main_thread_id() or not available(kind): return result
	var packet:=PackedFloat64Array([kind,jobs.size()])
	for job in jobs:
		var input: PackedFloat64Array=job["input"]
		packet.append_array(_words(int(job["state"])))
		packet.append(float(input.size()))
		packet.append_array(input)
	var response: Variant=ClassDB.class_call_static(NATIVE,&"cuda_offer_wave",packet)
	if not response is PackedFloat64Array or response.size()<1 or response[0]!=float(jobs.size()): return result
	var parsed: Array=[]
	var cursor:=1
	var max_len:=384 if kind==FACEIT else 4416
	for i in range(jobs.size()):
		if response.size()-cursor<3: return result
		var length: float=response[cursor]
		var lo: float=response[cursor+1]
		var hi: float=response[cursor+2]
		cursor+=3
		if not is_finite(length) or length!=floorf(length) or length<0.0 or length>float(max_len) or response.size()-cursor<int(length): return result
		if not is_finite(lo) or not is_finite(hi) or lo<0.0 or hi<0.0 or lo>4294967295.0 or hi>4294967295.0 or lo!=floorf(lo) or hi!=floorf(hi): return result
		parsed.append({"state":_state(lo,hi),"trace":response.slice(cursor,cursor+int(length))} if length>0.0 else {})
		cursor+=int(length)
	return parsed if cursor==response.size() else result

static func observe_wave(kind: int,jobs: Array) -> void:
	if jobs.is_empty() or jobs.size()>wave_capacity(kind) or not available(kind): return
	var packet:=PackedFloat64Array([kind,jobs.size()])
	for job in jobs:
		var input: PackedFloat64Array=job["input"]
		var trace: PackedFloat64Array=job["trace"]
		if trace.is_empty(): return
		packet.append_array(_words(int(job["state"])))
		packet.append_array(_words(int(job["next"])))
		packet.append_array(PackedFloat64Array([clampi(int(job["cpu_us"]),1,1000000000),input.size(),trace.size()]))
		packet.append_array(input)
		packet.append_array(trace)
	ClassDB.class_call_static(NATIVE,&"cuda_observe_wave",packet)
