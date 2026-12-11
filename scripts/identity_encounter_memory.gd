extends RefCounted

# Reserved observer-local branch in the stage-6 knowledge graph. Only archive
# references are stored, not another copy of match or identity evidence.
const Encounters=preload("res://scripts/identity_encounters.gd")
const FIELD:="identity_knowledge_v1"
const BRANCH:="_ranked_encounters"
const WINDOW:=20 # existing recent-match window, now per physical observer

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _event(value: Variant) -> bool:
	return value is String and value.is_valid_int() and int(value)>0 and str(int(value))==value

static func _person(value: Variant) -> bool:
	return value is String and (value=="you" or (value.begins_with("npc_") and not value.begins_with("npc_alt_") and value.length()>4 and value==value.strip_edges()))

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and absf(float(value))<=9007199254740991.0 and floor(float(value))==float(value)

static func _settled(row: Dictionary) -> bool:
	for key in ["elo_before","elo_after","elo_delta_actual"]:
		if not _integer(row.get(key)): return false
	return int(row["elo_before"])>=0 and int(row["elo_after"])>=0 and int(row["elo_after"])-int(row["elo_before"])==int(row["elo_delta_actual"])

static func _refs(raw: Variant) -> Array:
	var ids: Dictionary={}
	if raw is Array:
		for id in raw:
			if _event(id): ids[id]=true
	var out:=ids.keys()
	out.sort_custom(func(a,b): return int(a)<int(b))
	return out.slice(-WINDOW)

# Called after archive Elo recording, never on a reservation or preview. A
# single match is authenticated once, then remembered by exactly its ten
# physical participants. No roster scan, owner lookup or additional RNG.
static func remember_settled(c: Dictionary,event: String) -> bool:
	if c.is_read_only() or not _event(event) or bool(c.get("_world_generation_active",false)): return false
	var archive:=_dict(c.get("profile_match_archive"))
	var card:=_dict(_dict(archive.get("maps")).get(event))
	var stamps:=_dict(_dict(archive.get("identity_by_match")).get(event))
	var day: Variant=card.get("day")
	var board: Variant=card.get("scoreboard")
	if not _integer(day) or int(day)<1 or int(day)>2147483647 or not board is Array or board.size()!=10 or stamps.size()!=10: return false
	var a: Variant=card.get("our_score")
	var b: Variant=card.get("enemy_score")
	if not _integer(a) or not _integer(b) or int(a)<0 or int(b)<0 or int(a)+int(b)<=0: return false
	var people: Dictionary={}
	for raw in board:
		if not raw is Dictionary or not _settled(raw): return false
		var id: Variant=raw.get("id")
		if not id is String: return false
		var stamp:=_dict(stamps.get(id))
		var operator: Variant=stamp.get("operator_id")
		var slot: Variant=stamp.get("slot")
		if not _person(operator) or people.has(operator) or not slot is String or slot.is_empty(): return false
		if id=="you":
			if operator!="you": return false
		elif id.begins_with("npc_alt_"):
			var parts: PackedStringArray=id.split("_")
			if parts.size()!=4 or operator!="npc_"+parts[2] or slot!=id: return false
		elif operator!=id or slot!=id: return false
		people[operator]=true
	if Encounters.read_match(c,str(people.keys()[0]),event,int(day)).is_empty(): return false
	var root: Variant=c.get(FIELD,{})
	if not root is Dictionary or root.is_read_only(): return false
	var changed:=false
	for observer in people:
		var local: Variant=root.get(observer,{})
		if not local is Dictionary or local.is_read_only(): continue
		var old: Variant=local.get(BRANCH,[])
		if not old is Array: continue # preserve malformed knowledge for repair
		var next:=_refs(old+[event])
		if next==old: continue
		local[BRANCH]=next
		root[observer]=local
		changed=true
	if changed: c[FIELD]=root
	return changed

# Merge the old account-local recent history only as a read fallback. The
# original operator is rechecked before a reference can enter the view, so a
# purchased account's old history cannot become the buyer's personal memory.
static func history(c: Dictionary,observer: String,legacy: Array,day: int) -> Array:
	if not _person(observer): return []
	var local:=_dict(_dict(c.get(FIELD)).get(observer))
	var candidates: Array=[]
	for id in _refs(local.get(BRANCH,[])): candidates.append({"profile_match_id":id})
	candidates.append_array(legacy.slice(-WINDOW))
	var views:=Encounters.recent(c,observer,candidates,day)
	var ids: Array=[]
	for view in views: ids.append(view["event"])
	var out: Array=[]
	for id in _refs(ids): out.append({"profile_match_id":id})
	return out

# Archive pruning already walks retained references. Keep only the existing
# personal recent window; these refs do not authorize any public view.
static func retain(c: Dictionary,used: Dictionary) -> void:
	var root:=_dict(c.get(FIELD))
	for observer in root:
		if not _person(observer): continue
		for id in _refs(_dict(root[observer]).get(BRANCH,[])): used[id]=true
