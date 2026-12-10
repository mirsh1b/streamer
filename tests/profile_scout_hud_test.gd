extends SceneTree
const Scout=preload("res://scripts/profile_scout_hud.gd")
const Attributes=preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var development: Dictionary={"attributes":{}}
	var keys:=Attributes.MECHANICS+Attributes.MENTAL
	for i in range(keys.size()):
		development["attributes"][keys[i]]=float(15+i*8)+0.4
	var original:=development.duplicate(true)
	for count in range(25):
		var rows:=Scout.evidence(development,count)
		assert(rows.size()==10)
		for i in range(keys.size()):
			var r: Dictionary=rows[i]
			assert(bool(r["known"])==(count>=i+1))
			if not r["known"]:
				assert(r=={"known":false,"low":0,"high":0})
				continue
			var actual:=float(development["attributes"][keys[i]])
			var spread:=maxi(0,20-count)
			assert(int(r["low"])==(maxi(0,floori(actual-spread)) if spread>0 else roundi(actual)))
			assert(int(r["high"])==(mini(100,ceili(actual+spread)) if spread>0 else roundi(actual)))
	assert(development==original)
	var unknown:=Scout.evidence({"attributes":{}},20)
	assert(unknown.all(func(item): return not bool(item["known"])))
	var radar:=Scout.Radar.new()
	radar.rows=Scout.evidence(development,12)
	radar.captions=["Aim","Sense","Clutch","Utility","Position"]
	root.add_child(radar)
	radar.size=Vector2(300,210)
	var range_bar:=Scout.RangeBar.new()
	range_bar.item=Scout.evidence(development,12)[0]
	root.add_child(range_bar)
	range_bar.size=Vector2(200,7)
	await process_frame
	print("PASS: scouting disclosure at every evidence threshold, unknown attributes, range bars, radar, and no data mutation")
	quit()
