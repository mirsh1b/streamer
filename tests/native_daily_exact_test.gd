extends SceneTree
const Activity=preload("res://scripts/npc_activity.gd")

func snapshot(p:Dictionary,day:int,minute:int) -> Array:
	return [Activity.day_type(p,day),Activity.schedule(p,day),Activity.daily_limit(p,day),Activity.personal_day_off(p,day),Activity._personal_errand(p,day,minute),Activity.daily_mode_interest(p,day,"FACEIT"),Activity.daily_mode_interest(p,day,"DM"),Activity.weekend_interest(p,day),Activity.scheduled_at(p,day,minute)]

func _initialize() -> void:
	assert(Activity.native_daily_enabled,"Native daily unavailable")
	var checks:=0
	var before_us:=0
	var after_us:=0
	for day in [1,2,5,6,7,30,31,365,3650,3651,100000,1]:
		for i in range(1153):
			var id: String="npc_%04d"%i if i%10!=0 else "玩家é😀_%04d"%i
			if i<4: id="npc_%04d"%i
			if i in [20,21,22,23]: id="npc_%d"%(900151+i-20)
			var p:Dictionary={"id":id,"skill":40.0+float(i%45),"development":{"age":16+i%25},"career_life":{"club":"unknown" if i%11==0 else "","mix":"mix_1" if i%13==0 else ""},"npc_category":"STREAMER" if i%17==0 else "FACEIT","ranked_psychology":{"reaction":["REST","CHASE","TRAIN",""][i%4],"until":day}}
			for minute in [0,120,420,660,900,1140,1260,1439]:
				Activity.native_daily_enabled=false
				var t:=Time.get_ticks_usec()
				var expected:=snapshot(p,day,minute)
				before_us+=Time.get_ticks_usec()-t
				Activity.native_daily_enabled=true
				t=Time.get_ticks_usec()
				var actual:=snapshot(p,day,minute)
				after_us+=Time.get_ticks_usec()-t
				assert(actual==expected,"Day %d minute %d id %s expected %s actual %s"%[day,minute,id,expected,actual])
				checks+=1
			# Same-day state changes invalidate the data, not just next midnight.
			p["career_life"]["club"]="unknown" if p["career_life"]["club"].is_empty() else ""
			p["ranked_psychology"]={"reaction":"CHASE","until":day+1}
			Activity.native_daily_enabled=false
			var expected:=snapshot(p,day,1200)
			Activity.native_daily_enabled=true
			assert(snapshot(p,day,1200)==expected)
			checks+=1
	assert(Activity._native_days.size()<=Activity.MEMO_DAYS)
	print("PASS exact daily routine ",checks," snapshots, ",checks*9," fields; GDScript us=",before_us," C++ cached us=",after_us)
	quit()
