extends SceneTree
const Charts = preload("res://scripts/profile_charts.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var fit := Charts.fit_text("УВЕРЕННОСТЬ",40.0,11,9)
	assert(fit["width"]<=40.0 and str(fit["text"]).ends_with("…"))
	assert(Charts.fit_text("100%",56.0,25,8)["text"]=="100%")
	assert(Charts.fit_text("A",1.0,11,9)["text"]=="")
	assert(Charts.trend_range([0.87,1.43,NAN,null],true)==Vector2(0.75,1.5))
	assert(Charts.trend_range([0.1,2.4,NAN],false)==Vector2(0,2.5))
	for limits in [Vector2(0.75,1.5),Vector2(0,2),Vector2(0.25,5)]:
		for height in [50.0,70.0,110.0]:
			var ticks := Charts.trend_ticks(limits,height,true)
			assert(ticks.has(1.0))
			for i in range(1,ticks.size()):
				assert((ticks[i]-ticks[i-1])*height/(limits.y-limits.x)>=14.999)
	var chart:=Charts.new()
	root.add_child(chart)
	chart.configure("RATING_TREND",[1.2,null,NAN,INF,-1.0,0.9])
	assert(chart.values.size()==6 and is_equal_approx(chart.values[0],1.2) and is_equal_approx(chart.values[5],0.9))
	for i in range(1,5): assert(is_nan(chart.values[i]))
	assert(chart.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	# Render edge cases with a real viewport when run graphically; no simulation.
	for mode in ["RADAR","GAUGE","TREND","RATING_TREND"]:
		var samples: Array = [[0,0,0,0,0],[100,100,100,100,100],[20,0,90,20,0],[null,0,0,0,0]] if mode=="RADAR" else ([[0],[100],[null],[]] if mode=="GAUGE" else [[0,0,0],[0,1.3,0],[1.2,null,0.9],[1.2],[]])
		for data in samples:
			chart.configure(mode,data,PackedStringArray(["УВЕРЕННОСТЬ","Раньше → позже","LURKER","AWPER","IGL"]))
			for width in [65,128,220,560]:
				chart.size=Vector2(width,chart.custom_minimum_size.y)
				await process_frame
				if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
	chart.queue_free()
	print("PASS: profile chart label fitting, exact scales, spaced rating reference, missing samples and compact drawing")
	quit()
