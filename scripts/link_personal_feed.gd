extends RefCounted

# A read-only view over public LINK records. No background simulation,
# private messages, hidden FACEIT account activity or inferred friendships.
const Identity = preload("res://scripts/identity_link.gd")
const Inbox = preload("res://scripts/link_private_inbox.gd")
const Dossier = preload("res://scripts/identity_pro_dossier.gd")
const Status = preload("res://scripts/link_profile_status.gd")
const FOLLOW_FIELD := "feed_following_v1"
const LIKES_FIELD := "feed_reactions_v1"
const FOLLOW_LIMIT := 100
const LIKE_LIMIT := 256
const WINDOW := 90
const FEED_LIMIT := 80

static func _dict(raw: Variant) -> Dictionary:
	return raw if raw is Dictionary else {}

static func _positive(raw: Variant) -> bool:
	return (raw is int or raw is float) and is_finite(float(raw)) and floorf(float(raw))==float(raw) and float(raw)>0 and float(raw)<=1000000000

static func _owner(c: Dictionary) -> Dictionary:
	var s := _dict(c.get("link_channels",{}))
	return s if not Identity.player_author(s).is_empty() else {}

static func following(c: Dictionary) -> Dictionary:
	return _dict(_owner(c).get(FOLLOW_FIELD,{}))

static func is_following(c: Dictionary,id: String) -> bool:
	var uid := Identity.uid_for(id)
	var row := _dict(following(c).get(id,{}))
	return id!="you" and not uid.is_empty() and row.get("uid")==uid and _positive(row.get("day")) and int(row["day"])<=int(c.get("day",1))

static func toggle_follow(c: Dictionary,id: String) -> bool:
	var s := _owner(c)
	if s.is_empty() or s.is_read_only() or id=="you" or Identity.uid_for(id).is_empty(): return false
	var links := following(c)
	if links.is_read_only(): return false
	if links.has(id):
		links.erase(id)
		s[FOLLOW_FIELD]=links
		return true
	var p := Inbox.person(c,id)
	if Identity.npc_author(id,p).is_empty() or links.size()>=FOLLOW_LIMIT: return false
	var day := int(c.get("day",1))
	if day<1: return false
	links[id]={"uid":Identity.uid_for(id),"day":day}
	s[FOLLOW_FIELD]=links
	return true

static func _reaction_key(id: String,serial: int) -> String:
	return Identity.uid_for(id)+"/wall/"+str(serial)

static func liked(c: Dictionary,id: String,serial: int) -> bool:
	return _dict(_owner(c).get(LIKES_FIELD,{})).has(_reaction_key(id,serial))

# A user's reaction is personal and reversible. It is not a public popularity
# score and cannot affect NPC behavior, affinity, rewards, or matchmaking.
static func toggle_like(c: Dictionary,id: String,serial: int) -> bool:
	var s := _owner(c)
	if s.is_empty() or s.is_read_only() or id=="you" or serial<=0: return false
	var p := Inbox.person(c,id,true)
	if Identity.npc_identity(p,id).is_empty(): return false
	var today := int(c.get("day",1))
	var found := false
	for row in Identity.wall_rows(_dict(p.get(Identity.FIELD,{})),today):
		if int(row["serial"])==serial:
			found=true
			break
	if not found: return false
	var likes := _dict(s.get(LIKES_FIELD,{}))
	if likes.is_read_only(): return false
	var key := _reaction_key(id,serial)
	if likes.has(key): likes.erase(key)
	else:
		while likes.size()>=LIKE_LIMIT:
			likes.erase(likes.keys()[0])
		likes[key]=today
	s[LIKES_FIELD]=likes
	return true

static func _source(sources: Dictionary,id: String,kind: String) -> void:
	if id=="you" or Identity.uid_for(id).is_empty(): return
	if not sources.has(id): sources[id]=[]
	if not kind in sources[id]: sources[id].append(kind)

static func sources(c: Dictionary) -> Dictionary:
	var out := {}
	if _owner(c).is_empty(): return out
	for id in following(c):
		if id is String and is_following(c,id): _source(out,id,"FOLLOW")
	var inbox := Inbox.existing_state(c,"you")
	var contacts: Variant=inbox.get("contacts",[])
	if contacts is Array:
		for id in contacts:
			if id is String: _source(out,id,"CONTACT")
	var memberships := Dossier.memberships(c)
	var own := _dict(memberships.get("you",{}))
	if own.get("status")=="ACTIVE":
		for id in memberships:
			if not id is String: continue
			var row := _dict(memberships[id])
			if row.get("status")=="ACTIVE" and row.get("team")==own.get("team"): _source(out,id,"TEAM")
	# Respect explicit restrictions on the person's LINK identity.
	for field in ["blocked","muted"]:
		var restricted: Variant=inbox.get(field,[])
		if restricted is Array:
			for id in restricted: out.erase(id)
	return out

static func _event(events: Array,seen: Dictionary,id: String,name: String,source: Array,kind: String,day: Variant,payload: Dictionary,key: String,first: int,today: int) -> void:
	if not _positive(day) or int(day)<first or int(day)>today: return
	var token := id+"/"+key
	if seen.has(token): return
	seen[token]=true
	events.append({"key":token,"id":id,"name":name,"sources":source.duplicate(),"kind":kind,"day":int(day),"payload":payload.duplicate(true)})

static func _collect(events: Array,seen: Dictionary,p: Dictionary,id: String,source: Array,today: int,first: int) -> void:
	var identity := Identity.npc_identity(p,id)
	if identity.is_empty(): return
	var name := str(identity["nickname"])
	var owner := _dict(p.get(Identity.FIELD,{}))
	var redesigned := {}
	for post in Identity.wall_rows(owner,today):
		var serial: Variant=post.get("serial")
		if not _positive(serial): continue
		_event(events,seen,id,name,source,"POST",post.get("day"),post,"wall/"+str(int(serial)),first,today)
		if bool(post.get("redesigned",false)): redesigned[int(post["day"])]=true
	var bio := Status.current(p,id,today)
	# Fail closed: the personalized feed doesn't project account-bound
	# descriptions. The existing profile UI handles verified UID visibility.
	if not bio.is_empty() and not str(bio.get("topic","")).begins_with("FACEIT") and not bool(bio.get("requires_public_faceit",false)) and str(bio.get("faceit_uid","")).is_empty():
		_event(events,seen,id,name,source,"BIO",bio.get("day"),bio,"bio/"+str(bio.get("day")),first,today)
	for revision in Identity.appearance_history(p,id,today):
		var day: Variant=revision.get("updated")
		if _positive(day) and not redesigned.has(int(day)):
			_event(events,seen,id,name,source,"COVER",day,revision,"cover/"+str(day),first,today)

static func feed(c: Dictionary,source_filter: String="ALL",kind_filter: String="ALL") -> Array:
	var pool := sources(c)
	var events: Array=[]
	if source_filter in ["FOLLOW","CONTACT","TEAM"]:
		for id in pool.keys():
			if not source_filter in pool[id]: pool.erase(id)
	if pool.is_empty(): return events
	var seen := {}
	var today := int(c.get("day",1))
	var first := maxi(1,today-WINDOW+1)
	var visited := {}
	for p in c.get("faceit_players",[]):
		if not p is Dictionary: continue
		var id := str(p.get("id",""))
		if not pool.has(id) or visited.has(id): continue
		visited[id]=true
		_collect(events,seen,p,id,pool[id],today,first)
	for id in pool:
		if visited.has(id): continue
		var retired := _dict(_dict(c.get("npc_generations",{})).get("retired",{}).get(id,{}))
		if not retired.is_empty(): _collect(events,seen,retired,id,pool[id],today,first)
	if kind_filter in ["POST","BIO","COVER"]:
		events=events.filter(func(row): return row["kind"]==kind_filter)
	events.sort_custom(func(a: Dictionary,b: Dictionary):
		if a["day"]!=b["day"]: return int(a["day"])>int(b["day"])
		if a["id"]==b["id"] and a["kind"]=="POST" and b["kind"]=="POST": return int(a["payload"]["serial"])>int(b["payload"]["serial"])
		return str(a["key"])<str(b["key"]))
	return events.slice(0,FEED_LIMIT)

static func subscriptions(c: Dictionary) -> Array:
	var result: Array=[]
	for id in following(c):
		if not id is String or not is_following(c,id): continue
		var p := Inbox.person(c,id,true)
		var identity := Identity.npc_identity(p,id)
		result.append({"id":id,"name":str(identity.get("nickname",id)),"active":not Identity.npc_author(id,p).is_empty()})
	result.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["name"]).to_lower()<str(b["name"]).to_lower() if a["name"]!=b["name"] else str(a["id"])<str(b["id"]))
	return result
