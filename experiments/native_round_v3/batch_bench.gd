extends "res://tests/native_match_probe.gd"

func _run() -> void:
	make_jobs()
	var input := PackedFloat64Array()
	var ids := PackedInt64Array()
	var keep: Array = []
	var states: Array[int] = []
	for k in range(128):
		var sim:=RoundSim.new()
		var job: Dictionary=jobs[k]
		sim.start_match({},str(job["map"]),int(job["seed"]),job["lobby"])
		for i in range(10): sim._buy(i,"PISTOL",true,i<5)
		input.append_array(sim._native_round_input(k%2,"BALANCED","FAST",false))
		ids.append(sim.rng.get_instance_id())
		states.append(sim.rng.state)
		keep.append(sim)
	var reference:=NativeMatchKernel.combat_batch(input,ids,1)
	assert(reference[0]==128)
	var ends: Array[int]=[]
	for sim in keep: ends.append(sim.rng.state)
	for run in range(3):
		for workers in [1,3,5,12,32,64,128]:
			var usec:=0
			for repeat in range(40):
				for i in range(keep.size()): keep[i].rng.state=states[i]
				var started:=Time.get_ticks_usec()
				var result:=NativeMatchKernel.combat_batch(input,ids,workers)
				usec+=Time.get_ticks_usec()-started
				assert(result==reference)
				for i in range(keep.size()): assert(keep[i].rng.state==ends[i])
			print("BATCH workers=",workers," run=",run," us=",usec," rounds=5120")
	print("PASS 128-room exact round batch and all RNG states")
	quit()
