extends SceneTree
const Directory = preload("res://scripts/darknet_executor_directory.gd")
const Data = preload("res://scripts/darknet_preview.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const Policy = preload("res://scripts/darknet_worker_policy.gd")

func _initialize() -> void:
	var c := {"day":20,"faceit_players":[
		{"id":"npc_1200","elo":1557,"matches":23,"peak_elo":1670},
		{"id":"npc_1201","elo":2300,"matches":31},
		{"id":"npc_1202","elo":650,"faceit_no_account":true},
		{"id":"npc_1203","elo":1700,"faceit_no_account":true},
		{"id":"npc_1204","elo":2000,"retired_day":19}],
		"faceit_accounts":{"npc":{
			"npc_alt_1200_1":{"id":"npc_alt_1200_1","owner":"npc_1200","elo":730,"darknet_contract":true,"locked":true},
			"npc_alt_1203_1":{"id":"npc_alt_1203_1","owner":"npc_1203","elo":987,"matches":15},
			"npc_alt_1202_1":{"id":"npc_alt_1202_1","owner":"npc_1202","elo":2400,"locked":true}}},
		"darknet_service":{"reputation":{
			"you":{"done":2,"failed":0,"earned":20},
			"npc_1201":{"done":1,"failed":2,"earned":7},
			"npc_1202":{"done":1,"failed":0,"earned":8},
			"npc_1203":{"done":0,"failed":1,"earned":0},
			"npc_1204":{"done":2,"failed":0,"earned":13}},
			"npc_active":{"npc_1200":{"slot":"npc_alt_1200_1","target":800,"deadline":26,"kind":"BOOST"}}}}
	var original := JSON.stringify(c)
	var rows := Directory.roster(c)
	assert(rows.size()==5 and JSON.stringify(c)==original)
	var by_alias := {}
	for row in rows: by_alias[row["alias"]]=row
	var busy: Dictionary = by_alias[Data.alias("npc_1200")]
	assert(busy["status"]=="busy" and busy["elo"]==1557 and busy["loan_elo"]==730 and busy["days_left"]==6)
	assert(busy["matches"]==-1 and busy["peak"]==-1 and busy["done"]==0 and Badge.level(busy["elo"])==8)
	var settled: Dictionary = by_alias[Data.alias("npc_1201")]
	assert(settled["elo"]==2300 and settled["done"]==1 and settled["failed"]==2 and settled["earned"]==7)
	assert(by_alias[Data.alias("npc_1202")]["elo"]==-1 and by_alias[Data.alias("npc_1202")]["status"]=="no_account")
	assert(by_alias[Data.alias("npc_1203")]["elo"]==Policy.advertised("npc_1203",987))
	assert(by_alias[Data.alias("npc_1204")]["status"]=="archived" and by_alias[Data.alias("npc_1204")]["elo"]==-1)
	assert(Directory.roster({}).is_empty())
	c["darknet_service"].erase("reputation")
	assert(Directory.roster(c).size()==1)
	print("PASS: public ELO and level, loan ELO, new executor, reputation, missing/retired account, no mutation and legacy state")
	quit()
