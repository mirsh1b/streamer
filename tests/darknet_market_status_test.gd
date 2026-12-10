extends SceneTree
const View=preload("res://scripts/darknet_market_status.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var s: Dictionary={"completed":8,"cancelled":3,"npc_completed":12,"npc_failed":18,"npc_active":{"a":{}},"active":{},"posted":{"one":{"kind":"BOOST","preferred_worker":"you","preferred_until":10,"search_deadline":20},"two":{"kind":"BOOST","search_deadline":2},"three":{"kind":"DEBOOST","search_deadline":20}},"outcome_diagnostics":{"npc":{"reasons":{"SERVICE_REMOVED":1}}}}
	var m:=View.snapshot(s,9)
	assert(m=={"done":20,"failed":20,"closed":40,"percent":50,"pending":1,"priority":1,"active":1})
	assert(View.snapshot(s,10)["priority"]==0 and View.snapshot({},1)["percent"]==-1)
	var before:=JSON.stringify(s)
	var view:=View.new()
	root.add_child(view)
	view.size=Vector2(920,240)
	view.setup(s,9,"ru")
	await process_frame
	var bar:=view.find_child("DarknetActualCompletion",true,false) as ProgressBar
	assert(bar.value==20 and bar.max_value==40)
	assert(view.find_child("DarknetMarketGrid",true,false).columns==4)
	view.size.x=540
	await process_frame
	assert(view.find_child("DarknetMarketGrid",true,false).columns==2)
	view.setup({},1,"en")
	await process_frame
	assert(view.find_child("DarknetActualCompletion",true,false)==null)
	assert(JSON.stringify(s)==before)
	print("PASS market status: closed-order denominator, expiry, priority, empty market and RU/EN rendering")
	quit()
