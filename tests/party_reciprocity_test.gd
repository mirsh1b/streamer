extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Memory = preload("res://scripts/party_reciprocity.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")

func _initialize() -> void:
	var s := {}
	var bond := {"trust":60,"chemistry":20,"tension":0}
	assert(Memory.chance(s,"npc",10,bond,70)==0.0)
	for i in range(50): Memory.record(s,"npc","outgoing",1)
	assert(Memory.recent(s,"npc","outgoing",2)==1)
	assert(Memory.chance(s,"npc",2,bond,70)==0.0)
	Memory.record(s,"npc","outgoing",2)
	assert(Memory.chance(s,"npc",2,bond,70)==0.0)
	var first := Memory.chance(s,"npc",3,bond,70)
	assert(first>0.0)
	for day in range(3,8):
		Memory.record(s,"npc","outgoing",day)
		Memory.record(s,"npc","played",day)
	var stronger := Memory.chance(s,"npc",8,bond,70)
	assert(stronger>first and stronger<=0.30)
	assert(Memory.chance(s,"npc",8,{"trust":60,"tension":80},70)==0.0)
	assert(Memory.chance(s,"npc",8,bond,10)<stronger)
	Memory.record(s,"npc","declined",8)
	assert(Memory.chance(s,"npc",9,bond,70)<stronger)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(s))
	assert(is_equal_approx(Memory.chance(restored,"npc",9,bond,70),Memory.chance(s,"npc",9,bond,70)))
	Memory.prune(restored,40)
	assert(restored["party_reciprocity"].is_empty())
	print("PASS reciprocal memory: spam guard, growing interest, personality, tension, rejection, decay, JSON")

	var c := Data.fresh_career()
	World.ensure_world(c)
	var id: String = Rules.STARTER_FRIENDS[0]
	var state := Rules.social(c)
	Accounts.owner(c,id)["elo"]=int(c["elo"])
	var available_days := 0
	for day in range(1,20):
		c["day"]=day
		for minute in range(480,1440,60):
			c["calendar"]={"minute":minute}
			if not Rules.party_invite_reason(c,id).is_empty(): continue
			assert(Rules.request_party(c,id,true,false,false)=="PARTY INVITATION ACCEPTED")
			available_days+=1
			break
		if available_days>=5: break
	assert(available_days==5,"Could not build real invitation history")
	assert(Memory.recent(state,id,"outgoing",int(c["day"]))==5)
	Dialogue.bond(state,id)["trust"]=75
	Dialogue.bond(state,id)["chemistry"]=35
	var start_day := int(c["day"])+1
	var received := false
	for day in range(start_day,start_day+18):
		c["day"]=day
		for minute in range(480,1440,120):
			c["calendar"]={"minute":minute}
			assert(not Rules.process_reciprocal_invite(c,[id,id,id,id]))
			if Rules.process_reciprocal_invite(c):
				assert(id in state["invites"] and state["reciprocal_offers"].has(id))
				assert(Rules.party_accept_reason(c,id).is_empty())
				assert(not Rules.process_reciprocal_invite(c),"Same tick duplicate")
				assert(Rules.consume_invite(c,id,true,true))
				assert(int(state["invite_cooldown"][id])>=day+2)
				assert(not Rules.process_reciprocal_invite(c),"Same day duplicate")
				received=true
				break
		if received: break
	assert(received,"Active friend never returned an invitation")
	assert(Memory.recent(state,id,"incoming",int(c["day"]))==1)
	assert(Memory.recent(state,id,"accepted",int(c["day"]))==1)
	# Registration is paid; supply exactly the fee without bypassing the debit.
	c["pro_career"]["balance"]=100
	assert(Accounts.create(c,"ReciprocityAlt"))
	assert(int(c["pro_career"]["balance"])==0)
	assert(Rules.social(c)["party_reciprocity"].is_empty())
	assert(Accounts.switch(c,"main"))
	state=Rules.social(c)
	assert(Memory.recent(state,id,"outgoing",int(c["day"]))>0)
	Rules.set_restriction(c,id,"blocked",true)
	assert(not state["party_reciprocity"].has(id))
	assert(not Rules.process_reciprocal_invite(c))
	print("PASS reciprocal real career: outgoing requests, autonomous invitation, acceptance, cooldown, account isolation, blocking")
	quit()
