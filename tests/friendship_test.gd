extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")

func _meet(c: Dictionary, id: String, elo: int = 720) -> void:
	Accounts.owner(c,id)["elo"] = elo
	var s := Rules.social(c)
	s["shared_matches"][id] = {"played":6,"wins":5,"recent":[],"conflicts":0,"our_rating_sum":7.2,"our_rated":6}
	Dialogue.bond(s,id)["trust"] = 85

func _fixture(id: String, enemy: String, rating: float, conflict: bool = false, won: bool = false) -> Dictionary:
	var rounds: Array = []
	for i in range(20):
		var events: Array = []
		if rating > 1.2:
			events.append({"type":"kill","actor":0,"target":2,"trade":i%3==0})
			if i in [3,7]:
				events.append({"type":"clutch","actor":0,"target":-1})
		rounds.append({"events":events})
	var roster := [{"id":"you","name":"Rookie","elo":650},{"id":id,"name":"Teammate","elo":720}]
	var rival := [{"id":enemy,"name":"Opponent","elo":1000}]
	var board := [{"id":"you","rating":rating,"assists":6 if rating > 1.2 else 1,"kas":17 if rating > 1.2 else 7},{"id":id},{"id":enemy}]
	return {"lobby":{"ours":roster,"theirs":rival,"enemy_avg":1000,"role_plan_ours":{"reactions":{id:{"role_conflict":conflict,"stress":6.0 if conflict else 0.0}}}},"won":won,"map":"MIRAGE","player_rating":rating,"mvp_index":0 if rating>1.2 else 1,"scoreboard":board,"rounds":rounds}

# Requests are now asynchronous. Poll the deterministic inbox during waking
# hours until the real deadline, rather than forcing instant replies.
func _wait_request(c: Dictionary,id: String) -> String:
	var limit := int(c["day"])+Rules.REQUEST_EXPIRY_DAYS+1
	while int(c["day"])<=limit:
		for minute in range(480,1440,60):
			if not c.get("calendar") is Dictionary: c["calendar"]={}
			c["calendar"]["minute"]=minute
			var status := Rules.friend_status(c,id)
			if status!="PENDING": return status
		c["day"]+=1
	return Rules.friend_status(c,id)

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	assert(Accounts.active_id(c) == "main" and int(c["elo"]) == 650)
	var s := Rules.social(c)
	var elite := "npc_0010"
	Accounts.owner(c,elite)["elo"] = 3000
	assert(Rules.friend_request_reason(c,elite).is_empty())
	assert(Rules.friend_interest(c,elite) == 0.0)
	assert(Rules.request_friend(c,elite) == "FRIEND REQUEST SENT")
	assert(not Rules.is_friend(c,elite))
	s["friend_requests"][elite]["roll"] = 0.0
	c["day"] += 1
	assert(Rules.friend_status(c,elite) in ["DECLINED","PENDING"],"An unknown elite may ignore, but must not accept a cold rookie request.")
	assert(not Rules.is_friend(c,elite))
	assert(World.make_lobby(c,[elite],"MIRAGE",42).is_empty())
	s["invites"].append(elite)
	s["invite_expiry"][elite] = int(c["day"])+1
	assert(not Rules.consume_invite(c,elite,true,true))
	s["friends"].append(elite)
	assert(Rules.party_reason(c,elite) == "PARTY ELO GAP TOO LARGE")
	assert(World.make_lobby(c,[elite],"MIRAGE",42).is_empty())
	s["friends"].erase(elite)
	var contact := "npc_0090"
	var enemy := "npc_0091"
	Accounts.owner(c,contact)["elo"] = 720
	Accounts.owner(c,enemy)["elo"] = 1000
	var cold := Rules.friend_interest(c,contact)
	var bad := _fixture(contact,enemy,0.65,true)
	var great := _fixture(contact,enemy,1.65)
	assert(float(Rules.match_impression(c,great)["impact"]) > float(Rules.match_impression(c,bad)["impact"]))
	var poor_career: Dictionary = c.duplicate(true)
	Rules.social(poor_career)["social_offer_count"] = 2
	Rules.after_match(poor_career,bad)
	s["social_offer_count"] = 2
	Rules.after_match(c,great)
	assert(s["shared_matches"][contact]["played"] == 1)
	assert(Rules.friend_interest(c,contact) > cold + 0.12)
	assert(Rules.friend_interest(c,contact) > Rules.friend_interest(poor_career,contact) + 0.12)
	var high_career: Dictionary = c.duplicate(true)
	Accounts.owner(high_career,contact)["elo"] = 3000
	assert(Rules.friend_interest(high_career,contact) > 0.0)
	assert(Rules.friend_interest(high_career,contact) < Rules.friend_interest(c,contact))
	assert(Rules.impression_label(c,contact) == "REMEMBERS YOUR CLUTCH")
	assert(Rules.impression_label(c,enemy) == "RESPECTS YOU AS AN OPPONENT")
	# A good game on the losing side is still enough for a request.
	assert(Rules.request_friend(c,contact) == "FRIEND REQUEST SENT")
	assert(not Rules.is_friend(c,contact))
	assert(Rules.friend_status(c,contact) == "PENDING")
	assert(Rules.request_friend(c,contact) == "REQUEST ALREADY OPEN")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c))
	var request_before: Dictionary = s["friend_requests"][contact]
	var request_after: Dictionary = Rules.social(saved)["friend_requests"][contact]
	# JSON has one number type. Compare the request schema, not Variant types.
	assert(request_before.size() == request_after.size())
	for key in request_before:
		assert(request_after.has(key))
		if key in ["sent", "due", "due_minute", "resolved"]:
			assert(int(request_after[key]) == int(request_before[key]))
		elif key in ["roll", "chance"]:
			assert(is_equal_approx(float(request_after[key]), float(request_before[key])))
		else:
			assert(request_after[key] == request_before[key])
	s["friend_requests"][contact]["roll"] = 0.0
	assert(_wait_request(c,contact)=="FRIEND","Known contact with accepted roll must eventually read the request")
	assert(Rules.is_friend(c,contact))
	assert(s["friend_links"][contact]["source"] == "REQUEST")
	assert(Rules.party_reason(c,contact).is_empty())
	assert(Rules.validate_party(c,[contact,contact]) == "DUPLICATE PLAYER")
	assert(Rules.request_party(c,contact,false,false) == "PLAYER UNAVAILABLE")
	assert(Rules.request_party(c,contact,true,false) == "PARTY INVITE COOLDOWN")
	var reject := "npc_0092"
	_meet(c,reject)
	assert(Rules.request_friend(c,reject) == "FRIEND REQUEST SENT")
	s["friend_requests"][reject]["roll"] = 1.0
	assert(_wait_request(c,reject) in ["DECLINED","EXPIRED"])
	assert(Rules.friend_request_reason(c,reject) == "REQUEST COOLDOWN")
	var ids := ["npc_0093","npc_0094","npc_0095","npc_0096","npc_0097","npc_0098"]
	for id in ids:
		_meet(c,id)
	for i in range(Rules.REQUEST_LIMIT):
		assert(Rules.request_friend(c,ids[i]) == "FRIEND REQUEST SENT")
	assert(Rules.request_friend(c,ids[Rules.REQUEST_LIMIT]) == "DAILY REQUEST LIMIT")
	assert(Rules.cancel_friend(c,ids[0]))
	assert(Rules.friend_request_reason(c,ids[0]) == "REQUEST COOLDOWN")
	Rules.set_restriction(c,ids[1],"blocked",true)
	assert(Rules.friend_status(c,ids[1]).is_empty())
	assert(not Rules.is_friend(c,ids[1]))
	# Secondary FACEIT registration is paid; provision the fixture wallet.
	if not c.get("pro_career") is Dictionary: c["pro_career"]={}
	c["pro_career"]["balance"]=Accounts.REGISTRATION_FEE
	assert(Accounts.create(c,"SocialAlt"))
	assert(int(c["pro_career"]["balance"])==0)
	assert(Rules.social(c)["friends"].is_empty())
	assert(Rules.social(c)["friend_requests"].is_empty())
	assert(Accounts.switch(c,"main"))
	assert(Rules.is_friend(c,contact))
	var legacy := Data.fresh_career()
	World.ensure_world(legacy)
	Accounts.owner(legacy,elite)["elo"] = 3000
	legacy["faceit_social"] = {"friends":["npc_0000",elite],"shared_matches":{elite:{"played":1,"wins":1,"recent":[]}}}
	var migrated := Rules.social(legacy)
	assert("npc_0000" in migrated["friends"] and elite not in migrated["friends"])
	assert(elite in migrated["legacy_contacts"] and migrated["shared_matches"][elite]["played"] == 1)
	# Consent to play again is distinct from friendship and expires.
	var guest := "npc_0101"
	Accounts.owner(legacy,guest)["elo"] = 680
	var opponent := "npc_0102"
	Accounts.owner(legacy,opponent)["elo"] = 1000
	migrated["social_offer_count"] = 2
	Rules.after_match(legacy,_fixture(guest,opponent,1.75))
	migrated["social_offer_count"] = 0
	var rng := RandomNumberGenerator.new()
	for seed in range(256):
		rng.seed = seed
		Rules.maybe_invite(legacy,guest,true,rng)
		if migrated["requeue_offers"].has(guest):
			break
	assert(migrated["requeue_offers"].has(guest))
	assert(not Rules.is_friend(legacy,guest))
	assert(not Rules.party_reason(legacy,guest).is_empty())
	assert(Rules.validate_party(legacy,[guest],guest).is_empty())
	assert(Rules.consume_invite(legacy,guest,true,true))
	assert(not Rules.is_friend(legacy,guest))
	assert(Rules.validate_party(legacy,[guest]).is_empty())
	assert(not World.make_lobby(legacy,[guest],"MIRAGE",42).is_empty())
	legacy["day"] += 1
	assert(not Rules.validate_party(legacy,[guest]).is_empty())
	print("PASS: cold elite rejection, one outstanding match, opponent recognition, response persistence, temporary play-again consent, anti-boosting and isolated accounts.")
	quit()
