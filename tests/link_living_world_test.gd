extends SceneTree

const G=preload("res://scripts/link_group_store.gd")
const L=preload("res://scripts/link_living_groups.gd")
const Plans=preload("res://scripts/link_group_plans.gd")
const C=preload("res://scripts/link_channel_store.gd")
const P=preload("res://scripts/npc_parties.gd")
const D=preload("res://scripts/social_dialogue.gd")
const Rules=preload("res://scripts/faceit_rules.gd")
const A=preload("res://scripts/faceit_accounts.gd")
const Inbox=preload("res://scripts/link_private_inbox.gd")

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var a := {"id":"npc_91001","name":"Synthetic A","elo":2400,"career_life":{"relations":{},"club":""}}
	var b := {"id":"npc_91002","name":"Synthetic B","elo":2410,"career_life":{"relations":{},"club":""}}
	var ids: Array=[a["id"],b["id"]]
	var by_id := {ids[0]:a,ids[1]:b}
	var c := {"player_name":"Probe","elo":2400,"day":10,"calendar":{"minute":1100},"faceit_players":[a,b]}
	var key := "group:npc:"+str(ids).sha256_text().left(24)
	var match_id := ""
	for n in range(2000):
		var probe := "found-%d"%n
		if posmod((probe+key+"/found").hash(),100)<L.FOUND_CHANCE and posmod((probe+key+"/plan").hash(),100)<35:
			match_id=probe; break
	assert(not match_id.is_empty())
	var result := {"map":"MIRAGE","won":true,"our_score":16,"enemy_score":8,"lobby":{"party_groups":[ids.duplicate()]},"scoreboard":[{"id":ids[0],"name":a["name"],"team":0},{"id":ids[1],"name":b["name"],"team":0}]}
	L.observe(c,G.state(c),match_id,result,by_id,10,1100)
	assert(G.state(c)["groups"].is_empty(),"No groups founded from strangers")
	for n in range(6): P.interact(a,b,9,1,true,true)
	assert(P.friends(a,b) and P.bond(a,b)["games"]==6)
	var original := P.bond(a,b).duplicate(true)
	L.observe(c,G.state(c),match_id,result,by_id,10,1100)
	assert(G.state(c)["groups"].has(key) and G.owned_count(c)==0)
	assert(P.bond(a,b)==original,"LINK cannot mint shared matches/trust")
	assert(G.visible_keys(c).is_empty() and not G.allowed(c,key))
	assert(G.state(c)["groups"][key]["plan"]["day"]==11)
	assert(Plans.partners(c,11,1100,by_id).size()==2)
	assert(Plans.partners(c,11,1100,{ids[0]:a}).is_empty())
	assert(Plans.partners(c,11,900,by_id).is_empty())
	assert(L.plan_status(G.state(c)["groups"][key],11,1320)=="MISSED")
	assert(C.register(c,"LinkProbe"))
	assert(G.visible_keys(c).is_empty(),"Registration alone cannot reveal NPC chats")
	var social := Rules.social(c)
	for id in ids:
		assert(Inbox.send(c,"you","Привет из LINK",id))
		Inbox.mark_read(c,id)
		assert(Inbox.send(c,id,"Привет из профиля LINK"))
		Inbox.mark_read(c,"you",id)
		assert(Inbox.reciprocal(c,"you",id))
		Inbox.state(c)["bonds"][id]={"trust":70,"tension":0}
	social["friends"]=ids.duplicate()
	for id in ids: D.bond(social,id)["trust"]=70
	var mixed: Dictionary=result.duplicate(true)
	mixed["lobby"]["party_groups"][0].push_front("you")
	mixed["scoreboard"].append({"id":"you","name":"Probe","team":0})
	G.append(c,key,{"id":ids[0],"name":a["name"],"ru":"старое приватное сообщение","en":"old private message","at":13900})
	c["day"]=11
	L.observe(c,G.state(c),"actual-party-2",mixed,by_id,11,1100)
	assert(G.pending(c,key) and G.invite_count(c)==1 and not G.allowed(c,key))
	assert(G.messages(c,key).is_empty() and not G.send(c,key,"intruder"))
	assert(G.state(c)["groups"][key]["plan"]["status"]=="PLAYED")
	assert(G.state(c)["groups"][key]["played_sessions"]==1)
	L.observe(c,G.state(c),"actual-party-2",mixed,by_id,11,1100)
	assert(G.state(c)["groups"][key]["played_sessions"]==1)
	assert(G.accept(c,key) and G.allowed(c,key) and not G.pending(c,key))
	assert(G.messages(c,key).is_empty())
	assert(not G.delete(c,key) and not G.remove(c,key,ids[0]) and not G.invite(c,key,ids[0]))
	assert(G.send(c,key,"joined"))
	G.append(c,key,{"id":ids[1],"name":b["name"],"ru":"новое сообщение","en":"new message","at":15520,"reply_to":{"seq":1,"ru":"private","en":"private"}})
	assert(G.messages(c,key).size()==2 and not G.messages(c,key).back().has("reply_to"))
	assert(G.unread(c,key)==1)
	var visible_seq := int(G.messages(c,key).back()["seq"])
	assert(not G.toggle_reaction(c,key,1,"GG"),"Hidden pre-join message cannot be reacted to")
	assert(not G.send(c,key,"forbidden quote",1))
	assert(G.toggle_reaction(c,key,visible_seq,"GG"))
	assert(G.messages(c,key).back()["reaction"]=="GG")
	assert(G.send(c,key,"reply",visible_seq) and G.messages(c,key).back()["reply_to"]["seq"]==visible_seq)
	assert(G.toggle_reaction(c,key,visible_seq,"GG"))
	assert(not G.message_by_seq(c,key,visible_seq).has("reaction"))
	G.mark_read(c,key)
	assert(G.unread(c,key)==0)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(G.allowed(restored,key) and G.messages(restored,key).size()==3 and G.unread(restored,key)==0)
	assert(G.leave(restored,key) and G.messages(restored,key).is_empty() and key not in G.visible_keys(restored))
	# Friend's sleeping inbox: one delayed ordinary reply, never a delayed join.
	var id: String=ids[0]
	var before := int(D.bond(social,id)["trust"])
	assert(D.send_text(c,social,id,"Чего хочешь добиться в карьере?","SLEEPING","",0.0))
	assert(social["delayed_dm"].has(id))
	var queued: Array = social["delayed_dm"][id]
	assert(not queued.is_empty() and queued[0] is Dictionary)
	var due := int(queued[0]["due"])
	var later: Dictionary=JSON.parse_string(JSON.stringify(c))
	var saved := Rules.social(later)
	later["day"]=floori(float(due)/1440.0)+1
	later["calendar"]["minute"]=posmod(due,1440)
	D.tick(later,saved,func(_id): return "IN MATCH")
	assert(saved["delayed_dm"].has(id))
	assert(D.tick(later,saved,func(_id): return "ONLINE"))
	assert(saved["delayed_dm"].has(id),"Reading a deferred message must schedule, not instantly send, its reply")
	var reply_due := int(saved["delayed_dm"][id][0]["due"])
	later["day"]=floori(float(reply_due)/1440.0)+1
	later["calendar"]["minute"]=posmod(reply_due,1440)
	assert(D.tick(later,saved,func(_id): return "ONLINE"))
	assert(not saved["delayed_dm"].has(id))
	var thread := D.thread_messages(saved,id)
	assert(thread[0]["source"]=="DIRECT" and thread[0].has("reply_to_serial") and thread[1]["delivery"]=="READ")
	assert(int(D.bond(saved,id)["trust"])==before)
	assert(D.unread(saved,id)==1)
	D.mark_read(saved,id)
	assert(D.unread(saved,id)==0)
	assert(D.send_text(later,saved,id,"Го фейсит?","SLEEPING","",0.0))
	assert(not saved["delayed_dm"].has(id))
	# Context memory follows the most recent substantive question, not an action.
	later["day"]=int(later["day"])+1
	assert(D.send_text(later,saved,id,"Как тренируешься?","ONLINE","",0.0))
	assert(D.send_text(later,saved,id,"А подробнее?","ONLINE","",0.0))
	var latest := D.thread_messages(saved,id)
	for msg in latest:
		if msg.get("source","")=="PLAYER":
			assert(msg.get("topic","")=="TRAIN" and msg.get("context_text","")=="Как тренируешься?")
			break
	print("PASS LINK living world: actual party foundation, private invitations, plan settlement, permissions, unread, persistence and delayed friend replies")
	quit()
