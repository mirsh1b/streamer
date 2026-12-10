extends SceneTree
const Chart=preload("res://scripts/darknet_finance_chart.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var rows: Array=[]
	for i in range(12):
		rows.append({"earned":i*13,"spent":i*7})
	assert(Chart.scale_for(rows)>=143)
	assert(Chart.scale_for([])==4)
	var chart:=Chart.new()
	root.add_child(chart)
	chart.size=Vector2(640,190)
	chart.setup(rows,8,"ru")
	await process_frame
	assert(chart.through==8 and chart.months.size()==12)
	rows[0]["earned"]=999
	assert(chart.months[0]["earned"]==0)
	chart.setup(rows,12,"en")
	chart.size=Vector2(280,190)
	await process_frame
	assert(chart.through==12 and not chart.ru)
	print("PASS finance chart, zero and nonzero scale, calendar, RU/EN rendering")
	quit()
