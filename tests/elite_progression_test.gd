extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
# Identical focused progression workload on pre-patch and patched versions.
# Full world is initialized normally; each star follows the production daily
# training decision, age, growth and form routines. Not a full calendar soak.
const Data = preload("res://scripts/game_data.gd")
const A = preload("res://scripts/player_attributes.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const World = preload("res://scripts/faceit_world.gd")
const Form = preload("res://scripts/player_form.gd")
const Nicknames = preload("res://scripts/npc_nicknames.gd")
const Generations = preload("res://scripts/npc_generations.gd")
const Roles = preload("res://scripts/role_system.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var baseline := OS.get_cmdline_user_args().has("baseline")
	var c := Data.fresh_career()
	World.ensure_world(c)
	var stars: Array = []
	for p in c["faceit_players"]:
		if Nicknames.GENIUSES.has(str(p["id"])): stars.append(p)
	assert(stars.size()==5)
	var initial := {}
	var rng := RandomNumberGenerator.new()
	rng.seed=73913
	for day in range(1,731):
		c["day"]=day
		for p in stars:
			A.sync_age(p,day)
			Form.npc_sleep(p,day)
			var d := A.ensure(p)
			if day==1: initial[p["id"]]=A.overall(d)
			var youth := clampf((31.0-float(d["age"]))/12.0,0.0,1.0)
			var gain := A.talent_rate(d)*0.14*youth*(1.0-float(p["skill"])/120.0)*A.prospect_growth(p,day)
			A.prospect_daily_decay(p,day)
			if Activity.training_today(c,p,day) and float(Form.ensure(p)["fatigue"])<60.0:
				var role := str(p["preferred_role"]) if rng.randf()<0.7 else str(Roles.ROLES[rng.randi_range(0,4)])
				A.train_npc(p,role,gain*3.0)
				Roles.train(p,role,gain*2.5)
				Form.npc_training_load(p)
			if day in [1,180,360,500,730]:
				print("ELITE ",JSON.stringify({"name":p["name"],"id":p["id"],"day":day,"age":d["age"],"ovr":A.overall(d),"start":initial[p["id"]],"peak":d["peak_ovr"],"phase":A.prospect_phase(p,day),"training":d["training_sessions"]}))
			for key in A.MECHANICS+A.MENTAL:
				assert(float(d["attributes"][key])<=A.attribute_limit(d,key)+0.001)
			if day==730 and not baseline and str(p["id"]) in ["npc_0030","npc_0031"]:
				assert(A.overall(d)>=90.0 and A.overall(d)>=float(initial[p["id"]])-0.8,"Young elite permanently regressed")
		if day%90==0:
			for i in range(stars.size()):
				stars[i]=JSON.parse_string(JSON.stringify(stars[i]))
		Report.day(day,730,{"profiles":stars.size(),"first_profile_ovr":stars[0]["skill"]})
		if day%30==0: await process_frame
	if not baseline:
		var count := 0
		for i in range(1000,2000):
			if A.talent_class("npc_%04d"%i)=="PRODIGY": count+=1
		assert(count==5,"Next-generation prodigy quota must be 0.5 percent")
		var sample := {"id":"npc_0030","skill":89.0}
		var d := A.ensure(sample)
		var start := float(d["attributes"]["aim"])
		var setback := -1
		for day in range(1,1441):
			if A.prospect_phase(sample,day)=="SETBACK":
				setback=day
				A.prospect_daily_decay(sample,day)
				break
		assert(setback>0 and float(d["attributes"]["aim"])<start)
		var after := float(d["attributes"]["aim"])
		A.prospect_daily_decay(sample,setback)
		assert(float(d["attributes"]["aim"])==after,"Same-day decay applied twice")
		var restored: Dictionary=JSON.parse_string(JSON.stringify(sample))
		for day in range(setback+1,setback+1500):
			A.sync_age(restored,day)
			if A.prospect_phase(restored,day)!="SETBACK":
				A.train_npc(restored,"ENTRY",0.0)
				break
		assert(float(restored["development"]["attributes"]["aim"])>=start-0.001,"Earned skill rust did not recover")
	print("PASS: elite progression checkpoints; baseline=",baseline)
	quit()
