extends SceneTree
const G = preload("res://scripts/generation_blueprint.gd")
const KEYS = ["aim","reaction","spray","movement","crosshair","game_sense","positioning","utility","communication","clutch"]
func _initialize() -> void:
	var all_counts := {"ORDINARY":0,"PROMISING":0,"TALENT":0,"PRODIGY":0}
	var bands := [0,0,0,0]
	var max_count := 0
	var different := 0
	var sum := 0.0
	for serial in range(10000):
		var spec := G.make("career-alpha",serial)
		assert(spec==G.make("career-alpha",serial))
		if spec["kind"]!=G.make("career-beta",serial)["kind"]: different+=1
		all_counts[spec["kind"]]+=1
		var attrs := {}
		for k in KEYS: attrs[k]=float(spec["start"])
		var d := {"attributes":attrs,"attribute_caps":{}}
		var before := attrs.duplicate(true)
		G.apply(d,spec,KEYS)
		assert(attrs==before)
		var mean := 0.0
		for k in KEYS: mean+=float(d["attribute_caps"][k])/10.0
		assert(absf(mean-float(spec["target"]))<0.015)
		assert(float(d["potential"])>=mean-0.001 and float(d["potential"])<=99.0)
		assert(int(spec["age"])>=16 and int(spec["age"])<=19)
		assert(float(spec["start"])<70.0)
		var copy := d.duplicate(true)
		G.apply(d,spec,KEYS)
		assert(d==copy)
		bands[0 if mean>=95.999 else (1 if mean>=89.999 else (2 if mean>=79.999 else 3))]+=1
		if mean>=98.999: max_count+=1
		sum+=mean
		if serial%200==199:
			assert(all_counts["PRODIGY"]==(serial+1)/200)
			assert(all_counts["TALENT"]==(serial+1)/50)
	assert(all_counts=={"ORDINARY":9000,"PROMISING":750,"TALENT":200,"PRODIGY":50})
	assert(bands[0]==50 and bands[1]==150 and max_count==10)
	assert(different>1000)
	print("PASS generation counts=",all_counts," bands=",bands," 99-capacity=",max_count," different talent class across careers=",different," mean potential=",sum/10000.0)
	quit()
