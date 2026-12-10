extends SceneTree
const Activity = preload("res://scripts/npc_activity.gd")

func _initialize() -> void:
	if not Activity.native_ranked_enabled:
		assert(not ClassDB.class_exists(&"NRNativeCoreV1") or not ClassDB.class_has_method(&"NRNativeCoreV1",&"compute"))
		print("PASS native module absent: ordinary ranked path remains available")
		quit()
		return
	var checks := 0
	for day in [1,2,5,6,7,31,365,3650,2]:
		for i in range(250):
			var p := {"id":"npc_%04d"%i,"skill":40.0+float(i%45),"development":{"age":16+i%25},"career_life":{"club":"unknown" if i%11==0 else "","mix":"mix_1" if i%13==0 else ""},"npc_category":"STREAMER" if i%17==0 else "FACEIT","ranked_psychology":{"reaction":["REST","CHASE","TRAIN",""][i%4],"until":day},"adaptive_training":{"plan":{"start":day-1,"until":day+1}}}
			for minute in [-1,0,120,480,660,720,900,1140,1260,1439,1440]:
				Activity.native_ranked_enabled=false
				var expected := Activity.wants_ranked(p,day,minute)
				Activity.native_ranked_enabled=true
				assert(Activity.wants_ranked(p,day,minute)==expected,"Native ranked decision changed")
				checks+=1
			# Category and psychology may change at the very same time.
			p["career_life"]["club"]="unknown" if p["career_life"]["club"].is_empty() else ""
			p["ranked_psychology"]={"reaction":"CHASE","until":day+2}
			Activity.native_ranked_enabled=false
			var expected := Activity.wants_ranked(p,day,1200)
			Activity.native_ranked_enabled=true
			assert(Activity.wants_ranked(p,day,1200)==expected)
			checks+=1
	print("PASS ",checks," exact native ranked decisions including same-minute mutation, weekend, long date, invalid-minute fallback")
	quit()
