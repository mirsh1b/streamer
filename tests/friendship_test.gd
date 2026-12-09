extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")

func _meet(c: Dictionary, id: String, elo: int = 720) -> void:
	var p := Accounts.owner(c,id)
	p["elo"] = elo
	var s := Rules.social(c)
	s["shared_matches"][id] = {"played":6,"wins":5,"recent":[],"conflicts":0,"our_rating_sum":7.2,"our_rated":6}
	Dialogue.bond(s,id)["trust"] = 85

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	assert(Accounts.active_id(c) == "main" and int(c["elo"]) == 650)
	var s := Rules.social(c)
	var elite := "npc_0010"
	_meet(c,elite,3000)
	assert(Rules.friend_request_reason(c,elite) == "ELO GAP TOO LARGE")
	Rules.set_friend(c,elite,true)
	assert(not Rules.is_friend(c,elite))
	assert(World.make_lobby(c,[elite],"MIRAGE",42).is_empty())
	s["invites"].append(elite)
	s["invite_expiry"][elite] = int(c["day"])+1
	assert(not Rules.consume_invite(c,elite,true,true))
	assert(not Rules.is_friend(c,elite))
	# Even an already-established friend cannot smuggle a high-Elo player into a lobby.
	s["friends"].append(elite)
	assert(Rules.party_reason(c,elite) == "PARTY ELO GAP TOO LARGE")
	assert(World.make_lobby(c,[elite],"MIRAGE",42).is_empty())
	s["friends"].erase(elite)
	var contact := "npc_0090"
	Accounts.owner(c,contact)["elo"] = 720
	assert(Rules.friend_request_reason(c,contact) == "PLAY MORE MATCHES TOGETHER")
	_meet(c,contact)
	assert(Rules.request_friend(c,contact) == "FRIEND REQUEST SENT")
	assert(not Rules.is_friend(c,contact))
	assert(Rules.friend_status(c,contact) == "PENDING")
	assert(Rules.request_friend(c,contact) == "REQUEST ALREADY OPEN")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Rules.social(saved)["friend_requests"][contact] == s["friend_requests"][contact])
	# Deterministic fixtures exercise both outcomes, without relying on a random seed's hash.
	s["friend_requests"][contact]["roll"] = 0.0
	c["day"] += 1
	assert(Rules.is_friend(c,contact))
	assert(s["friend_links"][contact]["source"] == "REQUEST")
	assert(Rules.party_reason(c,contact).is_empty())
	assert(Rules.validate_party(c,[contact,contact]) == "DUPLICATE PLAYER")
	assert(Rules.request_party(c,contact,false,false) == "PLAYER UNAVAILABLE")
	assert(Rules.request_party(c,contact,true,false) == "PARTY INVITE COOLDOWN")
	var reject := "npc_0091"
	_meet(c,reject)
	assert(Rules.request_friend(c,reject) == "FRIEND REQUEST SENT")
	s["friend_requests"][reject]["roll"] = 1.0
	c["day"] += 1
	assert(Rules.friend_status(c,reject) == "DECLINED")
	assert(Rules.friend_request_reason(c,reject) == "REQUEST COOLDOWN")
	var ids := ["npc_0092","npc_0093","npc_0094","npc_0095"]
	for id in ids:
		_meet(c,id)
	for i in range(3):
		assert(Rules.request_friend(c,ids[i]) == "FRIEND REQUEST SENT")
	assert(Rules.request_friend(c,ids[3]) == "DAILY REQUEST LIMIT")
	assert(Rules.cancel_friend(c,ids[0]))
	assert(Rules.request_friend(c,ids[0]) == "REQUEST COOLDOWN")
	Rules.set_restriction(c,ids[1],"blocked",true)
	assert(Rules.friend_status(c,ids[1]).is_empty())
	assert(not Rules.is_friend(c,ids[1]))
	assert(Accounts.create(c,"SocialAlt"))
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
	assert(Rules.friend_request_reason(legacy,elite) == "ELO GAP TOO LARGE")
	print("PASS: 650 vs 3000 Elo, actual consent, request persistence, rejection, cooldown, daily limits, party validation, account isolation and legacy migration.")
	quit()
