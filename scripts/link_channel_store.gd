extends RefCounted

# Career-local LINK identity, public memberships and channel history.
# FACEIT qualifier membership is separate; switching accounts cannot rename old posts.
const Rules = preload("res://scripts/faceit_rules.gd")
const Identity = preload("res://scripts/identity_link.gd")
const Special = preload("res://scripts/special_npc.gd")
const Groups = preload("res://scripts/link_group_store.gd")
const Voice = preload("res://scripts/link_chat_voice.gd")
const Pacing = preload("res://scripts/link_chat_pacing.gd")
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
	Identity.initialize_player(s)
	return s

static func register(c: Dictionary, raw: String) -> bool:
	var name := raw.strip_edges()
	if not Identity.valid_name(name): return false
	return Identity.register_player(state(c),name)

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
	var s:=state(c)
	var serial:=int(s.get("public_message_serial",0))+1
	entry["public_seq"]=serial
	s["public_message_serial"]=serial
	rows.append(entry)
	while rows.size()>MAX_POSTS: rows.pop_front()

static func post(c: Dictionary, group: String, raw: String) -> bool:
	var text := raw.strip_edges()
	if not bool(state(c)["registered"]) or not member(c,group) or text.is_empty() or text.length()>300: return false
	var rows := posts(c,group)
	var at := (int(c.get("day",1))-1)*1440+int(c.get("calendar",{}).get("minute",0))
	if not rows.is_empty() and rows.back() is Dictionary and rows.back().get("id","")=="you" and rows.back().get("text","")==text and int(rows.back().get("at",-1))==at: return false
	var author := Identity.player_author(state(c))
	if author.is_empty(): return false
	author.merge({"text":text,"at":at,"kind":"PLAYER"})
	append(c,group,author)
	return true

# Deterministic, bounded public chat after actual completed FACEIT matches.
# No new RNG calls in the match engine, no aliases/hidden owners disclosed,
# and no invented statements from reference/pro/streamer identities.
static func observe(c: Dictionary, match_id: String, result: Dictionary, people: Dictionary, day: int, minute: int) -> void:
	if Groups.observe(c,match_id,result,people,day,minute): return
	if match_id.is_empty() or Pacing.seen(c,match_id) or posmod((match_id+"/link-public").hash(),100)>=8: return
	var at := (day-1)*1440+clampi(minute,0,1439)
	var eligible: Array=[]
	for row in result.get("scoreboard",[]):
		if not row is Dictionary: continue
		var id := str(row.get("id",""))
		if not id.begins_with("npc_") or id.begins_with("npc_alt_") or not people.has(id) or Special.is_identity(id): continue
		var person: Dictionary=people[id]
		if person.has("public_handle") or person.has("reference_stats") or bool(person.get("streamer_pack",false)) or person.has("retired_day"): continue
		if int(row.get("team",-1)) not in [0,1] or str(row.get("name","")).is_empty(): continue
		if not Identity.npc_author(id,person).is_empty() and Pacing.allowed(c,Rules.community_for(id),id,at): eligible.append(row)
	if eligible.is_empty(): return
	var author := Voice.select_author(eligible,match_id)
	var group := Rules.community_for(str(author["id"]))
	var s := state(c)
	for old in posts(c,group):
		if old is Dictionary and old.get("match_id","")==match_id: return
	var id := str(author["id"])
	var line := Voice.match_message(id,match_id,author,result)
	line.merge(Identity.npc_author(id,people[id]),true)
	line.merge({"at":at,"kind":"NPC","match_id":match_id})
	append(c,group,line)
	s["last_npc"][group]=at
	Pacing.record(c,group,id,match_id,at)

static func message(entry: Dictionary, language: String) -> String:
	return str(entry.get("text",entry.get("ru" if language=="ru" else "en","")))


# Allocate identifiers only for retained legacy rows when the public channel
# is opened. Do not assign a guessed read status or read time.
static func identify_posts(c: Dictionary,group: String) -> Array:
	var rows:=posts(c,group)
	var s:=state(c)
	var serial:=int(s.get("public_message_serial",0))
	for row in rows:
		if row is Dictionary: serial=maxi(serial,int(row.get("public_seq",0)))
	for row in rows:
		if not row is Dictionary or int(row.get("public_seq",0))>0: continue
		serial+=1
		row["public_seq"]=serial
	s["public_message_serial"]=serial
	return rows

static func unread(c: Dictionary,group: String) -> int:
	var social: Dictionary=load("res://scripts/link_private_inbox.gd").existing_state(c)
	var count:=0
	for row in posts(c,group):
		if row is Dictionary and row.get("id")!="you" and row.get("id") not in social.get("blocked",[]) and row.get("id") not in social.get("muted",[]) and not bool(row.get("player_seen",false)): count+=1
	return count

static func mark_visible(c: Dictionary,group: String,serials: Array,now: int) -> bool:
	if not bool(state(c).get("registered",false)): return false
	var changed:=false
	var social: Dictionary=load("res://scripts/link_private_inbox.gd").existing_state(c)
	for row in posts(c,group):
		if not row is Dictionary or not int(row.get("public_seq",0)) in serials or row.get("id")=="you" or bool(row.get("player_seen",false)): continue
		if row.get("id") in social.get("blocked",[]) or row.get("id") in social.get("muted",[]): continue
		if int(row.get("at",now+1))>now or int(row.get("at",-1))<0: continue
		row["player_seen"]=true
		row["player_read_minute"]=now
		changed=true
	return changed
