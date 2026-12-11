extends SceneTree
const Refs=preload("res://scripts/identity_encounter_refs.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
func old_refs(raw: Variant) -> Array:
	var ids: Dictionary={}
	if raw is Array:
		for id in raw:
			if id is String and id.is_valid_int() and int(id)>0 and str(int(id))==id: ids[id]=true
	var out:=ids.keys()
	out.sort_custom(func(a,b):return int(a)<int(b))
	return out.slice(-20)
func compare(raw: Variant,event: String) -> bool:
	var before: Variant=raw.duplicate(true) if raw is Array or raw is Dictionary else raw
	var old:=old_refs(raw)
	var now:=Refs.normalize(raw)
	var expected:=old_refs((raw if raw is Array else [])+[event])
	var appended:=Refs.with_event(now,event)
	return old==now and expected==appended and raw==before and old==now
func _initialize() -> void:
	check(compare([],"1"),"empty")
	check(compare(["2","3"],"1"),"prepend")
	check(compare(["2","4"],"3"),"insert")
	check(compare(["2","4"],"4"),"duplicate")
	check(compare(["2","4"],"5"),"append")
	check(compare(["5","3","2","3",null,7,"01","-1","0"," +2","9223372036854775808"],"6"),"malformed and unordered")
	check(compare(null,"1"),"null")
	check(compare({},"1"),"wrong container")
	var full: Array=[]
	for i in range(1,21):full.append(str(i))
	check(compare(full,"21"),"evict oldest")
	check(compare(full,"1"),"old duplicate")
	check(compare(full.slice(1)+["21"],"1"),"too old")
	check(compare(full+full+ ["50"],"22"),"oversize")
	var normalized:=Refs.normalize(full)
	normalized.clear()
	check(full.size()==20,"detached normalized array")
	var prior:=Refs.normalize(full)
	var changed:=Refs.with_event(prior,"21")
	changed.clear()
	check(prior==full,"detached insertion")
	var rng:=RandomNumberGenerator.new()
	rng.seed=123456
	var equivalent:=true
	for i in range(5000):
		var sample: Array=[]
		for j in range(rng.randi_range(0,55)):
			var n:=rng.randi_range(-5,150)
			sample.append(str(n) if rng.randi_range(0,4)!=0 else n)
		if not compare(sample,str(rng.randi_range(1,180))):
			equivalent=false
			break
	check(equivalent,"5000 seeded malformed and unordered cases")
	var windows: Array=[]
	for i in range(1300):
		var window: Array=[]
		for j in range(20):window.append(str(i*50+j+1))
		windows.append(window)
	var old_times: Array[int]=[]
	var new_times: Array[int]=[]
	for repeat in range(7):
		var started:=Time.get_ticks_usec()
		for window in windows:
			var event:=str(int(window[-1])+1)
			var result:=old_refs(window+[event])
			var old:=old_refs(window)
			if result.size()!=20 or old.size()!=20: equivalent=false
		old_times.append(Time.get_ticks_usec()-started)
		started=Time.get_ticks_usec()
		for window in windows:
			var event:=str(int(window[-1])+1)
			var old:=Refs.normalize(window)
			var result:=Refs.with_event(old,event)
			if result.size()!=20 or old.size()!=20: equivalent=false
		new_times.append(Time.get_ticks_usec()-started)
	old_times.sort()
	new_times.sort()
	check(equivalent,"benchmark output sizes")
	print("REFERENCE BENCHMARK old_us=",old_times[3]," new_us=",new_times[3]," observers=1300 repeats=7")
	print("IDENTITY ENCOUNTER REFS: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
