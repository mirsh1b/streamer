extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const D = preload("res://scripts/social_dialogue.gd")
const Chat = preload("res://scripts/npc_chat_personality.gd")

func _initialize() -> void:
	for lang in ["en", "ru"]:
		var seen := {}
		for intent in D.INTENTS:
			for variant in range(512):
				var line := D.render(intent, variant, lang)
				assert(not seen.has(line), "Duplicate dialogue: " + line)
				seen[line] = true
		assert(seen.size() == 6144)
	var c := Data.fresh_career()
	var s := Rules.social(c)
	var id := "npc_0000"
	var value := D.bond(s, id)
	assert(D.contact(c, s, id, "PRAISE"))
	assert(int(value["trust"]) == 42)
	assert(not D.contact(c, s, id, "PRAISE"))
	c["calendar"] = {"minute": 600}
	assert(D.contact(c, s, id, "TACTICS"))
	assert(int(value["chemistry"]) == 2)
	D.on_match(c, s, id, {"won": false, "player_rating": 0.6}, {"role_conflict": true, "stress": 5.0}, {})
	assert(int(value["tension"]) >= 10)
	c["calendar"]["minute"] = 720
	assert(D.contact(c, s, id, "APOLOGY"))
	assert(int(value["tension"]) == 0)
	var previous := s["dialogue_feed"].size()
	Rules.set_restriction(c, id, "muted", true)
	assert(D.emit(c, s, id, "WIN", "MATCH").is_empty())
	assert(s["dialogue_feed"].size() == previous)
	Rules.set_restriction(c, id, "blocked", true)
	assert(not D.can_contact(c, s, id))
	for entry in s["dialogue_feed"]:
		assert(entry["id"] != id)
	var other := "npc_0001"
	assert(not D.party_reply(c, s, other, false, false))
	c["calendar"]["minute"] = 750
	assert(D.party_reply(c, s, other, true, false))
	for i in range(200):
		D.emit(c, s, other, "WIN", "MATCH")
	assert(s["dialogue_feed"].size() == 160)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Rules.social(restored)["dialogue_feed"].size() == 160)
	var deko := "npc_900002"
	var z := "npc_0035"
	assert(D.style(deko)=="IMPULSIVE" and D.style(z)=="CALM")
	assert(D.send_text(c,s,deko,"го фейсит?","IN TOURNAMENT","Test Cup",0.0))
	assert(s["dialogue_feed"][0]["reply"]["ru"].contains("Test Cup"))
	assert(s["dialogue_feed"][1]["text"]=="го фейсит?")
	assert(D.send_text(c,s,z,"го фейсит?","IN TOURNAMENT","Test Cup",0.0))
	assert(s["dialogue_feed"][0]["reply"]["ru"]!=s["dialogue_feed"][2]["reply"]["ru"])
	assert(D.send_text(c,s,deko,"привет","ONLINE","",0.0))
	assert(not D.send_text(c,s,id,"привет","ONLINE","",0.0))
	var chat_save: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(D.message_text(chat_save["faceit_social"]["dialogue_feed"][1],"ru")=="привет")
	assert(Chat.topic("го фейсит?")=="PLAY")
	assert(Chat.topic("сорян")=="APOLOGY")
	for i in range(200):
		D.emit(c,s,other,"WIN","MATCH")
	assert(D.thread_messages(s,deko).size()==4)
	for i in range(40):
		assert(D.send_text(c,s,deko,"го фейсит?","IN TOURNAMENT","Test Cup",0.0))
	assert(D.thread_messages(s,deko).size()==60)
	assert(s["dialogue_feed"].size()==160)
	Rules.set_restriction(c,deko,"blocked",true)
	assert(not s["dm_threads"].has(deko))
	print("PASS: 6144 distinct legacy lines, direct text, named styles, busy replies, block and persistence")
	quit()
