extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const D = preload("res://scripts/social_dialogue.gd")
const P = preload("res://scripts/social_message_policy.gd")

func drain_friend_queue(c: Dictionary, s: Dictionary, id: String) -> void:
	var status_for := func(_contact: String) -> String: return "ON BREAK"
	var context_for := func(contact: String) -> Dictionary:
		return Rules.inbox_context(c,s,contact)
	for hour in range(15,22):
		c["calendar"]["minute"] = hour*60
		D.tick(c,s,status_for,context_for)
		var pending: Dictionary = s.get("delayed_dm",{})
		if not pending.has(id): return
	assert(not s.get("delayed_dm",{}).has(id),"Friend inbox must resolve today's queued messages")

func _initialize() -> void:
	var c := Data.fresh_career()
	c["elo"]=600
	var id := "npc_0999"
	var star := {"id":id,"name":"Old teammate","elo":800,"skill":35.0,"matches":0,"career_life":{"club":"","mix":""},"development":{"age":23}}
	c["faceit_players"]=[star]
	var s := Rules.social(c)
	s["friends"].append(id)
	s["friend_links"][id]=D.new_friend_link(c,s,id,"REQUEST")
	var bond := D.bond(s,id)
	bond["trust"]=85
	c["day"]=120
	assert(D.friendship(c,s,id)["level"]==1,"Age alone must not grant a close friendship")
	c["day"]=2
	for day in range(2,17):
		c["day"]=day
		c["calendar"]={"minute":600}
		assert(D.send_text(c,s,id,"Привет, как дела?","ONLINE","",0.0,{},Rules.inbox_context(c,s,id)))
		c["calendar"]["minute"]=720
		assert(D.send_text(c,s,id,"Как ты тренируешься?","ONLINE","",0.0,{},Rules.inbox_context(c,s,id)))
		assert(D.friendship(c,s,id)["contact_days"]==day-1,"Only a reciprocal day counts")
		c["calendar"]["minute"]=840
		assert(D.send_text(c,s,id,"Привет","SLEEPING","",0.0,{},Rules.inbox_context(c,s,id)))
		drain_friend_queue(c,s,id)
		assert(D.friendship(c,s,id)["contact_days"]==day-1,"Only a reciprocal day counts; ignored messages do not count")
	assert(D.friendship(c,s,id)["contact_days"]==15)
	c["day"]=100
	D.remember_friendship(c,s,id)
	assert(D.friendship(c,s,id)["level"]==4)
	star["elo"]=4000
	star["career_life"]["club"]="TEST_PRO"
	assert(P.attention_chance(Rules.inbox_context(c,s,id),bond)==1.0)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(D.friendship(restored,Rules.social(restored),id)["level"]==4)
	var ordinary := {"friend":true,"friend_active":true,"friend_level":1}
	var old := Rules.inbox_context(c,s,id)
	var low := 0
	var high := 0
	var busy := 0
	for hour in range(3000):
		var now := hour*60
		low += int(P.allow_reply(id,"OFFLINE",now,[],bond,ordinary))
		high += int(P.allow_reply(id,"OFFLINE",now,[],bond,old))
		busy += int(P.allow_reply(id,"IN TOURNAMENT",now,[],bond,old))
		assert(not P.allow_reply(id,"IN MATCH",now,[],bond,old))
		assert(not P.allow_reply(id,"SLEEPING",now,[],bond,old))
	assert(high>low*1.6 and high<900 and busy<high)
	var mixed_old := 0
	var mixed_normal := 0
	for day in range(100,1100):
		c["day"]=day
		mixed_old += int(Rules.mixed_friend_day(c,s,id))
	var link: Dictionary=s["friend_links"][id]
	link["earned_level"]=1
	link["contact_days"]=0
	for day in range(100,1100):
		c["day"]=day
		mixed_normal += int(Rules.mixed_friend_day(c,s,id))
	assert(mixed_old>mixed_normal+150 and mixed_old<750)
	link["earned_level"]=4
	bond["tension"]=65
	assert(not D.friendship(c,s,id)["active"])
	assert(not Rules.mixed_friend_day(c,s,id))
	bond["tension"]=0
	var prior := int(bond["trust"])
	D.on_match(c,s,id,{"won":false,"player_rating":0.4},{},star)
	assert(int(bond["trust"])>=prior)
	var removed := false
	for i in range(20):
		removed=P.penalize_spam(bond,i,25,true,true,4)
		if removed:
			break
	assert(removed,"Old friends can still end a friendship over spam")
	P.end_friendship(s,id,D.minute(c),bond)
	assert(D.friendship(c,s,id)["level"]==0)
	s["friends"].append(id)
	s["friend_links"][id]=D.new_friend_link(c,s,id,"REQUEST")
	assert(D.friendship(c,s,id)["level"]==1)
	print("PASS: longtime friend survives 600 to 4000 Elo gap; offline replies ",low," -> ",high," / 3000; tournament replies ",busy,"; mixed party days ",mixed_normal," -> ",mixed_old," / 1000; persistence and anti-spam")
	quit()
