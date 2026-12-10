extends SceneTree
const Kernel = preload("res://scripts/dm_combat_kernel.gd")

# Original per-event formula, independently preserved as an equivalence oracle.
func _reference_chance(p: float,other: float,n: int) -> float:
	var gap := p-other
	var clear := 1.0/(1.0+exp(-gap/25.0))
	var messy := 1.0/(1.0+exp(-gap/110.0))
	var contested := lerpf(0.45,0.55,clampf(float(n-2)/18.0,0.0,1.0))
	return lerpf(clear,messy,contested)

func reference(rows: Array, fluctuating: Dictionary, prefix: Array[float], weights: Array[float], total_weight: float, events: int, rng: RandomNumberGenerator, counts: Dictionary, connected: bool, encounters: Dictionary, slice_pairs: Dictionary) -> void:
	var n := rows.size()
	for i in range(events):
		var a := clampi(prefix.bsearch(rng.randf()*total_weight,false),0,n-1)
		var roll := rng.randf()*(total_weight-weights[a])
		var left := prefix[a]-weights[a]
		if roll>=left:
			roll += weights[a]
		var b := clampi(prefix.bsearch(roll,false),0,n-1)
		if b==a:
			b = (a+1)%n
		var one: Dictionary = rows[a]
		var two: Dictionary = rows[b]
		var chance := _reference_chance(float(fluctuating[one["id"]]),float(fluctuating[two["id"]]),n)
		var winner: Dictionary = one if rng.randf()<chance else two
		var loser: Dictionary = two if winner==one else one
		counts[winner["id"]][0] += 1
		counts[loser["id"]][1] += 1
		if winner.get("habit","")=="TILT": winner["death_streak"]=0
		if loser.get("habit","")=="TILT":
			loser["death_streak"]=int(loser.get("death_streak",0))+1
			loser["worst_streak"]=maxi(int(loser.get("worst_streak",0)),int(loser["death_streak"]))
		var rhythm: Dictionary = winner.get("rhythm",{})
		var hs := clampf(float(winner["hs_rate"])+float(rhythm.get("modifier",0.0))*0.002,0.03,0.90)
		counts[winner["id"]][2] += int(rng.randf()<hs)
		if connected and (winner["id"]=="you" or loser["id"]=="you"):
			var other: Dictionary = loser if winner["id"]=="you" else winner
			var contact := str(other["id"])
			var encounter: Dictionary = encounters.get(contact,{"wins":0,"losses":0})
			var result_key := "wins" if winner["id"]=="you" else "losses"
			encounter[result_key] = int(encounter[result_key])+1
			encounters[contact] = encounter
			var own_win := int(winner["id"]=="you")
			var entry: Array=slice_pairs.get(contact,[0,0])
			entry[0]=int(entry[0])+own_win
			entry[1]=int(entry[1])+1-own_win
			slice_pairs[contact]=entry

func _initialize() -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed=513731
	var before:=0
	var after:=0
	var total_events:=0
	for trial in range(1200):
		var n: int=[2,5,10,18,20][trial%5]
		var connected:=trial%2==0
		var rows: Array=[]
		var fluctuating: Dictionary={}
		var prefix: Array[float]=[]
		var weights: Array[float]=[]
		var total_weight:=0.0
		var counts: Dictionary={}
		for i in range(n):
			var id:="you" if connected and i==0 else "npc_%d"%i
			rows.append({"id":id,"hs_rate":gen.randf_range(0.03,0.90),"rhythm":{"modifier":gen.randf_range(-18.0,12.0)},"habit":"TILT" if (trial+i)%3==0 else "NORMAL","death_streak":i%4,"worst_streak":5})
			fluctuating[id]=gen.randf_range(1.0,100.0)
			var weight:=gen.randf_range(0.50,1.75)
			weights.append(weight)
			total_weight+=weight
			prefix.append(total_weight)
			counts[id]=[12+i,5+i,4+i] if trial%4==0 else [0,0,0]
		var expected:=float(n*[1,3,15][trial%3])*clampf(float(n-1)/13.0,0.16,1.0)*3.5
		var events:=floori(expected)+int(gen.randf()<fposmod(expected,1.0))
		if trial%11==0: events=0
		var rows2:=rows.duplicate(true)
		var pairs1: Dictionary={"npc_1":[3,7]} if connected and trial%4==0 else {}
		var pairs2: Dictionary=pairs1.duplicate(true)
		var c1:=counts.duplicate(true)
		var c2:=counts.duplicate(true)
		var e1: Dictionary={"npc_1":{"wins":3,"losses":7}} if connected and trial%4==0 else {}
		var e2: Dictionary=e1.duplicate(true)
		var r1:=RandomNumberGenerator.new()
		var r2:=RandomNumberGenerator.new()
		r1.seed=gen.randi()
		r2.seed=r1.seed
		var t:=Time.get_ticks_usec()
		reference(rows,fluctuating,prefix,weights,total_weight,events,r1,c1,connected,e1,pairs1)
		before+=Time.get_ticks_usec()-t
		t=Time.get_ticks_usec()
		Kernel.roll(rows2,fluctuating,prefix,weights,total_weight,events,r2,c2,connected,e2,pairs2)
		after+=Time.get_ticks_usec()-t
		assert(c1==c2 and e1==e2 and pairs1==pairs2 and rows==rows2 and r1.state==r2.state,"Mismatch at trial %d"%trial)
		var kills:=0
		var deaths:=0
		for id in c2:
			var count: Array=c2[id]
			kills+=int(count[0])-int(counts[id][0])
			deaths+=int(count[1])-int(counts[id][1])
			assert(int(count[2])<=int(count[0]))
		assert(kills==events and deaths==events)
		total_events+=events
	print("PASS exact DM combat counts, encounters, tilt, duel breakdown, RNG state: 1200 slices, ",total_events," events; reference_us=",before," optimized_us=",after)
	quit()
