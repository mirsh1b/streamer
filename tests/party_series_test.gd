extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Sessions = preload("res://scripts/party_sessions.gd")
const Series = preload("res://scripts/party_series.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	Accounts.sign_in(c,"main")
	var id: String = Rules.STARTER_FRIENDS[0]
	var p := Accounts.owner(c,id)
	p["elo"] = c["elo"]
	var social := Rules.social(c)
	Dialogue.bond(social,id)["trust"] = 85
	var party: Array = [id]
	var found := false
	for day in range(1,40):
		c["day"] = day
		for minute in range(480,1200,30):
			c["calendar"] = {"minute":minute}
			if Rules.presence(c,id) != "ONLINE" or Series.capacity(c,id,Dialogue.minute(c),2)<2: continue
			if Sessions.start_now(c,id,party,2):
				found = true
				break
		if found: break
	assert(found,"could not find a consenting friend with two available games")
	var s := Sessions.state(c)
	assert(Series.active(s)[id]["target"]==2)
	assert(not Sessions.start_now(c,id,party,4),"same-day reroll")
	Sessions.record_match(c,party,true)
	assert(Series.active(s)[id]["played"]==1)
	var now := Dialogue.minute(c)
	Activity.ledger(p)["until"] = now+15
	Sessions.tick(c,party)
	assert(party==[id] and Series.active(s).has(id))
	assert(Sessions.break_wait_possible(c,party))
	var before := int(social["dialogue_serial"])
	c["calendar"]["minute"] += 15
	Sessions.tick(c,party)
	assert(int(social["dialogue_serial"])==before+1)
	assert(Dialogue.message_text(social["dialogue_feed"][0],"ru").contains("перерыва"))
	Sessions.tick(c,party)
	assert(int(social["dialogue_serial"])==before+1)
	assert(Series.active(s)[id]["played"]==1)
	assert(JSON.parse_string(JSON.stringify(s))["series"][id]["target"]==2)
	Sessions.record_match(c,[],true)
	assert(Series.active(s)[id]["played"]==1)
	Sessions.record_match(c,party,true)
	Sessions.tick(c,party)
	assert(party.is_empty() and not Series.active(s).has(id))
	assert(Dialogue.message_text(social["dialogue_feed"][0],"en").contains("agreed games done"))
	assert(not Sessions.start_now(c,id,[id],2))
	# Accepted scheduled invitations must create the series before queue entry.
	s["plans"][id] = {"at":Dialogue.minute(c),"expires":Dialogue.minute(c)+90,"target":2,"notified":true}
	Sessions.resolve_plan(c,id,true)
	assert(Series.active(s).has(id) and not s["plans"].has(id))
	Series.active(s).erase(id)
	s["plans"][id] = {"at":Dialogue.minute(c),"expires":Dialogue.minute(c)+90,"target":2,"notified":true}
	Sessions.resolve_plan(c,id,false)
	assert(not s["plans"].has(id) and not Series.active(s).has(id))
	# Match counts are historical statistics, not a series eligibility gate.
	var before_capacity := Series.capacity(c,id,Dialogue.minute(c),4)
	var ledger := Activity.ledger(p)
	ledger["days"][str(c["day"])] = 100
	ledger["weeks"][str(Activity.week(int(c["day"])))] = 1000
	assert(Series.capacity(c,id,Dialogue.minute(c),4)==before_capacity,"match statistics must not impose removed quotas")
	# The actual remaining time window still constrains voluntary agreements.
	var last_minute := (int(c["day"])-1)*1440+1439
	assert(Series.capacity(c,id,last_minute,4)==0,"less than one match of scheduled time remains")
	print("PASS real consent, two-game series, rest and unique ready message, save format, completion, schedule cap without match quotas")
	quit()
