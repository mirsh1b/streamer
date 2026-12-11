extends SceneTree
const G=preload("res://scripts/link_group_store.gd")
const C=preload("res://scripts/link_channel_store.gd")
const R=preload("res://scripts/faceit_rules.gd")
const A=preload("res://scripts/faceit_accounts.gd")
const Inbox=preload("res://scripts/link_private_inbox.gd")

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var npc := {"id":"npc_0999","name":"Probe","elo":3200,"career_life":{"club":"TEST"},"npc_category":"FACEIT"}
	var c := {"player_name":"GroupProbe","day":1,"elo":1999,"calendar":{"minute":480},"faceit_players":[npc]}
	assert(G.create(c,"Room").is_empty())
	assert(C.register(c,"LinkProbe"))
	assert(not G.allowed(c,"elo:2000"))
	assert(not G.send(c,"elo:2000","test"))
	c["elo"]=2000
	assert(G.allowed(c,"elo:2000") and not G.allowed(c,"elo:3000"))
	c["elo"]=3000
	assert(G.allowed(c,"elo:2000") and G.allowed(c,"elo:3000"))
	var key := G.create(c,"Evening party")
	assert(not key.is_empty() and G.allowed(c,key))
	assert(G.create(c,"evening party").is_empty())
	A.state(c)["own"]["alt_1"]={"name":"AltProbe","created":1,"data":{"elo":650}}
	assert(A.switch(c,"alt_1"))
	assert(G.allowed(c,"elo:3000") and G.allowed(c,key))
	assert(A.switch(c,"main"))
	assert(not G.invite(c,key,"npc_alt_0999_1"))
	R.social(c)["friends"]=[npc["id"]]
	R.social(c)["bonds"][npc["id"]]={"trust":20}
	assert(not G.invite(c,key,npc["id"]))
	R.social(c)["bonds"][npc["id"]]["trust"]=50
	assert(not G.invite(c,key,npc["id"]),"FACEIT friendship alone is not LINK consent")
	var peer := str(npc["id"])
	assert(Inbox.send(c,"you","Hello from LINK",peer))
	Inbox.mark_read(c,peer)
	assert(Inbox.send(c,peer,"Hello from the player"))
	Inbox.mark_read(c,"you",peer)
	assert(Inbox.reciprocal(c,"you",peer),"Actual reciprocal LINK reads required")
	Inbox.state(c)["bonds"][peer]={"trust":20,"tension":0}
	assert(not G.invite(c,key,peer))
	Inbox.state(c)["bonds"][peer]["trust"]=50
	assert(G.invite(c,key,npc["id"]))
	assert(not G.invite(c,key,npc["id"]))
	assert(G.send(c,key,"hello"))
	assert(not G.send(c,key,"hello"))
	assert(not G.send(c,key,"x".repeat(301)))
	var result := {"scoreboard":[{"id":npc["id"],"name":npc["name"],"team":0}],"won":true,"map":"MIRAGE","our_score":16,"enemy_score":9}
	var chosen := ""
	var next := ""
	for i in range(1000):
		var probe := "group-test-%d"%i
		if posmod((probe+"/link-groups").hash(),100)>=8: continue
		if chosen.is_empty(): chosen=probe
		else: next=probe; break
	assert(not chosen.is_empty() and not next.is_empty())
	assert(G.observe(c,chosen,result,{npc["id"]:npc},1,600))
	assert(G.messages(c,key).size()==2)
	assert(G.messages(c,key).back()["kind"]=="NPC")
	assert(C.message(G.messages(c,key).back(),"ru").contains("16:9"))
	assert(G.messages(c,"elo:2000").is_empty() and G.messages(c,"elo:3000").is_empty())
	assert(not G.observe(c,chosen,result,{npc["id"]:npc},1,660))
	assert(not G.observe(c,next,result,{npc["id"]:npc},1,660))
	assert(G.messages(c,key).size()==2)
	assert(G.remove(c,key,npc["id"]))
	c["pro_career"]={"contract":{"tag":"TEST","tier":"T3","end":50}}
	c["club_market"]={"clubs":{"TEST":{"tier":0}}}
	assert(G.allowed(c,"team:TEST") and G.allowed(c,"tier:T3"))
	assert(not G.allowed(c,"team:OTHER") and not G.allowed(c,"tier:T2"))
	assert(G.observe(c,next,result,{npc["id"]:npc},1,960))
	assert(G.messages(c,"team:TEST").size()==1)
	assert(G.messages(c,"tier:T3").is_empty())
	assert(not G.remove(c,key,npc["id"]))
	c["pro_career"]["contract"]={"tag":"OTHER","tier":"T2","end":60}
	assert(not G.allowed(c,"team:TEST") and G.messages(c,"team:TEST").is_empty())
	assert(G.allowed(c,"team:OTHER") and G.allowed(c,"tier:T2") and not G.allowed(c,"tier:T3"))
	c["day"]=60
	assert(not G.allowed(c,"team:OTHER"))
	c["elo"]=1999
	assert(G.messages(c,"elo:2000").is_empty())
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(G.messages(restored,key).size()==2 and G.messages(restored,key)[0]["name"]=="LinkProbe")
	for i in range(140): G.append(restored,key,{"id":"you","text":str(i)})
	assert(G.messages(restored,key).size()==G.MAX_POSTS)
	assert(G.delete(restored,key) and not G.allowed(restored,key))
	assert(G.messages(restored,key).is_empty())
	print("PASS: LINK group creation, NPC invitations, gated ranks, team transfer, real match messages, persistence and history cap")
	quit()
