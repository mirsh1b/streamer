extends RefCounted

# Public competitive connections are evidence, not inferred friendship.
# Private DM bonds and FACEIT account relationships never enter this graph.
const Identity = preload("res://scripts/identity_link.gd")
const Dossier = preload("res://scripts/identity_pro_dossier.gd")
const Personality = preload("res://scripts/npc_chat_personality.gd")
const Personas = preload("res://scripts/link_profile_personas.gd")
const Inbox = preload("res://scripts/link_private_inbox.gd")
const REACTION_FIELD := "profile_congratulations"
const REACTION_LIMIT := 16
const DISPLAY_LIMIT := 8

static func _dict(raw: Variant) -> Dictionary:
	return raw if raw is Dictionary else {}

static func _integer(raw: Variant) -> int:
	if not (raw is int or raw is float) or not is_finite(float(raw)) or float(raw)!=floorf(float(raw)) or float(raw)<0 or float(raw)>1000000000: return -1
	return int(raw)

static func _people(c: Dictionary) -> Dictionary:
	var people := {}
	var human := Identity.player_author(_dict(c.get("link_channels",{})))
	if not human.is_empty(): people["you"]=human
	for raw in c.get("faceit_players",[]):
		if not raw is Dictionary: continue
		var id := str(raw.get("id",""))
		var identity := Identity.npc_identity(raw,id)
		if identity.is_empty(): continue
		people[id]={"id":id,"name":identity["nickname"],"link_uid":identity["link_uid"],"active":not raw.has("retired_day") and not bool(raw.get("retired",false))}
	for id in _dict(_dict(c.get("npc_generations",{})).get("retired",{})):
		if people.has(id): continue
		var identity := Identity.npc_identity(_dict(c["npc_generations"]["retired"][id]),str(id))
		if not identity.is_empty(): people[id]={"id":id,"name":identity["nickname"],"link_uid":identity["link_uid"],"active":false}
	return people

static func _row(rows: Dictionary,people: Dictionary,id: String) -> Dictionary:
	if not rows.has(id):
		var person: Dictionary=people[id]
		rows[id]={"id":id,"name":person["name"],"active":bool(person.get("active",true)),"together":0,"wins":0,"against":0,"last":0,"last_together":0,"last_against":0,"against_wins":0,"last_team":"","last_opponent_team":"","current":false}
	return rows[id]

# Lazy UI projection. Count each verified retained official map once; an
# opponent is not a rival in the emotional sense, nor is a teammate a friend.
static func public_network(c: Dictionary,id: String) -> Dictionary:
	var result := {"teammates":[],"former":[],"opponents":[],"maps":0}
	var people := _people(c)
	if not people.has(id): return result
	var rows := {}
	var memberships := Dossier.memberships(c)
	var own: Dictionary=memberships.get(id,{})
	if own.get("status")=="ACTIVE":
		for other in memberships:
			if other==id or not people.has(other): continue
			var membership: Dictionary=memberships[other]
			if membership.get("status")=="ACTIVE" and membership.get("team")==own.get("team"):
				var teammate := _row(rows,people,other)
				teammate["current"]=true
				teammate["current_team"]=str(own["team"])
	for game in Dossier.valid_maps(c):
		if _integer(game.get("person_evidence_version"))!=1: continue
		var side := -1
		for player in game["rows"]:
			if player[0]==id:
				side=int(player[2])
				break
		if side<0: continue
		result["maps"]+=1
		var day := int(game["day"])
		var won := (side==0)==(int(game["score_a"])>int(game["score_b"]))
		for player in game["rows"]:
			var other := str(player[0])
			if other==id or not people.has(other): continue
			var row := _row(rows,people,other)
			row["last"]=maxi(int(row["last"]),day)
			if int(player[2])==side:
				row["together"]+=1
				row["wins"]+=int(won)
				if day>=int(row["last_together"]):
					row["last_together"]=day
					row["last_team"]=str(game["a"] if side==0 else game["b"])
			else:
				row["against"]+=1
				row["against_wins"]+=int(won)
				if day>=int(row["last_against"]):
					row["last_against"]=day
					row["last_opponent_team"]=str(game["b"] if side==0 else game["a"])
	for row in rows.values():
		if row["current"]: result["teammates"].append(row)
		elif int(row["together"])>0: result["former"].append(row)
		if int(row["against"])>0: result["opponents"].append(row)
	for kind in ["teammates","former","opponents"]:
		var key := "against" if kind=="opponents" else "together"
		var last_key := "last_against" if kind=="opponents" else "last_together"
		var group: Array=result[kind]
		group.sort_custom(func(a: Dictionary,b: Dictionary):
			if a[key]!=b[key]: return int(a[key])>int(b[key])
			if a[last_key]!=b[last_key]: return int(a[last_key])>int(b[last_key])
			return str(a["id"])<str(b["id"]))
		result[kind]=group.slice(0,DISPLAY_LIMIT)
	return result

# Only the player is allowed to see their own LINK contact/receipt summary.
# No other NPC inbox or private relationship score is made public.
static func personal_contact(c: Dictionary,id: String) -> Dictionary:
	if id=="you" or Identity.uid_for(id).is_empty(): return {}
	var own := Inbox.existing_state(c,"you")
	if own.is_empty(): return {}
	var contacts: Variant=own.get("contacts",[])
	var blocked: Variant=own.get("blocked",[])
	var muted: Variant=own.get("muted",[])
	var summary := Inbox.contact_history(c,"you",id)
	return {"saved":contacts is Array and id in contacts,"blocked":blocked is Array and id in blocked,"muted":muted is Array and id in muted,"sent_read":int(summary["sent_read"]),"received_read":int(summary["received_read"]),"last_message_minute":int(summary["last_message_minute"]),"reciprocal":bool(summary["reciprocal"])}

# Private address book: human's explicitly saved contacts only. A contact
# remains distinct from a friendship or an inferred public social link.
static func saved_contacts(c: Dictionary) -> Array:
	var result: Array=[]
	var own := Inbox.existing_state(c,"you")
	var raw: Variant=own.get("contacts",[])
	if not raw is Array: return result
	var people := _people(c)
	var seen := {}
	for peer in raw:
		if not peer is String or peer=="you" or not people.has(peer) or seen.has(peer): continue
		seen[peer]=true
		var person: Dictionary=people[peer]
		result.append({"id":peer,"name":person["name"],"active":person.get("active",true)})
	result.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["name"]).to_lower()<str(b["name"]).to_lower() if a["name"]!=b["name"] else str(a["id"])<str(b["id"]))
	return result

static func _store(owner: Dictionary,entry: Dictionary) -> void:
	if owner.is_read_only(): return
	var old: Variant=owner.get(REACTION_FIELD,[])
	if not old is Array: return
	for row in old:
		if row is Dictionary and row.get("event")==entry["event"] and row.get("author")==entry["author"]: return
	old.push_front(entry)
	if old.size()>REACTION_LIMIT: old.resize(REACTION_LIMIT)
	owner[REACTION_FIELD]=old

# Called only from the accepted official tournament settlement. Celebration
# is a public in-game gesture, not a private message, social score or bonus.
# The hero never automatically authors a message.
static func celebrate(c: Dictionary,event: Dictionary,day: int,event_key: String,mvp_id: String) -> void:
	if day<1 or event_key.is_empty() or bool(c.get("_world_generation_active",false)) or not bool(event.get("finished",false)): return
	var champion := str(event.get("champion",""))
	if champion.is_empty(): return
	var records := _dict(event.get("award_players",{}))
	var participants := {}
	var senders: Array=[]
	for raw in c.get("faceit_players",[]):
		if not raw is Dictionary: continue
		var id := str(raw.get("id",""))
		var entry := _dict(records.get(id))
		if _integer(_dict(entry.get("clubs",{})).get(champion,0))<=0: continue
		var identity := Identity.npc_author(id,raw)
		if identity.is_empty(): continue
		participants[id]=raw
		senders.append(id)
	var human := _dict(c.get("link_channels",{}))
	if not Identity.player_author(human).is_empty() and _integer(_dict(_dict(records.get("you",{})).get("clubs",{})).get(champion,0))>0:
		participants["you"]=human
	senders.sort()
	for id in participants:
		var eligible: Array=[]
		for peer in senders:
			if peer!=id: eligible.append(peer)
		if eligible.is_empty() or posmod((str(id)+"/public-celebrate/"+event_key).hash(),3)==0: continue
		var recipient: Dictionary=participants[id]
		var owner := recipient
		if id!="you":
			if not Identity.initialize_npc(recipient): continue
			owner=recipient[Identity.FIELD]
		var offset := posmod((str(id)+"/celebrate-peer/"+event_key).hash(),eligible.size())
		var count := mini(2 if id==mvp_id else 1,eligible.size())
		for i in range(count):
			var peer: String=eligible[(offset+i)%eligible.size()]
			var author := Identity.npc_author(peer,participants[peer])
			if author.is_empty(): continue
			var voice := Personas.style(participants[peer],str(Personality.traits(peer).get("style","CALM")))
			var medal: bool = id==mvp_id
			_store(owner,{"event":event_key,"name":str(event.get("name","")),"day":day,"author":peer,"author_name":author["name"],"author_uid":author["link_uid"],"voice":voice,"variant":posmod((peer+"/"+str(id)+"/"+event_key).hash(),3),"mvp":medal})

static func celebrations(owner: Dictionary,today: int) -> Array:
	var result: Array=[]
	var old: Variant=owner.get(REACTION_FIELD,[])
	if not old is Array: return result
	var seen := {}
	for row in old.slice(0,REACTION_LIMIT):
		if not row is Dictionary or not row.get("event") is String or row["event"].is_empty(): continue
		var day := _integer(row.get("day"))
		var author := str(row.get("author",""))
		if day<1 or day>today or author=="you" or Identity.uid_for(author).is_empty() or row.get("author_uid")!=Identity.uid_for(author) or not Identity.valid_name(row.get("author_name")): continue
		var token := str(row["event"])+"/"+author
		if seen.has(token): continue
		seen[token]=true
		result.append(row)
	return result

static func reaction_text(row: Dictionary,language: String) -> String:
	var ru := language=="ru"
	var voice := str(row.get("voice","CALM"))
	var n := posmod(int(row.get("variant",0)),3)
	var variants: Array
	match voice:
		"IMPULSIVE": variants=["Кайф, забрали!","Вот это результат!","Красавчик, с победой!"] if ru else ["Let's go, we won!","What a result!","Great job, congrats!"]
		"ANALYTICAL": variants=["Отличная командная работа.","Хороший результат подготовки.","Сыграли качественно, поздравляю."] if ru else ["Excellent teamwork.","Good result from preparation.","Quality play, congrats."]
		"RESERVED": variants=["С победой.","Хорошо сыграли.","GG, с кубком."] if ru else ["Congrats.","Well played.","GG, nice cup."]
		"COMPETITIVE","AMBITIOUS": variants=["Хорошая победа, дальше больше.","Трофей наш. Держим уровень.","Поздравляю, следующая цель впереди."] if ru else ["Good win, more to come.","Our trophy. Keep the level.","Congrats, next goal ahead."]
		"WARM","LOYAL": variants=["Рад за тебя и ребят!","С победой, спасибо за игру!","Горжусь нашей командой!"] if ru else ["Happy for you and the guys!","Congrats, thanks for the games!","Proud of our team!"]
		_: variants=["Поздравляю с победой.","Хороший командный результат.","Приятно выиграть вместе."] if ru else ["Congratulations on the win.","Good team result.","Nice to win together."]
	return str(variants[n])+(" И с MVP!" if ru else " And congrats on MVP!" ) if bool(row.get("mvp",false)) else str(variants[n])
