extends SceneTree
const Activity = preload("res://scripts/npc_activity.gd")

# No career, matches or calendar advancement. Compare pure decisions in the
# worker context used by world creation, including same-day state mutations.
func _sample() -> Array:
	var result: Array = []
	for day in [1,2,6,7,30,31,365]:
		for i in range(32):
			var p := {"id":"npc_%04d"%i,"skill":50.0+float(i),"development":{"age":17+i%18},"career_life":{"club":"","mix":""},"ranked_psychology":{"reaction":"CHASE" if i%2==0 else "","until":day}}
			for minute in [120,480,810,1200,1439]:
				result.append([Activity.day_type(p,day),Activity.schedule(p,day),Activity.forecast_ranked_minutes(p,day,minute),Activity.personal_day_off(p,day),Activity.personal_busy(p,day,minute),Activity.daily_mode_interest(p,day,"DM"),Activity.wants_ranked(p,day,minute)])
			p["ranked_psychology"]={"reaction":"REST","until":day+1}
			p["career_life"]["mix"]="mix_probe"
			result.append([Activity.day_type(p,day),Activity.schedule(p,day),Activity.wants_ranked(p,day,1200)])
	return result

func _probe() -> Dictionary:
	var before := _sample()
	var initially_uncached := not Activity._memo_allowed()
	Activity.begin_generation_memo()
	var active := Activity._memo_allowed()
	var after := _sample()
	var bounded := true
	for kind in ["day_type","schedule","native"]:
		var cache: Dictionary = Activity._memo_cache(kind)
		bounded = bounded and cache.size()<=Activity.MEMO_DAYS
	Activity.end_generation_memo()
	return {"equal":before==after,"uncached":initially_uncached,"active":active,"bounded":bounded,"released":not Activity._memo_allowed()}

func _initialize() -> void:
	var worker := Thread.new()
	assert(worker.start(Callable(self,"_probe"))==OK)
	var result: Dictionary = worker.wait_to_finish()
	assert(result=={"equal":true,"uncached":true,"active":true,"bounded":true,"released":true},str(result))
	print("PASS: isolated generation memo preserves schedule and intent decisions")
	quit()
