extends SceneTree

const Kernel=preload("res://scripts/dm_combat_kernel.gd")
const WEAPONS=["AK-47","M4A1-S","M4A4","AWP","Desert Eagle","USP-S","Glock-18"]
const POWER={"AK-47":0.0,"M4A1-S":-1.0,"M4A4":1.0,"AWP":5.0,"Desert Eagle":-3.0,"USP-S":-5.0,"Glock-18":-6.0}

func _initialize() -> void:
	assert(Kernel.native_available(),"Native DM capability required")
	# Explicit native candidate versus the actual current GDScript path,
	# not an older formula or merely a comparison of distributions.
	Kernel.native_dm_enabled=false
	var gen:=RandomNumberGenerator.new()
	gen.seed=912836
	var total_events:=0
	var script_us:=0
	var native_us:=0
	for trial in range(1200):
		var n: int=[2,5,6,10,18,20,32][trial%7]
		var rows: Array=[]
		var fluctuating: Dictionary={}
		var prefix: Array[float]=[]
		var weights: Array[float]=[]
		var total:=0.0
		var counts: Dictionary={}
		for i in range(n):
			var id: String="npc_%d"%i
			var row: Dictionary={"id":id,"weapon":WEAPONS[(trial+i)%WEAPONS.size()],"hs_rate":gen.randf_range(0.03,0.90),"rhythm":{"modifier":gen.randf_range(-18.0,12.0)},"habit":"TILT" if (trial+i)%3==0 else "NORMAL"}
			if trial%4!=0:
				row["death_streak"]=i%4
				row["worst_streak"]=5
			rows.append(row)
			fluctuating[id]=gen.randf_range(1.0,100.0)
			var weight:=gen.randf_range(0.35,1.75)
			weights.append(weight)
			total+=weight
			prefix.append(total)
			counts[id]=[12+i,5+i,4+i] if trial%4==0 else [0,0,0]
		var events: int=[1,3,17,150,500,1100][trial%6]
		var native_rows:=rows.duplicate(true)
		var native_counts:=counts.duplicate(true)
		var script_ranking: Variant={} if trial%3!=0 else null
		var native_ranking: Variant={} if trial%3!=0 else null
		var a:=RandomNumberGenerator.new()
		var b:=RandomNumberGenerator.new()
		a.seed=gen.randi()
		b.seed=a.seed
		var started:=Time.get_ticks_usec()
		Kernel.roll(rows,fluctuating,prefix,weights,total,events,a,counts,false,{},{},script_ranking,POWER)
		script_us+=Time.get_ticks_usec()-started
		started=Time.get_ticks_usec()
		assert(Kernel._try_native(native_rows,fluctuating,prefix,weights,total,events,b,native_counts,native_ranking,POWER),"Native path unexpectedly rejected valid slice %d"%trial)
		native_us+=Time.get_ticks_usec()-started
		assert(rows==native_rows and counts==native_counts and script_ranking==native_ranking and a.state==b.state,"Exact DM parity mismatch at slice %d"%trial)
		total_events+=events
		if trial%200==199: print("DM_NATIVE_PROGRESS slices=",trial+1,"/1200 events=",total_events)
		if trial==0:
			var before:=native_rows.duplicate(true)
			var counts_before:=native_counts.duplicate(true)
			var rng_before:=b.state
			var bad_prefix:=prefix.duplicate()
			bad_prefix[0]+=0.5
			assert(not Kernel._try_native(native_rows,fluctuating,bad_prefix,weights,total,events,b,native_counts,null,POWER))
			assert(native_rows==before and native_counts==counts_before and b.state==rng_before,"Rejected input changed state")
			var human_rows:=native_rows.duplicate(true)
			human_rows[0]["id"]="you"
			assert(not Kernel._try_native(human_rows,fluctuating,prefix,weights,total,events,b,native_counts,null,POWER))
			assert(b.state==rng_before,"Human route must remain on script")
	print("PASS exact native DM slices=1200 events=",total_events," script_us=",script_us," native_us=",native_us)
	quit()
