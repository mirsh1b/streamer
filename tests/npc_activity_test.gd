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
	var modes := {}
	for i in range(1000):
		var candidate := {"id":"schedule_probe_%04d"%i,"skill":50.0,"development":{"age":23}}
		var mode := A.chronotype(candidate)
		modes[mode] = int(modes.get(mode,0))+1
		var hours := 0
		for hour in range(24):
			hours += int(A.scheduled_at(candidate,1,hour*60))
		assert(hours>0 and hours<=14)
		if mode=="NIGHT":
			assert(A.scheduled_at(candidate,1,23*60))
			assert(A.scheduled_at(candidate,2,2*60))
			assert(not A.scheduled_at(candidate,2,12*60))
		elif mode=="MORNING":
			assert(A.scheduled_at(candidate,1,8*60))
			assert(not A.scheduled_at(candidate,1,23*60))
	assert(modes.has("NIGHT") and modes.has("MORNING") and modes.has("DAY"))
	print("PASS: shared daily limits, cooldown, professional schedule, cup reserve, persistence.")
	quit()
