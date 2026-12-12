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
	# Modern contract records cannot authorize unrelated helpers, or a
	# malformed current shift. The abstract day uses the same validity gate.
	var current: Dictionary={"id":"job","deadline":30,"accepted":18,"helper":"npc_2","work_shift":{"day":20,"windows":[{"start":1200,"end":1290}]}}
	var work_c: Dictionary={"darknet_service":{"npc_active":{"npc_1":current},"npc_helpers":{"npc_2":"npc_1","npc_3":"npc_1"}}}
	assert(W.wants_work(work_c,"npc_1",20,-1) and W.wants_work(work_c,"npc_2",20,1200))
	assert(not W.wants_work(work_c,"npc_3",20,-1) and not W.wants_work(work_c,"npc_3",20,1200))
	assert(not W.wants_work(work_c,"npc_1",17,-1) and not W.wants_work(work_c,"npc_1",19,1200))
	assert(not W.wants_work(work_c,"npc_1",20,1290) and not W.wants_work(work_c,"npc_1",20,1440))
	current["work_shift"]={"day":20,"windows":[]}
	assert(not W.wants_work(work_c,"npc_1",20,-1) and not W.wants_work(work_c,"npc_2",20,1200))
	current["work_shift"]="damaged"
	assert(not W.wants_work(work_c,"npc_1",20,-1) and not W.wants_work(work_c,"npc_2",20,1200))
	current.erase("work_shift")
	current["ready_day"]=20
	assert(not W.wants_work(work_c,"npc_1",20,-1))
	var human: Dictionary={"darknet_service":{"active":{"id":"paid","helper":"npc_2","deadline":30,"accepted":18,"work_shift":{"day":20,"windows":[{"start":1200,"end":1290}]}}}}
	assert(not W.wants_work(human,"npc_2",20,-1) and not W.wants_work(human,"npc_2",20,1200))
	assert(W.demand(1)==115 and W.demand(32)==100)
	for day in range(20,120): W.record(s,"npc_1","client_%d"%day,"",day,true,1,1,"COMPLETED")
	assert(W.profile(s,"npc_1")["reviews"].size()==32 and W.profile(s,"npc_1")["customers"].size()==32)
	s=JSON.parse_string(JSON.stringify(s))
	assert(W.profile(s,"npc_1")["earned"]==107)
	W.note_customer(s,"client","npc_1",1,"COMPLETED")
	assert(W.customer(s,"client")["next_day"]==22 and W.repeat_interest(W.customer(s,"client"))==60)
	W.note_customer(s,"client","npc_1",30,"COMPLETED")
	assert(W.customer(s,"client")["repeat_worker"]==1 and W.customer(s,"client")["repeated"]==1)
	W.note_customer(s,"client","npc_1",60,"BANNED")
	assert(W.customer(s,"client")["preferred"]=="" and W.customer(s,"client")["next_day"]==144)
	var job: Dictionary={"start":1000,"target":1200,"accepted":1,"deadline":31,"net_match_delta":0}
	assert(W.work_budget(job,1)==360 and W.work_budget(job,15)==480)
	job["net_match_delta"]=150
	assert(W.work_budget(job,15)==360 and W.work_budget(job,29)==480)
	job["target"]=800
	job["net_match_delta"]=-150
	assert(W.work_budget(job,15)==360)
	var observed: Dictionary={"id":"job","deadline":20}
	W.observe(observed,"npc_1",10,"AT WORK")
	W.observe(observed,"npc_1",10,"RECOVERING")
	W.observe(observed,"npc_2",10,"RECOVERING")
	W.observe(observed,"npc_1",11,"QUEUE_WAIT")
	assert(observed["queue_samples"]=={"AT WORK":1,"RECOVERING":1,"QUEUE_WAIT":1})
	W.observe(observed,"you",50,"NO_LOBBY","planner")
	assert(observed["planner_samples"]=={"NO_LOBBY":1})
	# Independent private links; no inference from the public review list.
	var market: Dictionary={}
	for day in [1,30]:
		W.record(market,"npc_1","you","npc_2",day,true,1,3,"COMPLETED")
		W.record(market,"npc_2","you","npc_1",day,true,1,3,"COMPLETED")
		W.note_customer(market,"you","npc_1",day,"COMPLETED")
	var network:=W.customer_network(market,"you")
	assert(W.network_signal(network,"npc_1")["kind"]=="CIRCLE")
	assert(W.network_signal(network,"npc_2")["kind"]=="REFERRED")
	assert(W.network_signal(W.customer_network(market,"npc_3"),"npc_1")["kind"]=="UNKNOWN")
	assert(W.relationship_summary(market,"npc_1")["circle"]==1)
	market=JSON.parse_string(JSON.stringify(market))
	W.note_customer(market,"you","npc_1",60,"EXPIRED")
	network=W.customer_network(market,"you")
	assert(W.network_signal(network,"npc_1")["kind"]=="DISTRUST")
	assert(W.network_signal(network,"npc_2")["kind"]=="UNKNOWN")
	assert(W.relationship_summary(market,"npc_1")["distrust"]==1)
	# Recent failures cannot turn into a positive trust bonus after a long
	# successful history, and a failed partnership cannot introduce a worker.
	var veteran: Dictionary={}
	for day in range(1,11):
		W.record(veteran,"npc_1","you","npc_2",day,true,1,1,"COMPLETED")
		W.record(veteran,"npc_2","you","npc_1",day,true,1,1,"COMPLETED")
		W.note_customer(veteran,"you","npc_1",day,"COMPLETED")
	assert(W.network_signal(W.customer_network(veteran,"you"),"npc_2")["kind"]=="REFERRED")
	W.record(veteran,"npc_1","npc_3","npc_2",12,false,0,1,"EXPIRED")
	W.record(veteran,"npc_2","npc_3","npc_1",12,false,0,1,"EXPIRED")
	assert(W.network_signal(W.customer_network(veteran,"you"),"npc_2")["kind"]=="UNKNOWN")
	W.note_customer(veteran,"you","npc_1",13,"EXPIRED")
	var negative:=W.network_signal(W.customer_network(veteran,"you"),"npc_1")
	assert(negative["kind"]=="DISTRUST" and float(negative["score"])<0.0)
	assert(W.observed_hourly({},"missing")==0.0)
	assert(is_equal_approx(W.observed_hourly(veteran,"npc_1"),10.0/16.5))
	assert(W.duo_capacity_allowed({"shared":1,"solo":10},50))
	assert(not W.duo_capacity_allowed({"shared":1,"solo":10},200))
	assert(W.duo_capacity_allowed({"shared":4,"solo":10},200))
	var pair_stats:=W.partner_signal(W.profile(veteran,"npc_1")["partners"],"npc_2",12)
	assert(pair_stats["kind"]=="COOLDOWN" and pair_stats["retry_day"]==19)
	assert(pair_stats["done"]==10 and pair_stats["failed"]==1 and pair_stats["earned"]==10 and pair_stats["maps"]==11)
	assert(W.partner_signal(W.profile(veteran,"npc_1")["partners"],"npc_2",19)["kind"]!="COOLDOWN")
	var legacy: Dictionary={"old":{"done":3,"failed":0,"last":5}}
	assert(W.partner_signal(legacy,"old",10)["tracked"]==0 and W.partner_signal(legacy,"old",10)["kind"]=="TRUSTED")
	var directory:=W.partner_directory(JSON.parse_string(JSON.stringify(veteran)),"npc_1",12)
	assert(directory.size()==1 and directory[0]["earned"]==10)
	print("PASS: work intent, persistent reviews and referrals, customer memory, hiatus, seasonality, bounded memory and save roundtrip")
	quit()
