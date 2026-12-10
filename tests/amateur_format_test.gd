extends SceneTree
const F = preload("res://scripts/amateur_format.gd")
const Dates = preload("res://scripts/career_dates.gd")
func _initialize() -> void:
	assert(F.next_saturday(1)==5)
	assert(F.next_saturday(5)==12)
	for day in range(1,366):
		var next := F.next_saturday(day)
		assert(next>day and next<=day+7 and Dates.weekday(next)==5)
	var event := {"day":5,"round":0,"teams":[{"key":"player"},{"key":"mix_a"},{"key":"mix_b"},{"key":"mix_c"}],"final_bo":3,"reserved":{"npc_a":"mix_a"}}
	assert(F.player_reserve(event,5)==1)
	assert(F.player_reserve(event,6)==0)
	assert(F.reserved_mix(event,"mix_a",5))
	assert(not F.reserved_mix(event,"mix_a",6))
	assert(not F.reserved_mix(event,"mix_b",5))
	event["round"]=1
	event["finalists"]=[0,2]
	assert(F.player_reserve(event,5)==3)
	event["finalists"]=[1,2]
	assert(F.player_reserve(event,5)==0)
	event["teams"][0]["key"]="mix_d"
	assert(F.human_index(event)==-1 and F.player_reserve(event,5)==0)
	event.erase("final_bo")
	assert(F.best_of(event)==1,"old cup must retain its BO1 rules")
	for seed in range(1000):
		var pool := ["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"]
		var order := F.map_order(pool,seed)
		assert(order==F.map_order(pool,seed) and order.size()==5)
		assert(order.all(func(m): return order.count(m)==1 and m in pool))
	assert(not F.series_done(1,1,3))
	assert(F.series_done(2,0,3) and F.series_done(2,1,3) and F.series_done(0,2,3))
	assert(F.series_done(0,1,1))
	print("PASS 365 calendar dates, 1000 unique deterministic map orders, BO1/BO3, NPC-only and reserved-team guards")
	quit()
