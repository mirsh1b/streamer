extends RefCounted

# One career-local LINK identity per physical person. FACEIT slots and
# account UIDs are never inputs to this key or to the stored LINK nickname.
const FIELD := "link_identity"

static func uid_for(person_id: String) -> String:
	if person_id=="you": return "link:you"
	if person_id.begins_with("npc_") and not person_id.begins_with("npc_alt_") and person_id.length()>4 and person_id==person_id.strip_edges(): return "link:"+person_id
	return ""

static func valid_name(value: Variant) -> bool:
	if not value is String or value!=value.strip_edges() or value.length()<2 or value.length()>32: return false
	for i in range(value.length()):
		if value.unicode_at(i)<32 or value.unicode_at(i) in [127,0x2028,0x2029,0x202d,0x202e,0x2066,0x2067,0x2068,0x2069]: return false
	return true

# The human registration remains in the existing LINK store. Only registered
# identities get a UID. Never silently replace a contradictory explicit UID.
static func initialize_player(s: Dictionary) -> bool:
	if s.get("registered")!=true or not valid_name(s.get("nickname")): return false
	if s.has("link_uid"): return s["link_uid"]==uid_for("you")
	s["link_uid"]=uid_for("you")
	return true

static func register_player(s: Dictionary, raw: String) -> bool:
	var name := raw.strip_edges()
	if not valid_name(name) or (s.has("link_uid") and s["link_uid"]!=uid_for("you")): return false
	s["nickname"]=name
	s["registered"]=true
	s["link_uid"]=uid_for("you")
	return true

static func player_author(s: Dictionary) -> Dictionary:
	if s.get("registered")!=true or not valid_name(s.get("nickname")) or s.get("link_uid",uid_for("you"))!=uid_for("you"): return {}
	return {"id":"you","name":s["nickname"],"link_uid":uid_for("you")}

# Existing NPCs already participate in LINK. Preserve that implicit adoption,
# even when they have no FACEIT account. Missing records use the physical
# name, never faceit_name; explicit damaged records are not relabeled.
static func npc_identity(person: Dictionary, id: String = "") -> Dictionary:
	if id.is_empty(): id=str(person.get("id",""))
	var uid := uid_for(id)
	if uid.is_empty() or id=="you" or person.is_empty() or person.get("id",id)!=id or bool(person.get("is_alias",false)): return {}
	if person.has(FIELD):
		var stored: Variant=person[FIELD]
		if not stored is Dictionary or stored.get("link_uid")!=uid or not valid_name(stored.get("nickname")): return {}
		return {"link_uid":uid,"nickname":stored["nickname"]}
	for key in ["name","public_handle"]:
		var value: Variant=person.get(key)
		if value is String:
			var name: String=value.strip_edges().left(32)
			if valid_name(name): return {"link_uid":uid,"nickname":name}
	return {}

static func initialize_npc(person: Dictionary) -> bool:
	var identity := npc_identity(person)
	if identity.is_empty(): return false
	if not person.has(FIELD):
		if person.is_read_only(): return false
		person[FIELD]=identity
	return true

static func npc_author(id: String, person: Dictionary) -> Dictionary:
	if person.has("retired_day") or bool(person.get("retired",false)): return {}
	var identity := npc_identity(person,id)
	if identity.is_empty(): return {}
	return {"id":id,"name":identity["nickname"],"link_uid":identity["link_uid"]}

static func npc_name(person: Dictionary) -> String:
	return str(npc_identity(person).get("nickname",""))


# Cosmetic evolution is person-local and independent of gameplay RNG. Defaults
# match LINK's existing palette/cover/motif indices; old profiles remain valid.
const LOOK_PALETTES := 8
const LOOK_COVERS := 6
const LOOK_MOTIFS := 5
const LOOK_COOLDOWN := 60

static func _look_index(raw: Variant,limit: int,fallback: int) -> int:
	if not (raw is int or raw is float) or not is_finite(float(raw)) or float(raw)!=floorf(float(raw)): return fallback
	return int(raw) if int(raw)>=0 and int(raw)<limit else fallback

static func appearance(person: Dictionary,id: String) -> Dictionary:
	var identity := npc_identity(person,id)
	var uid := str(identity.get("link_uid",""))
	if uid.is_empty(): return {"accent":0,"banner":0,"motif":0,"showcase":0,"updated":0}
	var base := {"accent":posmod((uid+"/link-color-v1").hash(),LOOK_PALETTES),"banner":posmod((uid+"/link-cover-v1").hash(),LOOK_COVERS),"motif":posmod((uid+"/link-motif-v1").hash(),LOOK_MOTIFS),"showcase":posmod((uid+"/link-showcase-v1").hash(),5),"updated":0}
	var stored: Variant=person.get(FIELD,{}).get("appearance",{})
	if not stored is Dictionary or stored.get("version")!=1: return base
	for entry in [["accent",LOOK_PALETTES],["banner",LOOK_COVERS],["motif",LOOK_MOTIFS],["showcase",5]]:
		var key: String=entry[0]
		base[key]=_look_index(stored.get(key),int(entry[1]),int(base[key]))
	var updated: Variant=stored.get("updated",0)
	if (updated is int or updated is float) and is_finite(float(updated)) and float(updated)==floorf(float(updated)) and float(updated)>0: base["updated"]=int(updated)
	if int(base["updated"])>0 and stored.get("reason") in ["AWARD","TEAM"]: base["reason"]=stored["reason"]
	return base

# Called by world settlement, never by profile rendering. Weekly staggered
# observation uses only public club membership and official honor counters.
# First observation establishes a baseline; it does not invent an old edit.
static func review_appearance(person: Dictionary,honors: Dictionary,day: int) -> void:
	if day<=0 or person.is_read_only() or bool(person.get("retired",false)) or person.has("retired_day"): return
	var id := str(person.get("id",""))
	var uid := uid_for(id)
	if id=="you" or uid.is_empty() or posmod(day,7)!=posmod(uid.hash(),7): return
	if not initialize_npc(person): return
	var identity: Dictionary=person[FIELD]
	if identity.is_read_only(): return
	var state: Variant=identity.get("appearance",{})
	if not state is Dictionary or state.get("version")!=1: state={}
	var team := str(person.get("career_life",{}).get("club",""))
	var titles := maxi(0,int(honors.get("titles",0)))
	var mvps := maxi(0,int(honors.get("mvps",0)))
	var top20 := maxi(0,int(honors.get("top20",0)))
	var look := appearance(person,id)
	var previous: Variant=state.get("observed")
	var next := {"team":team,"titles":titles,"mvps":mvps,"top20":top20}
	var changed := false
	if previous is Dictionary and previous!=next and int(state.get("reviewed",0))<day:
		var award := titles>int(previous.get("titles",titles)) or mvps>int(previous.get("mvps",mvps)) or top20>int(previous.get("top20",top20))
		var moved := not team.is_empty() and team!=str(previous.get("team",team))
		var eligible := int(look["updated"])==0 or day-int(look["updated"])>=LOOK_COOLDOWN
		# Not everyone redesigns after an event. Stable per-event selection
		# consumes no simulation RNG and cannot repeatedly roll on page open.
		if eligible and (award or moved) and posmod((uid+"/look/"+str(day)+"/"+team).hash(),3)==0:
			look["banner"]=posmod(int(look["banner"])+1+posmod((uid+"/cover/"+str(day)).hash(),LOOK_COVERS-1),LOOK_COVERS)
			look["motif"]=posmod(int(look["motif"])+1+posmod((uid+"/motif/"+str(day)).hash(),LOOK_MOTIFS-1),LOOK_MOTIFS)
			if award: look["showcase"]=4
			look["updated"]=day
			look["reason"]="AWARD" if award else "TEAM"
			changed=true
			_record_appearance(identity,look)
	if previous is Dictionary and previous!=next and int(state.get("reviewed",0))<day:
		_review_wall(identity,uid,previous,next,day,changed)
	if previous is Dictionary and previous==next and not changed: return
	look["version"]=1
	look["observed"]=next
	look["reviewed"]=day
	identity["appearance"]=look


# Public profile posts are distinct from channels, DMs and automatic activity.
# The NPC ledger keeps recent authored milestones; manual posts are not evicted.
const WALL_NPC_LIMIT := 32
const WALL_POST_GAP := 21

static func _wall_append(owner: Dictionary,entry: Dictionary,npc: bool) -> bool:
	if owner.is_read_only(): return false
	var wall: Variant=owner.get("wall_posts",[])
	if not wall is Array: return false
	var serial := maxi(0,int(owner.get("wall_serial",0)))+1
	entry["serial"]=serial
	wall.push_front(entry)
	if npc and wall.size()>WALL_NPC_LIMIT: wall.resize(WALL_NPC_LIMIT)
	owner["wall_posts"]=wall
	owner["wall_serial"]=serial
	return true

static func _review_wall(identity: Dictionary,uid: String,previous: Dictionary,next: Dictionary,day: int,redesigned: bool) -> void:
	var last := int(identity.get("wall_last_day",0))
	if last>0 and day-last<WALL_POST_GAP: return
	var team := str(next.get("team",""))
	var origin := str(previous.get("team",""))
	var titles := maxi(0,int(next.get("titles",0))-int(previous.get("titles",0)))
	var mvps := maxi(0,int(next.get("mvps",0))-int(previous.get("mvps",0)))
	var top20 := maxi(0,int(next.get("top20",0))-int(previous.get("top20",0)))
	var kind := "AWARD" if titles+mvps+top20>0 else "TEAM" if team!=origin and not team.is_empty() else ""
	if kind.is_empty() or posmod((uid+"/wall/"+str(day)+"/"+kind).hash(),3)==0: return
	var entry := {"day":day,"kind":kind,"style":posmod((uid+"/wall-voice").hash(),3),"redesigned":redesigned}
	if kind=="AWARD":
		entry["titles"]=titles
		entry["mvps"]=mvps
		entry["top20"]=top20
	else:
		entry["team"]=team
		entry["from"]=origin
	if _wall_append(identity,entry,true): identity["wall_last_day"]=day

static func wall_rows(owner: Dictionary,today: int) -> Array:
	var result: Array=[]
	var raw: Variant=owner.get("wall_posts",[])
	if not raw is Array: return result
	var seen := {}
	for row in raw:
		if not row is Dictionary or not row.get("kind") in ["TEXT","TEAM","AWARD"]: continue
		var day: Variant=row.get("day")
		var serial: Variant=row.get("serial")
		if not (day is int or day is float) or not is_finite(float(day)) or int(day)<1 or int(day)>today: continue
		if not (serial is int or serial is float) or not is_finite(float(serial)) or int(serial)<=0 or seen.has(int(serial)): continue
		if row["kind"]=="TEXT" and (not row.get("text") is String or str(row["text"]).strip_edges().is_empty()): continue
		if row["kind"]=="TEAM" and (not row.get("team") is String or str(row["team"]).is_empty()): continue
		seen[int(serial)]=true
		result.append(row)
	result.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["serial"])>int(b["serial"]))
	return result

static func post_player(s: Dictionary,raw: String,day: int) -> bool:
	if player_author(s).is_empty() or day<1: return false
	var message := raw.strip_edges()
	if message.is_empty() or message.length()>280: return false
	for i in range(message.length()):
		if message.unicode_at(i)<32 or message.unicode_at(i) in [127,0x2028,0x2029,0x202d,0x202e,0x2066,0x2067,0x2068,0x2069]: return false
	return _wall_append(s,{"day":day,"kind":"TEXT","text":message},false)

static func pin_player(s: Dictionary,serial: int,today: int) -> bool:
	if player_author(s).is_empty(): return false
	if int(s.get("wall_pinned",0))==serial:
		s.erase("wall_pinned")
		return true
	for row in wall_rows(s,today):
		if int(row["serial"])==serial and row["kind"]=="TEXT":
			s["wall_pinned"]=serial
			return true
	return false

static func delete_player_post(s: Dictionary,serial: int) -> bool:
	if player_author(s).is_empty() or not s.get("wall_posts") is Array: return false
	var wall: Array=s["wall_posts"]
	for i in range(wall.size()):
		var row: Variant=wall[i]
		if row is Dictionary and row.get("kind")=="TEXT" and int(row.get("serial",0))==serial:
			wall.remove_at(i)
			if int(s.get("wall_pinned",0))==serial: s.erase("wall_pinned")
			return true
	return false


# Keep only actual new edits, not guessed versions from before the feature.
static func _record_appearance(identity: Dictionary,look: Dictionary) -> void:
	var rows: Variant=identity.get("appearance_history",[])
	if not rows is Array: return
	if not rows.is_empty() and rows[0] is Dictionary and rows[0].get("updated")==look["updated"]: return
	rows.push_front({"updated":look["updated"],"accent":look["accent"],"banner":look["banner"],"motif":look["motif"],"showcase":look["showcase"],"reason":look["reason"]})
	if rows.size()>12: rows.resize(12)
	identity["appearance_history"]=rows

static func appearance_history(person: Dictionary,id: String,today: int) -> Array:
	var result: Array=[]
	if npc_identity(person,id).is_empty(): return result
	var raw: Variant=person.get(FIELD,{}).get("appearance_history",[])
	if not raw is Array: return result
	var seen := {}
	for row in raw:
		if not row is Dictionary or not row.get("reason") in ["AWARD","TEAM"]: continue
		var day: Variant=row.get("updated")
		if not (day is int or day is float) or not is_finite(float(day)) or int(day)<1 or int(day)>today or seen.has(int(day)): continue
		if _look_index(row.get("accent"),LOOK_PALETTES,-1)<0 or _look_index(row.get("banner"),LOOK_COVERS,-1)<0 or _look_index(row.get("motif"),LOOK_MOTIFS,-1)<0: continue
		seen[int(day)]=true
		result.append(row)
	result.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["updated"])>int(b["updated"]))
	return result
