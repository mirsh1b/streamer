extends SceneTree
const Bridge = preload("res://scripts/native_faceit_round.gd")
func _initialize() -> void:
	assert(ClassDB.class_has_method(&"NRNativeRoundV1",&"combat_checked"))
	assert(ClassDB.class_has_method(&"NRNativeRoundV1",&"validate_trace"))
	var traces: Array[PackedFloat64Array] = [
		PackedFloat64Array([0,0,0,-1,-1,-1,1,0,5,-1,0,0,-1]),
		PackedFloat64Array([1,2,1,-1,-1,2,2,5,-1,-1,0,0,-1,1,5,0,6,1,41,-1,1,1,5,-1,8,0,0,4,-1,-1,-1,0,0,-1]),
		PackedFloat64Array([0,1,1,-1,-1,3,3,2,-1,-1,0,0,-1]),
		PackedFloat64Array([0,3,0,-1,-1,-1,7,-1,-1,-1,0,0,-1])]
	var checked := 0
	for trace in traces:
		assert(Bridge._valid(trace))
		assert(ClassDB.class_call_static(&"NRNativeRoundV1",&"validate_trace",trace)==1)
		for i in range(trace.size()):
			for bad in [NAN,INF,-INF,-2.0,101.0,1.5,-1.0,0.0,3.0,7.0,9.0,15.0,65.0,100.0]:
				var altered := trace.duplicate()
				altered[i]=bad
				assert(bool(ClassDB.class_call_static(&"NRNativeRoundV1",&"validate_trace",altered))==Bridge._valid(altered))
				checked+=1
	for n in range(140):
		var invalid := PackedFloat64Array()
		invalid.resize(n)
		assert(bool(ClassDB.class_call_static(&"NRNativeRoundV1",&"validate_trace",invalid))==Bridge._valid(invalid))
		checked+=1
	print("PASS exact native trace validation ",checked," mutations and lengths")
	quit()
