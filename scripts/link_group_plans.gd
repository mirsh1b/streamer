extends RefCounted
const RankedContacts = preload("res://scripts/faceit_npc_contacts.gd")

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
		var expected: Variant=plan.get("account_uids")
		# Legacy plans without exact account consent cannot be automatically
		# rebound to whichever account now occupies a person's primary slot.
		if not expected is Dictionary or expected.size()!=ids.size(): continue
		if not ids.all(func(id): return available[id] is Dictionary and not str(expected.get(id,"")).is_empty() and RankedContacts.uid(available[id])==expected[id]): continue
		if ids.any(func(id): return result.has(id)): continue
		for id in ids: result[id]=ids
	return result
