extends SceneTree
const Meta = preload("res://scripts/cs_meta.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Data = preload("res://scripts/game_data.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
func _initialize() -> void:
	var a := Sim.new()
	var b := Sim.new()
	var c := Data.fresh_career()
	a.start_match(c,"MIRAGE",12345)
	b.start_match(c,"MIRAGE",12345)
	var meta := Meta.baseline()
	meta["serial"]=1
	meta["weapon"]["RIFLE"]=4
	meta["map_ct"]["MIRAGE"]=-2
	meta["tactic"]["FAST"]=2
	b.meta_snapshot=meta
	for i in [0,5]:
		a.players[i]["weapon"]="RIFLE"
		b.players[i]["weapon"]="RIFLE"
		assert(is_equal_approx(b._power(i,1,false,"BALANCED")-a._power(i,1,false,"BALANCED"),2.0))
		assert(is_equal_approx(b._power(i,1,true,"BALANCED")-a._power(i,1,true,"BALANCED"),1.0))
		assert(is_equal_approx(b._power(i,1,false,"FAST")-a._power(i,1,false,"FAST"),3.0))
		assert(is_equal_approx(b._power(i,4,false,"FAST")-a._power(i,4,false,"FAST"),2.0))
	print("PASS: real round power: +2 RIFLE, -1 CT, +1 early FAST, both sides")
	var changed:=0
	var baseline:=Sim.new()
	var patched:=Sim.new()
	var players: Array=[]
	for i in range(10):
		players.append({"id":"meta_test_%d"%i,"name":"Test %d"%i,"elo":1300,"skill":45.0})
	var job := Batch.job(players.slice(0,5),players.slice(5,10),"MIRAGE",12345)
	var before: Dictionary=job["lobby"].duplicate(true)
	var after: Dictionary=job["lobby"].duplicate(true)
	Meta.freeze(before,1)
	Meta.freeze(after,3654)
	for seed_value in range(32):
		var r1:=baseline.simulate_match({},"MIRAGE",seed_value,before)
		var r2:=patched.simulate_match({},"MIRAGE",seed_value,after)
		assert(int(r2["cs_meta_version"])==int(Meta.snapshot(3654)["serial"]))
		assert(r2["rounds"].size()>=13)
		if r1["our_score"]!=r2["our_score"] or r1["enemy_score"]!=r2["enemy_score"]: changed+=1
	assert(changed>0)
	job["lobby"]=after
	var batch:=Batch.new()
	var results:=batch.run([job])
	assert(results.size()==1 and int(results[0]["cs_meta_version"])==int(Meta.snapshot(3654)["serial"]))
	print("PASS: actual simulation, different score in ",changed,"/32 fixed-seed matches; NPC batch preserves patch version")
	quit()
