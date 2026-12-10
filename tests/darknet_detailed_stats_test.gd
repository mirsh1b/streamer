extends SceneTree
const W=preload("res://scripts/faceit_world.gd")
const T=preload("res://scripts/darknet_trade.gd")
func _initialize()->void:
	var p: Dictionary={"id":"npc_1300","elo":2000,"matches":0,"history":[]}
	for i in range(60): W._append(p,{"map":"MIRAGE" if i%2==0 else "NUKE","won":i%3!=0,"rounds":20,"score":"13:7","kills":20,"deaths":10,"assists":5,"damage":1600,"headshots":10,"multi":4,"kas":16,"rating":1.2},0)
	var data:=T._payload(p)
	assert(data["wins"]==40 and data["losses"]==20 and data["stats_totals"]["matches"]==60)
	assert(data["stats_totals"]["kills"]==1200 and data["stats_totals"]["damage"]==96000 and data["map_stats"]["NUKE"]["matches"]==30)
	var other: Dictionary={}
	T._install_primary(other,{"uid":"qa","name":"QA","created":1,"data":data})
	W._append(other,{"map":"NUKE","won":true,"rounds":20,"score":"13:7","kills":20,"deaths":10,"assists":5,"damage":1600,"rating":1.2},0)
	other=JSON.parse_string(JSON.stringify(other))
	data=T._payload(other)
	assert(data["stats_totals"]["matches"]==61 and data["map_stats"]["NUKE"]["matches"]==31 and data["stats_totals"]["kills"]==1220 and data["match_archive"].size()==1)
	assert(data["wins"]==41 and data["losses"]==20)
	print("PASS: lifetime K/D, ADR, map counts, win/loss and archive through transfer and reload")
	quit()
