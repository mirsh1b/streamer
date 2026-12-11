extends SceneTree

const G=preload("res://scripts/link_group_store.gd")
const C=preload("res://scripts/link_channel_store.gd")
const D=preload("res://scripts/social_dialogue.gd")
const Rules=preload("res://scripts/faceit_rules.gd")
const M=preload("res://scripts/link_dm_memory.gd")
const P=preload("res://scripts/link_chat_pacing.gd")
const Inbox=preload("res://scripts/link_private_inbox.gd")

func _initialize() -> void: call_deferred("_run")

func clock(c: Dictionary,stamp: int) -> void:
	c["day"]=floori(float(stamp)/1440.0)+1
	c["calendar"]["minute"]=posmod(stamp,1440)

func latest_direct_reply(history: Array) -> Dictionary:
	for row in history:
		if not row is Dictionary or row.get("source","")!="DIRECT": continue
		var reply: Variant=row.get("reply")
		if reply is Dictionary and not reply.is_empty(): return reply
	return {}

func _run() -> void:
	var a := {"id":"npc_91001","name":"Synthetic A","elo":2400,"career_life":{"relations":{},"club":""}}
	var b := {"id":"npc_91002","name":"Synthetic B","elo":2450,"career_life":{"relations":{},"club":""}}
	var c := {"player_name":"Probe","elo":2400,"day":1,"calendar":{"minute":600},"faceit_players":[a,b]}
	assert(C.register(c,"LinkProbe"))
	var social := Rules.social(c)
	social["friends"]=[a["id"],b["id"]]
	for id in social["friends"]:
		D.bond(social,id)["trust"]=75
		# Group invitations and restrictions are LINK-person scoped, not FACEIT.
		assert(Inbox.send(c,"you","Привет из LINK",id))
		Inbox.mark_read(c,id)
		assert(Inbox.send(c,id,"Привет из профиля LINK"))
		Inbox.mark_read(c,"you",id)
		assert(Inbox.reciprocal(c,"you",id))
		Inbox.state(c)["bonds"][id]={"trust":75,"tension":0}
	# Mixed legacy/new history: preserve the old text, quote and read marker.
	c["link_groups"]={"groups":{"group:1":{"name":"Legacy","members":[a["id"],b["id"]]}},"history":{"group:1":[{"id":a["id"],"ru":"старый текст","en":"old text","kind":"NPC","at":500},{"id":b["id"],"ru":"новый текст","en":"new text","kind":"NPC","at":510,"seq":1},{"id":"you","text":"reply","at":520,"seq":2,"reply_to":{"seq":1,"ru":"новый текст","en":"new text"}}]},"read":{"group:1":1},"message_seq":2}
	var key := "group:1"
	var rows := G.messages(c,key)
	assert(rows.size()==3 and rows[0]["seq"]==1 and rows[1]["seq"]==2 and rows[2]["seq"]==3)
	assert(rows[2]["reply_to"]["seq"]==2 and G.state(c)["read"][key]==2)
	assert(G.toggle_reaction(c,key,1,"GG"))
	assert(G.message_by_seq(c,key,1)["reaction"]=="GG")
	assert(G.send(c,key,"Как тренируешься?",1))
	var pending: Dictionary=G.state(c)["pending_replies"][key]
	assert(pending["source"]==4 and pending["target"]==a["id"])
	assert(G.send(c,key,"Как улучшить аим?"))
	assert(G.state(c)["pending_replies"][key]["source"]==4,"No reply queue flood")
	var before: Dictionary=social["bonds"].duplicate(true)
	var before_count := G.messages(c,key).size()
	var due := int(pending["due"])
	clock(c,due-1)
	G.tick(c,func(_id): return "ONLINE")
	assert(G.messages(c,key).size()==before_count)
	clock(c,due)
	G.tick(c,func(id): return "SLEEPING" if id==a["id"] else "ONLINE")
	assert(G.messages(c,key).size()==before_count)
	var saved: Dictionary=JSON.parse_string(JSON.stringify(c))
	var link_before: Dictionary=Inbox.state(saved)["bonds"].duplicate(true)
	clock(saved,due+30)
	assert(G.tick(saved,func(_id): return "ONLINE"))
	var reply: Dictionary=G.messages(saved,key).back()
	assert(reply["id"]==a["id"] and reply["event"]=="DISCUSSION" and reply["topic"]=="TRAIN" and reply["reply_to"]["seq"]==4)
	assert(G.state(saved)["pending_replies"].is_empty())
	for member in before:
		for field in ["trust","chemistry","tension","messages"]:
			assert(int(Rules.social(saved)["bonds"][member][field])==int(before[member][field]))
	assert(Inbox.state(saved)["bonds"]==link_before)
	var after_reply_count := G.messages(saved,key).size()
	G.tick(saved,func(_id): return "ONLINE")
	assert(G.messages(saved,key).size()==after_reply_count)
	# A blocked member does not reply or inflate unread counts. Unknown/action
	# prompts are not interpreted as an implicit party operation.
	var ss := Rules.social(saved)
	assert(Inbox.restrict(saved,str(a["id"]),"blocked",true))
	G.mark_read(saved,key)
	clock(saved,due+400)
	assert(G.send(saved,key,"Го FACEIT в пати?"))
	assert(G.state(saved)["pending_replies"].is_empty())
	assert(G.send(saved,key,"Как тренируешься?",1))
	var blocked_due := int(G.state(saved)["pending_replies"][key]["due"])
	clock(saved,blocked_due)
	var blocked_count := G.messages(saved,key).size()
	G.tick(saved,func(_id): return "ONLINE")
	assert(G.messages(saved,key).size()==blocked_count)
	clock(saved,int(G.state(saved)["pending_replies"][key]["expires"]))
	G.tick(saved,func(_id): return "ONLINE")
	assert(G.messages(saved,key).size()==blocked_count and G.state(saved)["pending_replies"].is_empty())
	assert(G.unread(saved,key)==0)
	# Direct memory survives the removal of the visible feed. An explicit
	# recall repeats the true answer, not invented history or relationship XP.
	var id: String=b["id"]
	# This fixture targets the immediate cold-contact path. Ordinary messages
	# to friends are intentionally paced and are covered by deferred-reply tests.
	var was_friend: bool=id in ss["friends"]
	ss["friends"].erase(id)
	assert(D.send_text(saved,ss,id,"Как тренируешься?","ONLINE","",0.0))
	var answer := latest_direct_reply(D.thread_messages(ss,id))
	assert(not answer.is_empty(),"An online cold contact must return an immediate reply")
	assert(ss["link_topic_memory"][id]["topics"]["TRAIN"]["ru"]==answer["ru"])
	var old_trust := int(D.bond(ss,id)["trust"])
	ss["dm_threads"].erase(id)
	ss["dialogue_feed"].clear()
	var restored: Dictionary=JSON.parse_string(JSON.stringify(saved))
	clock(restored,D.minute(saved)+1440)
	var rs := Rules.social(restored)
	assert(D.send_text(restored,rs,id,"Напомни, что ты говорил про тренировки?","ONLINE","",0.0))
	var recall := latest_direct_reply(D.thread_messages(rs,id))
	assert(bool(recall.get("recall",false)) and str(recall.get("ru","")).contains(str(answer["ru"])))
	assert(int(D.bond(rs,id)["trust"])==old_trust)
	assert(rs["link_topic_memory"][id]["topics"]["TRAIN"]["ru"]==answer["ru"])
	if was_friend: rs["friends"].append(id)
	assert(M.recall(rs,"npc_unknown","TRAIN",[],D.minute(restored))["ru"].begins_with("Не могу"))
	assert(M.recall(rs,id,"TRAIN",[],D.minute(restored)+M.TTL+1)["ru"].begins_with("Не могу"))
	# New groups have a two-speaker maximum; both replies respect cooldowns.
	var discussion_key := G.create(restored,"Discussion")
	assert(not discussion_key.is_empty())
	assert(Inbox.restrict(restored,str(a["id"]),"blocked",false))
	assert(G.invite(restored,discussion_key,a["id"]) and G.invite(restored,discussion_key,b["id"]))
	# Select a sequence for which both NPCs actually want to participate.
	var choice := int(G.state(restored)["message_seq"])+1
	var personality = preload("res://scripts/npc_chat_personality.gd")
	var found := false
	for candidate in range(choice,choice+10000):
		if posmod((str(candidate)+str(a["id"])+"/second-voice").hash(),100)>=25: continue
		var willing := true
		for member in [a["id"],b["id"]]:
			var traits: Dictionary=personality.traits(str(member))
			var bond: Dictionary=Inbox.state(restored)["bonds"].get(member,{})
			var chance := clampf(0.12+float(traits["sociability"])*0.004+float(bond.get("trust",40))*0.004-float(bond.get("tension",0))*0.005,0.12,0.83)
			if float(posmod((discussion_key+str(member)+str(candidate)+"/willing").hash(),1000))/1000.0>=chance:
				willing=false
				break
		if willing:
			choice=candidate
			found=true
			break
	if not found:
		push_error("No deterministic two-speaker fixture found")
		quit(1)
		return
	while int(G.state(restored)["message_seq"])<choice-1: G.append(restored,discussion_key,{"id":"you","text":"fixture","at":D.minute(restored)})
	assert(G.send(restored,discussion_key,"Как улучшить аим?"))
	var job: Dictionary=G.state(restored)["pending_replies"][discussion_key]
	clock(restored,int(job["due"]))
	assert(G.tick(restored,func(member): return "ONLINE" if member==a["id"] else "SLEEPING"))
	assert(G.state(restored)["pending_replies"][discussion_key]["turn"]==1)
	clock(restored,int(job["due"])-1)
	var waiting_count := G.messages(restored,discussion_key).size()
	G.tick(restored,func(_member): return "ONLINE")
	assert(G.messages(restored,discussion_key).size()==waiting_count)
	clock(restored,int(job["due"]))
	assert(G.tick(restored,func(_member): return "ONLINE"))
	var end := G.messages(restored,discussion_key)
	assert(end.back()["id"]==b["id"] and end.back()["reply_to"]["seq"]==end[-2]["seq"])
	assert(end.back()["ru"]!=end[-2]["ru"] and G.state(restored)["pending_replies"].is_empty())
	print("PASS LINK conversation quality: legacy migration, bounded contextual group replies, two speakers, blocking, save/load, truthful DM memory")
	quit()
