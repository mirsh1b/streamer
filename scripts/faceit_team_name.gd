extends RefCounted

# FACEIT team names come from the highest starting Elo in the frozen lobby.
# This is presentation only: never sort or mutate the actual roster.
static func leader(team: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_rating := -1
	for value in team:
		if not value is Dictionary or str(value.get("name","")).strip_edges().is_empty(): continue
		var member: Dictionary = value
		var rating := int(member.get("elo_before",member.get("elo",0)))
		if best.is_empty() or rating>best_rating or (rating==best_rating and _precedes(member,best)):
			best=member
			best_rating=rating
	return best

static func _precedes(a: Dictionary,b: Dictionary) -> bool:
	var first := str(a.get("name",""))
	var second := str(b.get("name",""))
	if first!=second: return first<second
	return str(a.get("id",""))<str(b.get("id",""))

static func nickname(team: Array, fallback: String = "—") -> String:
	return str(leader(team).get("name",fallback))

static func label(team: Array, fallback: String = "Команда") -> String:
	var member := leader(team)
	return fallback if member.is_empty() else "team_"+str(member["name"])
