extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Sessions = preload("res://scripts/party_sessions.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	Accounts.sign_in(c,"main")
	c["calendar"] = {"minute":480}
	var id: String = Rules.STARTER_FRIENDS[0]
	var social := Rules.social(c)
	var s := Sessions.state(c)
	var p := Accounts.owner(c,id)
	p["elo"] = c["elo"]
	Dialogue.bond(social,id)["trust"] = 85
	var accepted := false
	for day in range(1,12):
		c["day"] = day
		c["calendar"]["minute"] = 480
		if Sessions.schedule(c,id):
			accepted = true
			break
	assert(accepted,"no appointment accepted")
	assert(not Sessions.schedule(c,id),"duplicate appointment")
	var plan: Dictionary = s["plans"][id]
	var at := int(plan["at"])
	c["day"] = floori(float(at)/1440.0)+1
	c["calendar"]["minute"] = posmod(at,1440)-1
	Sessions.tick(c,[])
	assert(not id in social["invites"],"early appointment notification")
	c["calendar"]["minute"] = posmod(at,1440)
	var serial := int(social["dialogue_serial"])
	Sessions.tick(c,[])
	assert(id in social["invites"],"scheduled available friend never invites")
	assert(int(social["dialogue_serial"])==serial+1)
	Sessions.tick(c,[])
	assert(int(social["dialogue_serial"])==serial+1,"duplicate notification")
	assert(Rules.consume_invite(c,id,true,true))
	Sessions.tick(c,[id])
	assert(not s["plans"].has(id))
	print("PASS scheduled consent, availability, single invite, acceptance")
	# Set a real post-match rest ledger without changing the quota or energy.
	var now := Dialogue.minute(c)
	Activity.ledger(p)["until"] = now+15
	assert(Rules.presence(c,id)=="ON BREAK")
	assert(Sessions.break_wait_possible(c,[id]))
	Sessions.tick(c,[id])
	serial = int(social["dialogue_serial"])
	c["calendar"]["minute"] = int(c["calendar"]["minute"])+15
	Sessions.tick(c,[id])
	assert(Rules.presence(c,id) in ["ONLINE",Queue.STATUS],"friend unavailable after fixture rest")
	assert(not Sessions.break_wait_possible(c,[id]))
	assert(int(social["dialogue_serial"])==serial+1)
	Sessions.tick(c,[id])
	assert(int(social["dialogue_serial"])==serial+1)
	print("PASS rest preserved, readiness notification once, no cooldown bypass")
	assert(Sessions.save_stack(c,"After Hours",[id]))
	assert(not Sessions.save_stack(c,"Duplicate",[id]))
	assert(not Sessions.save_stack(c,"Bad",[id,id]))
	Sessions.record_match(c,[id],true)
	Sessions.record_match(c,[],true)
	assert(s["stacks"]["After Hours"]["matches"]==1)
	assert(s["stacks"]["After Hours"]["wins"]==1)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s))
	assert(saved["stacks"]["After Hours"]["members"]==[id])
	Activity.ledger(p)["until"] = Dialogue.minute(c)+15
	var party: Array = []
	assert(Sessions.invite_stack(c,"After Hours",party)==0 and party.is_empty())
	Activity.ledger(p)["until"] = 0
	social["party_cooldown"][id] = 0
	assert(Sessions.invite_stack(c,"After Hours",party)==1 and party==[id])
	assert(Sessions.invite_stack(c,"After Hours",party)==0 and party==[id])
	print("PASS named persistent stack, exact-roster stats, real invitation and cooldown checks")
	var candidates := Sessions.candidates(c,str(p.get("faceit_name",p["name"])),str(p["preferred_role"]))
	assert(candidates.any(func(row): return row["id"]==id))
	Rules.set_restriction(c,id,"blocked",true)
	assert(not Sessions.eligible(c,id))
	assert(Sessions.invite_stack(c,"After Hours",[])==0)
	assert(not Sessions.candidates(c,"","ANY").any(func(row): return row["id"]==id))
	print("PASS teammate discovery and blocked contact exclusion")
	quit()
