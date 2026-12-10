extends SceneTree
const Policy = preload("res://scripts/ranked_search_policy.gd")

func _initialize() -> void:
	for hour in range(24):
		assert(Policy.ranges(650.0,hour)[0]==(2000 if hour>=22 or hour<8 else 100))
		assert(Policy.ranges(4000.0,hour)[0]==(2600 if hour>=22 or hour<8 else 1600))
		assert(Policy.ranges(2000.0,hour).back()==999999)
	var candidates: Array=[]
	for i in range(9):
		candidates.append({"id":"npc_%d"%i,"elo":1000+i*10,"preferred_role":["ENTRY","RIFLER","AWP","SUPPORT","IGL"][i%5]})
	candidates.append({"id":"distant","elo":3500})
	var stage := Policy.first_viable(candidates,1000,18,9)
	assert(stage["radius"]==100 and stage["pool"].size()==9)
	assert(Policy.first_viable(candidates,1000,18,10)["radius"]==3500)
	assert(Policy.first_viable(candidates,1000,18,11).is_empty())
	assert(Policy.first_viable(candidates,1000,2,9)["radius"]==2000)
	var rng := RandomNumberGenerator.new()
	for seed_value in range(100):
		rng.seed=seed_value
		var human := {"id":"you","elo":1000,"preferred_role":"ENTRY"}
		var npc := human.duplicate()
		npc["id"]="npc_anchor"
		var a := Policy.partition([human],[],stage["pool"],rng,false)
		rng.seed=seed_value
		var b := Policy.partition([npc],[],stage["pool"],rng,false)
		assert(a[0].size()==5 and a[1].size()==5)
		assert(a[0][0]==human and b[0][0]==npc)
		assert(a[0].slice(1)==b[0].slice(1) and a[1]==b[1])
		assert(a[0]+a[1] != [])
		var owners := {}
		for p in a[0]+a[1]:
			assert(not owners.has(p["id"]))
			owners[p["id"]]=true
		var groups := Policy.partition([human,candidates[0],candidates[1]],[candidates[2],candidates[3]],candidates.slice(4,9),rng,false)
		assert(groups[0].size()==5 and groups[1].size()==5)
		assert(candidates[0] in groups[0] and candidates[1] in groups[0] and candidates[2] in groups[1] and candidates[3] in groups[1])
	var counts := [0,0]
	for seed_value in range(1000):
		rng.seed=seed_value
		var pick := Policy.pick_index([{"id":"fresh"},{"id":"waiting"}],rng,func(id: String) -> int: return 30 if id=="waiting" else 0)
		counts[pick]+=1
	assert(counts[1]>800)
	print("PASS: ranked search policy, 24 hours, narrow/wide/empty pools, 100 identical human/NPC partitions, party preservation, 1000 queue picks ",counts)
	quit()
