extends SceneTree
const V=preload("res://scripts/link_chat_voice.gd")
const P=preload("res://scripts/link_chat_pacing.gd")
const C=preload("res://scripts/link_channel_store.gd")
const G=preload("res://scripts/link_group_store.gd")
const D=preload("res://scripts/social_dialogue.gd")
const R=preload("res://scripts/faceit_rules.gd")

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	assert(V.VOICES.size()==8 and V.EVENTS.size()==14)
	for lang in ["ru"]:
		var seen := {}
		for tone in V.VOICES:
			for event in V.EVENTS:
				for n in range(V.VARIANTS_PER_PAIR):
					var line := V.render(event,tone,n,lang)
					assert(not seen.has(line),"Duplicate: "+line)
					assert(line.length()<=300)
					seen[line]=true
		assert(seen.size()==114688)
		print("PASS unique "+lang+" messages: "+str(seen.size()))
	var short_reactions := {}
	for tone in V.VOICES:
		for idx in range(2):
			for text in str(V.MATCH_ANGLE[tone][idx]).split("|"):
				assert(not short_reactions.has(text))
				short_reactions[text]=true
	assert(short_reactions.size()==32)
	assert(V.render("WIN","CALM",0,"en")==V.render("WIN","CALM",0,"ru"))
	assert(D.message_text({"voice":{"ru":"generic"},"reply":{"ru":"specific"}},"ru")=="specific")
	var c := {}
	for i in range(16):
		var room := "elo:%d"%i
		assert(P.allowed(c,room,"npc_%d"%i,i*30))
		P.record(c,room,"npc_%d"%i,"m%d"%i,i*30)
	assert(not P.allowed(c,"elo:other","npc_new",480))
	assert(not P.allowed(c,"group:1","npc_15",480))
	for i in range(8):
		assert(P.allowed(c,"group:%d"%i,"new_%d"%i,480+i*30))
		P.record(c,"group:%d"%i,"new_%d"%i,"g%d"%i,480+i*30)
	assert(not P.allowed(c,"group:9","other",720))
	assert(P.allowed(c,"group:9","other",1440))
	assert(P.seen(c,"m0"))
	var a := V.match_message("npc_0999","m",{"team":1},{"map":"MIRAGE","our_score":16,"enemy_score":14,"won":true})
	assert(a["event"]=="CLOSE_LOSS" and str(a["ru"]).contains("14:16"))
	assert(a==V.match_message("npc_0999","m",{"team":1},{"map":"MIRAGE","our_score":16,"enemy_score":14,"won":true}))
	var career := {"player_name":"Probe","day":1,"calendar":{"minute":600}}
	var s := R.social(career)
	var id := "npc_0999"
	var rel := D.bond(s,id)
	var before := int(rel["trust"])
	s["last_match_message"]=600
	assert(D.on_match(career,s,id,{"won":true,"player_rating":1.5},{},{}).is_empty())
	assert(int(rel["trust"])>before,"Chat cooldown must not skip relationship progression")
	var msg := D.emit(career,s,id,"CHECKIN","FRIEND")
	assert(msg.has("voice") and not msg.has("reply"))
	assert(D.message_text(msg,"ru")==msg["voice"]["ru"])
	var restored: Dictionary=JSON.parse_string(JSON.stringify(career))
	assert(D.message_text(R.social(restored)["dialogue_feed"][0],"ru")==msg["voice"]["ru"])
	print("PASS LINK voice, real score perspective, daily budgets, shared cooldown, relationship parity, persistence")
	quit()
