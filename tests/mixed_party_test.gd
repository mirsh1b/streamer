extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Sim = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	# Start a generated test world without the unrelated 2300-map prologue.
	c["day"] = 2
	World.ensure_world(c)
	c["elo"] = 3500
	var id := "npc_0000"
	var s := Rules.social(c)
	var p := Accounts.owner(c,id)
	p["elo"] = 1039
	assert(not Rules.validate_party(c,[id]).is_empty(), "Cold starter friendship is not an exception.")
	Dialogue.bond(s,id)["trust"] = 90
	s["shared_matches"][id] = {"played":30,"wins":15,"recent":[]}
	var allowed := 0
	var allowed_day := -1
	var denied_day := -1
	for day in range(1,61):
		c["day"] = day
		if Rules.validate_party(c,[id]).is_empty():
			allowed += 1
			allowed_day = day
		else:
			denied_day = day
	assert(allowed >= 5 and allowed <= 35, "Mixed sessions must be occasional: %d" % allowed)
	assert(allowed_day > 0 and denied_day > 0)
	print("AFTER: 3500 ELO vs ",p["elo"]," ELO; trusted friend; days allowed: ",allowed,"/60")
	c["day"] = denied_day
	assert(World.make_lobby(c,[id],"MIRAGE",42).is_empty())
	c["day"] = allowed_day
	assert(Rules.mixed_friend_day(c,s,id))
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Rules.mixed_friend_day(restored,Rules.social(restored),id))
	for i in range(10):
		assert(Rules.validate_party(c,[id]).is_empty())
	assert(not Rules.validate_party(c,[id,id]).is_empty())
	var stranger := "npc_0010"
	Accounts.owner(c,stranger)["elo"] = 700
	assert(not Rules.validate_party(c,[stranger]).is_empty())
	Rules.set_restriction(c,id,"blocked",true)
	assert(not Rules.validate_party(c,[id]).is_empty())
	Rules.set_restriction(c,id,"blocked",false)
	# Blocking can remove friendship: restore the accepted link for the lobby test.
	if not id in s["friends"]:
		s["friends"].append(id)
	assert(Rules.validate_party(c,[id]).is_empty())
	# Find a genuinely free time, then take the same invitation and timed
	# matchmaking path used by the UI. No schedule override.
	var ready := false
	for day in range(1,61):
		c["day"] = day
		for hour in range(8,22):
			c["calendar"] = {"minute":hour*60}
			if Rules.validate_party(c,[id]).is_empty() and Rules.presence(c,id)=="ONLINE":
				ready = true
				break
		if ready:
			break
	assert(ready, "No real common free time in 60 days.")
	assert(Rules.request_party(c,id,true,false)=="PARTY INVITATION ACCEPTED")
	var lobby := World.make_lobby(c,[id],"MIRAGE",42,999999)
	assert(not lobby.is_empty() and bool(lobby["mixed_party"]))
	assert(lobby["ours"].size()==5 and lobby["theirs"].size()==5)
	assert(lobby["ours"][1]["id"]==id)
	assert(int(lobby["gain"])-int(lobby["loss"])==20)
	var simulator := Sim.new()
	var result := simulator.simulate_match(c,"MIRAGE",42,lobby)
	assert(int(result["elo_delta"])==int(lobby["gain"] if result["won"] else lobby["loss"]))
	assert(result["rounds"].size()>=13)
	var again := World.rematch(c,lobby,true)
	assert(not again.is_empty() and bool(again["mixed_party"]))
	assert(int(again["gain"])-int(again["loss"])==20)
	World.apply_match(c,lobby,result,false)
	assert(absi(int(result["elo_delta"]))<=19)
	assert(World.reward(1500,1500,true)==25 and World.reward(1500,1500,false)==-25)
	assert(World.reward(1500,1500,true,true)==10 and World.reward(1500,1500,false,true)==-10)
	print("PASS: stable rare friend exceptions, cold/blocked/duplicate rejection, real invitation, timed 5v5 match, rematch, settlement and reduced rating stakes; rounds: ",result["rounds"].size())
	quit()
