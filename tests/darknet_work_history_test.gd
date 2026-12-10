extends SceneTree
const W=preload("res://scripts/darknet_work_history.gd")
func _initialize()->void:
	var s: Dictionary={}
	for day in range(1,4): W.record(s,"npc_1","client","mate",day,false,0,2,"EXPIRED")
	assert(W.paused(s,"npc_1",3) and not W.paused(s,"npc_1",10))
	assert(W.affinity(W.profile(s,"npc_1")["customers"],"client")==-78)
	W.record(s,"npc_1","client2","mate2",11,true,7,5,"COMPLETED")
	assert(W.profile(s,"npc_1")["earned"]==7 and W.profile(s,"npc_1")["maps"]==11)
	assert(W.affinity(W.profile(s,"npc_1")["partners"],"mate2")==18)
	var c: Dictionary={"darknet_service":{"npc_active":{"npc_1":{"id":"job","deadline":30}},"npc_helpers":{"mate":"npc_1"}}}
	var count:=0
	for minute in range(0,1440,15):
		assert(W.wants_work(c,"npc_1",20,minute)==W.wants_work(c,"mate",20,minute))
		count+=int(W.wants_work(c,"npc_1",20,minute))
	assert(count>0 and count<96 and not W.wants_work(c,"npc_1",31,0))
	assert(W.demand(1)==100 and W.demand(180)==115)
	for day in range(20,120): W.record(s,"npc_1","client_%d"%day,"",day,true,1,1,"COMPLETED")
	assert(W.profile(s,"npc_1")["reviews"].size()==32 and W.profile(s,"npc_1")["customers"].size()==32)
	s=JSON.parse_string(JSON.stringify(s))
	assert(W.profile(s,"npc_1")["earned"]==107)
	print("PASS: work intent, persistent reviews and referrals, hiatus, seasonality, bounded memory and save roundtrip")
	quit()
