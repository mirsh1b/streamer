extends RefCounted

# Career-local group rooms. Access is derived from the primary FACEIT account
# and the current contract, never from browser state or an editable UI label.
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Special = preload("res://scripts/special_npc.gd")
const Voice = preload("res://scripts/link_chat_voice.gd")
const Pacing = preload("res://scripts/link_chat_pacing.gd")
const ROOMS := ["elo:2000","elo:3000","tier:T3","tier:T2","tier:T1"]
const MAX_GROUPS := 12
const MAX_MEMBERS := 12
const MAX_POSTS := 120

static func state(c: Dictionary) -> Dictionary:
	if not c.get("link_groups") is Dictionary: c["link_groups"]={}
	var s: Dictionary=c["link_groups"]
	for key in ["groups","history","last_npc"]:
		if not s.get(key) is Dictionary: s[key]={}
	if not s.get("next_id") is int and not s.get("next_id") is float: s["next_id"]=1
	return s

static func registered(c: Dictionary) -> bool:
	return bool(c.get("link_channels",{}).get("registered",false))

static func club_tier(c: Dictionary, tag: String) -> String:
	if tag.is_empty(): return ""
	var value: Variant=c.get("club_market",{}).get("clubs",{}).get(tag,{}).get("tier",-1)
	if (value is int or value is float) and int(value)>=0 and int(value)<3: return ["T3","T2","T1"][int(value)]
	var tier := str(c.get("living_world",{}).get("clubs",{}).get(tag,{}).get("tier",""))
	return tier if tier in ["T3","T2","T1"] else ""

static func team_key(c: Dictionary) -> String:
	var pro: Dictionary=c.get("pro_career",{})
	var deal: Dictionary=pro.get("contract",{})
	var tag := str(deal.get("tag",""))
	if not tag.is_empty() and int(c.get("day",1))<int(deal.get("end",2147483647)): return "team:"+tag
	var amateur: Dictionary=pro.get("amateur",{})
	if not amateur.is_empty() and not str(amateur.get("name","")).is_empty():
		var ids: Array=amateur.get("roster",[]).duplicate()
		ids.sort()
		return "team:amateur:"+str([amateur["name"],ids]).sha256_text().left(20)
	return ""

static func player_tier(c: Dictionary) -> String:
	var key := team_key(c)
	if key.is_empty() or key.begins_with("team:amateur:"): return ""
	var tier := club_tier(c,key.trim_prefix("team:"))
	return tier if not tier.is_empty() else str(c.get("pro_career",{}).get("contract",{}).get("tier",""))

static func team_member(c: Dictionary, key: String, p: Dictionary) -> bool:
	if key.is_empty() or key!=team_key(c): return false
	if key.begins_with("team:amateur:"):
		return str(p.get("id","")) in c.get("pro_career",{}).get("amateur",{}).get("roster",[])
	return str(p.get("career_life",{}).get("club",""))==key.trim_prefix("team:")

static func allowed(c: Dictionary, key: String) -> bool:
	if not registered(c) or key.is_empty(): return false
	if key in ROOMS:
		if key.begins_with("elo:"): return int(Accounts.value(c,"main","elo",0))>=int(key.trim_prefix("elo:"))
		return player_tier(c)==key.trim_prefix("tier:")
	if key.begins_with("team:"): return key==team_key(c)
	return key.begins_with("group:") and state(c)["groups"].has(key)

static func invite_reason(c: Dictionary, id: String) -> String:
	if not registered(c) or id=="you" or id.begins_with("npc_alt_") or not Rules.is_friend(c,id): return "NOT FRIEND"
	var p := Rules.contact_profile(c,id)
	if p.is_empty() or p.has("retired_day") or Rules.is_blocked(c,id) or Rules.is_muted(c,id) or not Rules.can_message(c,id): return "UNAVAILABLE"
	var bond: Dictionary=Rules.social(c).get("bonds",{}).get(id,{})
	return "DECLINED" if int(bond.get("trust",40))<35 or int(bond.get("tension",0))>=60 else ""

static func create(c: Dictionary, raw: String) -> String:
	var name := raw.strip_edges()
	var s := state(c)
	if not registered(c) or name.length()<2 or name.length()>32 or s["groups"].size()>=MAX_GROUPS: return ""
	for i in range(name.length()):
		if name.unicode_at(i)<32 or name.unicode_at(i) in [127,0x2028,0x2029,0x202d,0x202e]: return ""
	for group in s["groups"].values():
		if str(group.get("name","")).nocasecmp_to(name)==0: return ""
	var serial := maxi(1,int(s["next_id"]))
	while s["groups"].has("group:%d"%serial): serial+=1
	var key := "group:%d"%serial
	s["next_id"]=serial+1
	s["groups"][key]={"name":name,"members":[],"created":int(c.get("day",1))}
	return key

static func invite(c: Dictionary, key: String, id: String) -> bool:
	if not key.begins_with("group:") or not allowed(c,key) or not invite_reason(c,id).is_empty(): return false
	var members: Array=state(c)["groups"][key]["members"]
	if id in members or members.size()>=MAX_MEMBERS-1: return false
	members.append(id)
	return true

static func remove(c: Dictionary, key: String, id: String) -> bool:
	if not key.begins_with("group:") or not allowed(c,key): return false
	var members: Array=state(c)["groups"][key]["members"]
	if not id in members: return false
	members.erase(id)
	return true

static func delete(c: Dictionary, key: String) -> bool:
	if not key.begins_with("group:") or not allowed(c,key): return false
	var s := state(c)
	s["groups"].erase(key)
	s["history"].erase(key)
	s["last_npc"].erase(key)
	return true

static func signature(c: Dictionary, key: String) -> String:
	var s := state(c)
	var history: Array=s["history"].get(key,[]) if allowed(c,key) else []
	var last: Dictionary=history.back() if not history.is_empty() else {}
	return str([registered(c),key,allowed(c,key),team_key(c),player_tier(c),int(Accounts.value(c,"main","elo",0)),history.size(),last.get("at",0),last.get("match_id",""),last.get("text","")])

static func messages(c: Dictionary, key: String) -> Array:
	return state(c)["history"].get(key,[]) if allowed(c,key) else []

static func append(c: Dictionary, key: String, entry: Dictionary) -> void:
	var s := state(c)
	var rows: Array=s["history"].get(key,[])
	rows.append(entry)
	while rows.size()>MAX_POSTS: rows.pop_front()
	s["history"][key]=rows

static func send(c: Dictionary, key: String, raw: String) -> bool:
	var value := raw.strip_edges()
	if not allowed(c,key) or value.is_empty() or value.length()>300: return false
	var stamp := (int(c.get("day",1))-1)*1440+int(c.get("calendar",{}).get("minute",0))
	var rows := messages(c,key)
	if not rows.is_empty() and rows.back().get("id","")=="you" and rows.back().get("text","")==value and int(rows.back().get("at",-1))==stamp: return false
	append(c,key,{"id":"you","name":str(c["link_channels"]["nickname"]),"text":value,"at":stamp,"kind":"PLAYER"})
	return true

# Bounded, deterministic NPC activity from actual settled matches. Do not
# consume simulation RNG, reveal alternate owners or invent real-person quotes.
static func observe(c: Dictionary, match_id: String, result: Dictionary, people: Dictionary, day: int, minute: int) -> bool:
	if match_id.is_empty() or Pacing.seen(c,match_id) or posmod((match_id+"/link-groups").hash(),100)>=8: return false
	var s := state(c)
	var team := team_key(c)
	var stamp := (day-1)*1440+clampi(minute,0,1439)
	var candidates := {}
	for row in result.get("scoreboard",[]):
		if not row is Dictionary: continue
		var id := str(row.get("id",""))
		if not id.begins_with("npc_") or id.begins_with("npc_alt_") or not people.has(id) or Special.is_identity(id): continue
		var p: Dictionary=people[id]
		if p.has("public_handle") or p.has("reference_stats") or bool(p.get("streamer_pack",false)) or p.has("retired_day") or int(row.get("team",-1)) not in [0,1] or str(row.get("name","")).is_empty(): continue
		var keys: Array=[]
		for limit in [2000,3000]:
			if not bool(p.get("faceit_no_account",false)) and int(p.get("elo",0))>=limit: keys.append("elo:%d"%limit)
		var tier := club_tier(c,str(p.get("career_life",{}).get("club","")))
		if not tier.is_empty(): keys.append("tier:"+tier)
		if team_member(c,team,p): keys.append(team)
		for key in s["groups"]:
			if id in s["groups"][key]["members"]: keys.append(key)
		for key in keys:
			if not Pacing.allowed(c,key,id,stamp): continue
			if not candidates.has(key): candidates[key]=[]
			candidates[key].append(row)
	# Prefer private rooms when a real member has something to say. Otherwise
	# rotate ranked rooms deterministically; never broadcast the same match.
	var keys: Array=candidates.keys()
	keys.sort_custom(func(a,b):
		var pa := Pacing.lane(str(a))=="private"
		var pb := Pacing.lane(str(b))=="private"
		if pa!=pb: return pa
		return (match_id+str(a)).hash()<(match_id+str(b)).hash())
	for key in keys:
		var history: Array=s["history"].get(key,[])
		if history.any(func(old): return old.get("match_id","")==match_id): continue
		var rows: Array=candidates[key]
		var row := Voice.select_author(rows,match_id+str(key))
		var id := str(row["id"])
		var line := Voice.match_message(id,match_id,row,result)
		line.merge({"id":id,"name":str(row["name"]),"at":stamp,"kind":"NPC","match_id":match_id})
		append(c,str(key),line)
		s["last_npc"][key]=stamp
		Pacing.record(c,str(key),id,match_id,stamp)
		return true
	return false
