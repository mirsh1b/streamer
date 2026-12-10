extends RefCounted

# Career-local LINK identity, public memberships and channel history.
# FACEIT qualifier membership is separate; switching accounts cannot rename old posts.
const Rules = preload("res://scripts/faceit_rules.gd")
const Special = preload("res://scripts/special_npc.gd")
const Groups = preload("res://scripts/link_group_store.gd")
const MAX_POSTS := 100

static func state(c: Dictionary) -> Dictionary:
	if not c.get("link_channels") is Dictionary: c["link_channels"]={}
	var s: Dictionary=c["link_channels"]
	if not s.get("channels") is Dictionary: s["channels"]={}
	if not s.get("last_npc") is Dictionary: s["last_npc"]={}
	if not s.get("nickname") is String or str(s["nickname"]).strip_edges().is_empty():
		s["nickname"]=str(c.get("player_name","ROOKIE")).left(32)
	if not s.get("memberships") is Array: s["memberships"]=[]
	if not s.get("registered") is bool:
		s["registered"]=false
		# Migrate players who already wrote in the first public-chat release.
		for group in Rules.COMMUNITIES:
			var history: Variant=s["channels"].get(group,[])
			if history is Array and history.any(func(row): return row is Dictionary and row.get("id","")=="you"):
				s["registered"]=true
				if not group in s["memberships"]: s["memberships"].append(group)
	return s

static func register(c: Dictionary, raw: String) -> bool:
	var name := raw.strip_edges()
	if name.length()<2 or name.length()>32: return false
	for i in range(name.length()):
		if name.unicode_at(i)<32 or name.unicode_at(i)==127: return false
	var s := state(c)
	s["nickname"]=name
	s["registered"]=true
	return true

static func member(c: Dictionary, group: String) -> bool:
	return group in Rules.COMMUNITIES and group in state(c)["memberships"]

static func set_membership(c: Dictionary, group: String, joined: bool) -> bool:
	var s := state(c)
	if not group in Rules.COMMUNITIES or not bool(s["registered"]): return false
	if joined and not group in s["memberships"]: s["memberships"].append(group)
	elif not joined: s["memberships"].erase(group)
	return true

static func posts(c: Dictionary, group: String) -> Array:
	if not group in Rules.COMMUNITIES: return []
	var channels: Dictionary=state(c)["channels"]
	if not channels.get(group) is Array: channels[group]=[]
	return channels[group]

static func append(c: Dictionary, group: String, entry: Dictionary) -> void:
	var rows := posts(c,group)
	rows.append(entry)
	while rows.size()>MAX_POSTS: rows.pop_front()

static func post(c: Dictionary, group: String, raw: String) -> bool:
	var text := raw.strip_edges()
	if not bool(state(c)["registered"]) or not member(c,group) or text.is_empty() or text.length()>300: return false
	var rows := posts(c,group)
	var at := (int(c.get("day",1))-1)*1440+int(c.get("calendar",{}).get("minute",0))
	if not rows.is_empty() and rows.back() is Dictionary and rows.back().get("id","")=="you" and rows.back().get("text","")==text and int(rows.back().get("at",-1))==at: return false
	append(c,group,{"id":"you","name":state(c)["nickname"],"text":text,"at":at,"kind":"PLAYER"})
	return true

# Deterministic, bounded public chat after actual completed FACEIT matches.
# No new RNG calls in the match engine, no aliases/hidden owners disclosed,
# and no invented statements from reference/pro/streamer identities.
static func observe(c: Dictionary, match_id: String, result: Dictionary, people: Dictionary, day: int, minute: int) -> void:
	Groups.observe(c,match_id,result,people,day,minute)
	if match_id.is_empty() or posmod((match_id+"/link-public").hash(),100)>=8: return
	var eligible: Array=[]
	for row in result.get("scoreboard",[]):
		if not row is Dictionary: continue
		var id := str(row.get("id",""))
		if not id.begins_with("npc_") or id.begins_with("npc_alt_") or not people.has(id) or Special.is_identity(id): continue
		var person: Dictionary=people[id]
		if person.has("public_handle") or person.has("reference_stats") or bool(person.get("streamer_pack",false)) or str(person.get("npc_category","")) not in ["FACEIT","AMATEUR","ROOKIE"]: continue
		if int(row.get("team",-1)) not in [0,1] or str(row.get("name","")).is_empty(): continue
		eligible.append(row)
	if eligible.is_empty(): return
	var author: Dictionary=eligible[posmod((match_id+"/author").hash(),eligible.size())]
	var group := Rules.community_for(str(author["id"]))
	var s := state(c)
	var at := (day-1)*1440+clampi(minute,0,1439)
	if at-int(s["last_npc"].get(group,-10000))<30: return
	for old in posts(c,group):
		if old is Dictionary and old.get("match_id","")==match_id: return
	var a := int(author["team"])==0
	var won := bool(result.get("won",false))==a
	var score := "%d:%d"%[int(result.get("our_score",0)) if a else int(result.get("enemy_score",0)),int(result.get("enemy_score",0)) if a else int(result.get("our_score",0))]
	var map_name := str(result.get("map",""))
	append(c,group,{"id":str(author["id"]),"name":str(author["name"]),"ru":("gg, выиграли " if won else "gg, проиграли ")+map_name+" "+score,"en":("gg, won " if won else "gg, lost ")+map_name+" "+score,"at":at,"kind":"NPC","match_id":match_id})
	s["last_npc"][group]=at

static func message(entry: Dictionary, language: String) -> String:
	return str(entry.get("text",entry.get("ru" if language=="ru" else "en","")))
