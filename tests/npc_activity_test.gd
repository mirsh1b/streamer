extends SceneTree
const A = preload("res://scripts/npc_activity.gd")
const Data = preload("res://scripts/game_data.gd")
func _initialize() -> void:
	var c := Data.fresh_career()
	var p := {"id":"npc_probe","skill":90.0,"career_life":{"club":"unknown"},"development":{"age":22}}
	assert(A.category(p)=="T3")
	var day := 1
	while A.daily_limit(p,day)==0:
		day+=1
	assert(not A.can_play(c,p,day,8*60))
	assert(A.can_play(c,p,day,19*60))
	A.record(p,day,19*60)
	assert(not A.can_play(c,p,day,19*60+1))
	while A.count(p,day)<A.daily_limit(p,day):
		A.record(p,day,0,true)
	assert(not A.can_play(c,p,day,22*60,true))
	c["tournaments"]={"next_start":day+1}
	assert(not A.can_play(c,p,day+1,19*60))
	assert(A.week_count(p,day)==A.count(p,day))
	var restored: Dictionary=JSON.parse_string(JSON.stringify(p))
	assert(A.count(restored,day)==A.count(p,day))
	print("PASS: shared daily limits, cooldown, professional schedule, cup reserve, persistence.")
	quit()
