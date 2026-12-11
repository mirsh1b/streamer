extends RefCounted

# Professional records refer to people, not current FACEIT accounts or slots.
# Reject explicit account namespaces; do not infer an operator from a nickname,
# account owner, or a transferred slot. Existing opaque person IDs stay valid.
static func person_id(value: Variant) -> bool:
	if not value is String: return false
	var id: String=value
	return not id.is_empty() and id==id.strip_edges() and not id.begins_with("npc_alt_") and not id.begins_with("alt_") and not id.begins_with("faceit_") and not id.begins_with("you:")

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value))

static func board_valid(board: Variant, expected: Dictionary={}) -> bool:
	if not board is Array or board.size()!=10: return false
	if not expected.is_empty() and expected.size()!=10: return false
	var seen := {}
	var sides := [0,0]
	for raw in board:
		if not raw is Dictionary: return false
		var id: Variant=raw.get("id")
		var side: Variant=raw.get("team")
		var rating: Variant=raw.get("rating")
		if not person_id(id) or seen.has(id) or not _integer(side) or int(side) not in [0,1]: return false
		if not (rating is int or rating is float) or not is_finite(float(rating)) or float(rating)<0.0: return false
		if not expected.is_empty() and (not expected.has(id) or int(expected[id])!=int(side)): return false
		seen[id]=true
		sides[int(side)]+=1
	return sides==[5,5]

# Validate the complete lineup against the result before awarding any person.
# The same validation applies to the hero, NPCs and legitimate stand-ins.
static func lineup_valid(board: Variant,ours: Array,theirs: Array) -> bool:
	if ours.size()!=5 or theirs.size()!=5: return false
	var expected := {}
	for side in range(2):
		for raw in (ours if side==0 else theirs):
			if not raw is Dictionary: return false
			var id: Variant=raw.get("id")
			if not person_id(id) or expected.has(id): return false
			expected[id]=side
	return board_valid(board,expected)
