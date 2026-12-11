extends SceneTree
const Turn = preload("res://scripts/ranked_wait_turn.gd")

func _initialize() -> void:
	var candidates: Array = []
	var entries := {}
	for i in range(12):
		var id := "npc_%02d" % i
		candidates.append({"id":id,"elo":650+i})
		entries[id]={"since":100+i,"until":160}
	var original := entries.duplicate(true)
	var held := Turn.hold(candidates,entries,90,120,650,100,9)
	assert(held.size()==9 and held.has("npc_00") and held.has("npc_08") and not held.has("npc_09"))
	assert(entries==original)
	assert(Turn.hold(candidates.slice(0,8),entries,90,120,650,100,9).is_empty())
	assert(Turn.hold(candidates,entries,100,120,650,100,9).is_empty())
	assert(Turn.hold(candidates,entries,101,120,650,100,9).is_empty())
	assert(Turn.hold(candidates,entries,120,120,650,100,9).is_empty())
	assert(Turn.hold(candidates,entries,90,120,650,3,9).is_empty())
	assert(Turn.hold(candidates,entries,90,120,650,100,5).size()==5)
	assert(Turn.hold(candidates,entries,90,160,650,100,9).is_empty())
	var duplicates: Array = candidates.slice(0,8)
	duplicates.append(candidates[0])
	assert(Turn.hold(duplicates,entries,90,120,650,100,9).is_empty())
	var missing := entries.duplicate(true)
	missing.erase("npc_00")
	missing["npc_01"]["since"]=121
	missing["npc_02"]["until"]=120
	assert(Turn.hold(candidates,missing,90,120,650,100,9).size()==9)
	missing.erase("npc_03")
	assert(Turn.hold(candidates,missing,90,120,650,100,9).is_empty())
	print("PASS: oldest viable queue turn, real arrivals, expiry, Elo limits, party sizes, duplicate owners and read-only state")
	quit()
