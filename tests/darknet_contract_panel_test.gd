extends SceneTree
const ContractView=preload("res://scripts/darknet_contract_panel.gd")
const EloChart=preload("res://scripts/darknet_contract_chart.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var count:=0
	for goal in [1,50,100,200,500,1000]:
		for term in [14,24,30,49,70]:
			for elapsed in range(term+2):
				for earned in [0,goal/2,goal,goal+25]:
					var m:=ContractView.metrics({"start":650,"target":650+goal,"accepted":1,"deadline":1+term},{"status":"ACTIVE","maps":2,"achieved":earned},1+elapsed)
					assert(m["earned"]<=goal and m["earned"]>=0 and m["remaining"]>=0 and m["elapsed"]<=term)
					assert(m["expected"]<=goal)
					assert(m["pace"] in ["WAITING","BEHIND","ON_TRACK"])
					count+=1
	var row: Dictionary={"start":1800,"target":2000,"accepted":1,"deadline":31,"escrow":14,"recent_results":[{"day":9,"delta":25,"elo":1850},{"day":9,"delta":-25,"elo":1825}],"work_shift":{"day":10,"planned_minutes":360}}
	var progress: Dictionary={"status":"ACTIVE","maps":12,"elo":1850,"achieved":50,"refund":11,"payable":3}
	assert(ContractView.metrics(row,progress,10)["pace"]=="BEHIND")
	assert(ContractView.metrics(row,progress,10)["shift_minutes"]==360)
	var panel:=ContractView.new()
	root.add_child(panel)
	panel.setup(row,progress,10,true,"ru")
	await process_frame
	assert(panel.find_child("DarknetEloProgress",true,false).value==50)
	assert(panel.find_child("DarknetTimeProgress",true,false).value==9)
	var chart:=panel.find_child("DarknetEloChart",true,false)
	assert(chart.series.size()==2 and chart.series[0]["elo"]==1825 and chart.series[1]["elo"]==1850)
	assert(EloChart.samples([{"delta":25},null]).is_empty())
	assert(EloChart.bounds([{"elo":1850}],1850)==Vector2i(1825,1875))
	panel.setup(row,progress,10,false,"en")
	await process_frame
	assert(panel.find_child("DarknetMapProgress",true,false)==null)
	panel.setup(row,{"status":"MISSING"},10,true,"ru")
	assert(panel.find_child("DarknetEloProgress",true,false)==null)
	panel.queue_free()
	await process_frame
	print("PASS dashboard metrics: ",count," cases, RU/EN rendering, two meters, missing account")
	quit()
