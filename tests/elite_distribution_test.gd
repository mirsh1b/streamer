extends SceneTree
const A = preload("res://scripts/player_attributes.gd")
const Elite = preload("res://scripts/elite_potential.gd")
const Names = preload("res://scripts/npc_nicknames.gd")

func _initialize() -> void:
	var peaks := [0,0]
	var starts := [0,0]
	for id in Elite.PROFILES:
		var p := {"id":id,"skill":70.0,"elo":1500,"matches":0,"history":[]}
		var d := A.ensure(p)
		var start := A.overall(d)
		var maximum := 0.0
		for key in A.MECHANICS+A.MENTAL:
			maximum+=minf(float(d["potential"]),A.attribute_limit(d,key))/10.0
		peaks[0 if maximum>=96.0 else 1]+=1
		starts[0 if start>=96.0 else 1]+=1
		assert(start>=90.0 and maximum>=90.0 and maximum<=99.00001)
		assert(int(p["elo"])==1500 and int(p["matches"])==0)
		var old: Dictionary = d["attributes"].duplicate(true)
		d.erase("elite_ceiling_v1")
		A.ensure(p)
		assert(d["attributes"]==old,"Migration changed earned skill")
		print("ELITE ",id," ",Names.for_index(int(id.trim_prefix("npc_")))," start=",start," peak_capacity=",maximum)
	assert(peaks==[3,10] and starts==[3,10])
	assert(Elite.DEPTH.size()==26)
	for id in Elite.DEPTH:
		var pro := {"id":id,"skill":70.0,"elo":1500}
		var d := A.ensure(pro)
		assert(A.overall(d)>=80.0 and A.overall(d)<90.0)
		var saved: Dictionary=d["attributes"].duplicate(true)
		d.erase("elite_ceiling_v1")
		A.ensure(pro)
		assert(saved==d["attributes"])
	# Future talent pools: rare high caps without awarding a rookie any skill.
	var prodigies := 0
	var high_potential := 0
	for i in range(1000,2000):
		var id := "npc_%04d"%i
		if A.talent_class(id)!="PRODIGY": continue
		var p := {"id":id,"skill":60.0,"debut_day":1}
		var d := A.ensure(p)
		prodigies+=1
		assert(A.overall(d)<70.0)
		if float(d["potential"])>=98.0: high_potential+=1
	assert(prodigies==5 and high_potential>0)
	var normal := {"id":"npc_0500","skill":40.0}
	var nd := A.ensure(normal)
	assert(not nd.has("elite_ceiling_v1"))
	print("PASS: three world-class ceilings, ten elite ceilings, no rating grants or save resets")
	quit()
