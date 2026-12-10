extends RefCounted

# Read-only preference among already eligible matchmaking candidates.
# Does not add queue entrants or reserve players outside their schedules.
static func partners(c: Dictionary,day: int,minute: int,available: Dictionary) -> Dictionary:
	var result := {}
	if minute<18*60 or minute>=22*60: return result
	for group in c.get("link_groups",{}).get("groups",{}).values():
		if str(group.get("owner","you"))=="you": continue
		var plan: Dictionary=group.get("plan",{})
		if int(plan.get("day",-1))!=day or plan.get("status","")!="PENDING": continue
		var ids: Array=group.get("members",[])
		if ids.size()<2 or ids.size()>3 or not ids.all(func(id): return available.has(id)): continue
		if ids.any(func(id): return result.has(id)): continue
		for id in ids: result[id]=ids
	return result
