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
