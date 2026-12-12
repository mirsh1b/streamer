extends RefCounted
# Optional experimental bridge. Ordinary CPU payloads expose none of these
# methods and do no CUDA work. Shadow mode never publishes a candidate result.
const NATIVE := &"NRNativeRoundV1"
const FACEIT := 0
const DM := 1
static var mode := 0

static func initialize() -> void:
	mode=0
	if not ClassDB.class_exists(NATIVE): return
	for method in [&"cuda_mode",&"cuda_offer",&"cuda_observe",&"cuda_pressure",&"cuda_metrics"]:
		if not ClassDB.class_has_method(NATIVE,method): return
	var value: Variant=ClassDB.class_call_static(NATIVE,&"cuda_mode",PackedFloat64Array())
	if value is PackedFloat64Array and value.size()==1:
		mode=clampi(int(value[0]),0,2)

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
	if mode!=2 or OS.get_thread_caller_id()==OS.get_main_thread_id(): return {}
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
	if mode==0 or trace.is_empty(): return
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
