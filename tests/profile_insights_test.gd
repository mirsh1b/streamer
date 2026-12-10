extends SceneTree
const Insights=preload("res://scripts/faceit_profile_insights.gd")
const World=preload("res://scripts/faceit_world.gd")

func _initialize(): call_deferred("run")

func run():
	var p: Dictionary={"history":[]}
	assert(Insights.maps(p).is_empty())
	var chart:=Insights.new()
	root.add_child(chart)
	chart.size=Vector2(400,112)
	chart.configure(p,true)
	assert(chart._get_tooltip(Vector2.ZERO).is_empty())
	for i in range(24):
		var entry: Dictionary={"map":"MIRAGE" if i%2==0 else "ANUBIS","kills":10,"deaths":10,"rounds":20,"won":i%3==0,"rating":0.0 if i%4==0 else 1.0,"score":"13:7"}
		p["history"].append(entry)
	p["history"][8].erase("rating")
	p["history"][23].erase("rating")
	var before:=p.duplicate(true)
	var maps:=Insights.maps(p)
	assert(maps.size()==2)
	var total:=0
	for item in maps:
		assert(int(item["stats"]["count"])==10)
		total+=int(item["stats"]["count"])
	assert(total==World.stats(p)["count"])
	chart.configure(p,false)
	assert(chart.samples.size()==20)
	assert(Insights.rating_of(chart.samples[4])<0.0)
	assert(chart._get_tooltip(Vector2(387,40)).contains("Rating: —"))
	assert(Insights.rating_of({"rating":"invalid"})<0.0)
	assert(Insights.rating_of({"rating":0.0})==0.0)
	var panel:=VBoxContainer.new()
	root.add_child(panel)
	panel.size=Vector2(400,200)
	Insights.map_cards(panel,p,true)
	assert(p==before)
	for i in range(3): await process_frame
	print("PASS: map totals, real rating gaps, zero ratings, tooltip, no history mutation and empty state")
	quit()
