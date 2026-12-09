extends SceneTree
const Meta = preload("res://scripts/cs_meta.gd")
func _initialize() -> void:
	assert(Meta.snapshot(-5)==Meta.baseline() and Meta.snapshot(1)==Meta.baseline())
	var rows:=Meta.timeline(3654)
	var state:=Meta.baseline()
	var previous:=1
	var major:=0
	var hotfix:=0
	for row in rows:
		var kind:=str(row["kind"])
		var day:=int(row["day"])
		var gap:=day-previous
		assert(gap>=5 and gap<=34)
		assert((gap>=20 if kind!="HOTFIX" else gap<=9))
		major+=int(kind=="MAJOR")
		hotfix+=int(kind=="HOTFIX")
		assert(row["changes"].size()==(3 if kind=="MAJOR" else 1))
		for change in row["changes"]:
			var group:=str(change["group"])
			var key:=str(change["key"])
			assert(int(state[group][key])==int(change["before"]))
			assert(int(change["delta"])!=0)
			state[group][key]=change["after"]
			assert(absi(int(state[group][key]))<=int(Meta.LIMITS[group]))
		state["serial"]=row["serial"]
		state["day"]=day
		assert(Meta.snapshot(day)==state)
		assert(int(Meta.snapshot(day-1)["serial"])==int(row["serial"])-1)
		previous=day
	assert(Meta.snapshot(3654)==state)
	var lobby:={}
	Meta.freeze(lobby,100)
	var original:=Meta.resolve(lobby,100)
	assert(Meta.resolve(lobby,3654)==original)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(lobby))
	assert(Meta.resolve(restored,3654)==original)
	var corrupted: Dictionary=restored.duplicate(true)
	corrupted["cs_meta"]["weapon"]["RIFLE"]=999
	assert(Meta.offset(Meta.resolve(corrupted,3654),"weapon","RIFLE")==3.0)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234
	var counts:={"BALANCED":0,"FAST":0,"DEFAULT":0}
	var meta:=Meta.baseline()
	meta["serial"]=1
	meta["tactic"]["FAST"]=4
	meta["tactic"]["DEFAULT"]=-4
	for i in range(12000): counts[Meta.pick_tactic(meta,rng)]+=1
	assert(int(counts["FAST"])>int(counts["BALANCED"]) and int(counts["BALANCED"])>int(counts["DEFAULT"]))
	print("PASS: meta timeline: ",rows.size()," releases, ",major," major, ",hotfix," hotfix, no drift, deterministic history, save snapshot")
	print("PASS: tactical distribution ",counts)
	quit()
