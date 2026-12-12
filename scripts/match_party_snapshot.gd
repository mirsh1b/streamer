extends RefCounted
# Historical account IDs only; never infer premades from today's friends.
const COLORS := [Color("#73c7ff"),Color("#d9a1ff"),Color("#f6cf73"),Color("#7de3aa")]

# Missing metadata is unknown, not a solo-only lobby.
static func capture(source: Dictionary,board: Array) -> Dictionary:
	var origin: Dictionary=source
	if not source.has("party_groups") and source.get("lobby") is Dictionary:
		origin=source["lobby"]
	var groups: Variant=origin.get("party_groups")
	var complete: bool=bool(origin.get("party_groups_complete",true))
	if not origin.has("party_groups"):
		var human: Variant=origin.get("party_ids")
		if not human is Array or human.is_empty(): return {}
		groups=[["you"]+human]
		complete=false
	if not groups is Array or groups.size()>4 or board.size()!=10: return {}
	var teams := {}
	for row in board:
		if not row is Dictionary or not row.get("id") is String: return {}
		var id: String=row["id"]
		var side := int(row.get("team",-1))
		if id.is_empty() or teams.has(id) or side not in [0,1]: return {}
		teams[id]=side
	var seen := {}
	var frozen: Array=[]
	for group in groups:
		if not group is Array or group.size()<2 or group.size()>5: return {}
		var members: Array=[]
		var side := -1
		for member in group:
			if not member is String or not teams.has(member) or seen.has(member): return {}
			if side<0: side=int(teams[member])
			if int(teams[member])!=side: return {}
			seen[member]=true
			members.append(member)
		frozen.append(members)
	return {"party_groups":frozen,"party_groups_complete":complete}

static func index(source: Dictionary,board: Array,ru: bool) -> Dictionary:
	var record := capture(source,board)
	var out := {}
	if record.is_empty(): return out
	var names := {}
	for row in board:
		names[row["id"]]=str(row.get("name",row["id"]))
	if bool(record["party_groups_complete"]):
		for id in names:
			out[id]={"number":0,"prefix":"[SOLO] ","tooltip":"Играл без пати" if ru else "Queued solo","color":Color("#a9a9a9")}
	var groups: Array=record["party_groups"]
	for i in range(groups.size()):
		var members: Array=groups[i]
		var listed := PackedStringArray()
		for id in members: listed.append(str(names[id]))
		var title := ("Пати %d · %d игроков" if ru else "Party %d · %d players")%[i+1,members.size()]
		for id in members:
			out[id]={"number":i+1,"prefix":"[P%d] "%(i+1),"tooltip":title+"\n"+", ".join(listed),"color":COLORS[i]}
	return out

static func prefix(info: Dictionary) -> String:
	return str(info.get("prefix",""))

static func tooltip(info: Dictionary,ru: bool) -> String:
	return str(info.get("tooltip","Состав пати не сохранён" if ru else "Party data not recorded"))

static func decorate(control: Control,info: Dictionary,ru: bool) -> void:
	control.tooltip_text+="\n"+tooltip(info,ru)
	if info.is_empty(): return
	control.set_meta("match_party",int(info["number"]))
	if int(info["number"])>0:
		control.add_theme_color_override("font_color",info["color"])
