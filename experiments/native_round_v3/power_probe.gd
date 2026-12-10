extends SceneTree

func reference(t: PackedFloat64Array, form: float, variation: float, condition: float, morale: float, cohesion: float, armor: float, utility: float, ct: float, meta: float, tactic: float, step: float) -> float:
	var value: float = t[0] + form + variation + condition + t[1] + morale + cohesion*5.0
	value += t[2]
	value += 5.0 if armor!=0.0 else 0.0
	value += utility*2.0
	value += t[3]
	value += t[4]
	value += t[5]
	value += t[6]
	value += t[7] if utility>0.0 else 0.0
	value += t[8]
	if ct!=0.0:
		value += t[9]
		value += t[10]
	value += t[11]
	if meta!=0.0:
		if ct!=0.0: value += t[12]
		if tactic==0.0: value += t[13]
		elif tactic==1.0 and step<3.0: value += t[14]
		elif tactic==2.0 and step>=3.0: value += t[15]
	if tactic==1.0: value += 5.0 if step<3.0 else -4.0
	elif tactic==2.0: value += -2.0 if step<3.0 else 4.0
	return maxf(8.0,value*t[16]+t[17])

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	var terms: Array[PackedFloat64Array] = []
	var dynamics: Array[PackedFloat64Array] = []
	for i in range(4096):
		var t := PackedFloat64Array()
		for k in range(18): t.append(rng.randf_range(-10,30))
		t[0]=rng.randf_range(25,150)
		t[16]=rng.randf_range(0.5,1.3)
		var d := PackedFloat64Array([rng.randf_range(-8,8),rng.randf_range(-42,42),rng.randf_range(-80,30),rng.randf_range(-4,4),rng.randf(),float(i%2),float(i%5),float((i/2)%2),float((i/4)%2),float(i%3),float(i%10)])
		terms.append(t)
		dynamics.append(d)
		var a := reference(t,d[0],d[1],d[2],d[3],d[4],d[5],d[6],d[7],d[8],d[9],d[10])
		var b := NativeMatchKernel.round_power(t,d[0],d[1],d[2],d[3],d[4],d[5],d[6],d[7],d[8],d[9],d[10])
		assert(a==b,"Power mismatch %s %s"%[a,b])
	assert(is_nan(NativeMatchKernel.round_power(PackedFloat64Array(),0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0)))
	for run in range(3):
		for native in [false,true] if run%2==0 else [true,false]:
			var checksum := 0.0
			var start := Time.get_ticks_usec()
			for k in range(262144):
				var i := k%terms.size()
				var t := terms[i]
				var d := dynamics[i]
				if native: checksum += NativeMatchKernel.round_power(t,d[0],d[1],d[2],d[3],d[4],d[5],d[6],d[7],d[8],d[9],d[10])
				else: checksum += reference(t,d[0],d[1],d[2],d[3],d[4],d[5],d[6],d[7],d[8],d[9],d[10])
			print("KERNEL native=",native," run=",run," us=",Time.get_ticks_usec()-start," checksum=",checksum)
	print("PASS 4096 exact power values and invalid length")
	quit()
