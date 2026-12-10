extends SceneTree
const G=preload("res://scripts/faceit_followers.gd")
func _initialize()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=5021
	for trial in range(1000):
		var graph: Dictionary={}
		var ids: Array=["client","you:main","friend","other","npc_alt_1234_1"]
		for target in ids:
			for source in ids:
				if target==source or rng.randf()>0.5: continue
				if not graph.has(target): graph[target]={}
				graph[target][source]=rng.randi_range(1,100)
		var orig:=graph.duplicate(true)
		var c: Dictionary={"faceit_followers":graph}
		var key: String="you:alt_2" if trial%2==0 else "npc_alt_1234_2"
		G.move_account(c,"client","account-transfer:uid")
		G.move_account(c,"account-transfer:uid",key)
		var expected: Dictionary={}
		for target in orig:
			for source in orig[target]:
				var dst: String=key if target=="client" else target
				var src: String=key if source=="client" else source
				if not expected.has(dst): expected[dst]={}
				expected[dst][src]=orig[target][source]
		assert(graph==expected)
		c=JSON.parse_string(JSON.stringify(c))
		G.move_account(c,key,"account-transfer:uid")
		G.move_account(c,"account-transfer:uid","client")
		assert(same_graph(c["faceit_followers"],orig))
		G.move_account(c,"account-transfer:uid","client")
		assert(same_graph(c["faceit_followers"],orig))
	print("PASS: 1000 graphs, human/NPC loan round trips, saved edges, no duplicates")
	quit()
func same_graph(a: Dictionary,b: Dictionary) -> bool:
	if a.size()!=b.size(): return false
	for k in a:
		if not b.has(k) or a[k].size()!=b[k].size(): return false
		for source in a[k]:
			if not b[k].has(source) or int(a[k][source])!=int(b[k][source]): return false
	return true
