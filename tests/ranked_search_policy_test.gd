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
	_check_exact_parity()
	print("PASS: ranked search policy, 24 hours, narrow/wide/empty pools, 100 identical human/NPC partitions, party preservation, 1000 queue picks ",counts)
	quit()

# Frozen reference of the original algorithm: compare exact outcomes, not
# just aggregate balance. No matches or career simulation are started here.
static func _average(players: Array) -> float:
	var total := 0.0
	for p in players: total += float(p["elo"])
	return total/float(maxi(1,players.size()))

static func _coverage(team: Array) -> int:
	var seen := {}
	for p in team: seen[str(p.get("preferred_role","ENTRY"))] = true
	return seen.size()

# Preserve the existing manual search cost and random spread, for every anchor.
# Fixed allies and enemies represent actual accepted parties, not an advantage
# granted to a particular identity. The remaining candidates are interchangeable.
static func _reference_partition(fixed_allies: Array, fixed_enemies: Array, picked: Array, rng: RandomNumberGenerator, wide: bool, role_weight: float = 22.0) -> Array:
	if fixed_allies.size()>5 or fixed_enemies.size()>5 or fixed_allies.size()+fixed_enemies.size()+picked.size()!=10:
		return []
	var best_a: Array = []
	var best_b: Array = []
	var best_cost := INF
	var target_gap := rng.randf_range(-240.0,240.0) if wide else rng.randf_range(-95.0,95.0)
	for attempt in range(36):
		var remaining: Array = picked.duplicate()
		var a: Array = fixed_allies.duplicate()
		while a.size()<5:
			a.append(remaining.pop_at(rng.randi_range(0,remaining.size()-1)))
		remaining.append_array(fixed_enemies)
		var cost := absf(_average(a)-_average(remaining)-target_gap)+role_weight*float(10-_coverage(a)-_coverage(remaining))
		if cost<best_cost:
			best_cost = cost
			best_a = a
			best_b = remaining
	return [best_a,best_b]

func _check_exact_parity() -> void:
	var maker := RandomNumberGenerator.new()
	maker.seed = 1529
	for seed in range(500):
		var players: Array = []
		for i in range(10):
			var person := {"id":str(i),"elo":maker.randf_range(0.0,6000.0) if seed%3==0 else maker.randi_range(650,5000),"name":"fixture"}
			if seed%7!=0: person["preferred_role"]=["ENTRY","AWP","IGL","SUPPORT","RIFLER","unknown",str(i)][maker.randi_range(0,6)]
			players.append(person)
		var na := seed%6
		var nb := (seed/6)%6
		var a := players.slice(0,na)
		var p := players.slice(na,10-nb)
		var b := players.slice(10-nb)
		var ra := RandomNumberGenerator.new()
		var rb := RandomNumberGenerator.new()
		ra.seed = seed
		rb.seed = seed
		var weight := 22.0 if seed%2==0 else 35.0
		var expected := _reference_partition(a,b,p,ra,seed%2==0,weight)
		var actual := Policy.partition(a,b,p,rb,seed%2==0,weight)
		assert(expected==actual and ra.state==rb.state,"Partition or RNG changed at seed %d" % seed)
		for side in range(2):
			for i in range(5):
				assert(is_same(expected[side][i],actual[side][i]),"Player dictionary identity changed")
	var random := RandomNumberGenerator.new()
	random.seed = 1234
	for i in range(600):
		var roster: Array = []
		for n in range(i%100):
			roster.append({"id":n,"elo":random.randf_range(-1000,10000)})
		var center := random.randf_range(0,6000)
		var hour := i%24
		var needed := i%20
		var expected: Dictionary = {}
		for radius in Policy.ranges(center,hour):
			var pool := Policy.within(roster,center,int(radius))
			if pool.size()>=needed:
				expected = {"radius":radius,"pool":pool}
				break
		assert(Policy.first_viable(roster,center,hour,needed)==expected,"Search stage or candidate order changed at case %d" % i)
	print("PASS: 500 exact partitions and RNG states; 600 exact search-stage fixtures")
