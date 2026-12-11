extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
# Controlled activity workload, not a calendar/world/match-outcome simulation.
const Gen=preload("res://scripts/npc_generations.gd")
const A=preload("res://scripts/player_attributes.gd")
const Data=preload("res://scripts/game_data.gd")
func _initialize() -> void:
	var c:=Data.fresh_career()
	c["world_prehistory"]={"generation_seed":"career-alpha"}
	var sample:Array=[]
	var ordinary:=0
	var promising:=0
	for i in range(1000):
		var p:=Gen.newcomer(c,i,1)
		var spec:Dictionary=p["generation_v2"]
		if spec["kind"]=="PRODIGY" or (spec["kind"]=="TALENT" and float(spec["target"])>=90.0) or (spec["kind"]=="ORDINARY" and ordinary<5) or (spec["kind"]=="PROMISING" and promising<5):
			if spec["kind"]=="ORDINARY": ordinary+=1
			if spec["kind"]=="PROMISING": promising+=1
			p["qa_start"]=p["skill"]
			sample.append(p)
		c["faceit_players"].append(p)
	assert(sample.size()==30)
	var rng:=RandomNumberGenerator.new()
	rng.seed=17701
	for day in range(1,3651):
		for p in sample:
			A.sync_age(p,day)
			A.prospect_daily_decay(p,day)
			var d:Dictionary=p["development"]
			var form:Dictionary=p["condition"]
			form["fatigue"]=maxf(0.0,float(form["fatigue"])-48.0)
			var serious:bool=d["talent_class"] in ["PRODIGY","TALENT"]
			if posmod(day-1,7)<5:
				var count:=3 if serious else 1
				if rng.randf()<0.25: count-=1
				for i in range(count):
					var source:="TEAM" if serious and int(d["age"])>=21 and i==2 else "FACEIT"
					A.practice(p,str(A.MAPS[rng.randi_range(0,A.MAPS.size()-1)]),str(p["preferred_role"]),rng.randf_range(0.8,1.25),true,source,24,day)
					p["matches"]=int(p["matches"])+1
					form["fatigue"]=minf(100.0,float(form["fatigue"])+12.96)
				if serious or day%3==0: A.train_npc(p,str(p["preferred_role"]),1.0,day)
			if day in [365,1095,1825,3650]:
				print("CHECK ",JSON.stringify({"id":p["id"],"name":p["name"],"kind":d["talent_class"],"target":p["generation_v2"]["target"],"start":p["qa_start"],"day":day,"age":d["age"],"ovr":p["skill"],"peak":d["peak_ovr"],"maps":p["matches"]}))
			for k in A.MECHANICS+A.MENTAL: assert(float(d["attributes"][k])<=float(d["attribute_caps"][k])+0.001)
		Report.day(day,3650,{"profiles":sample.size(),"first_profile_ovr":sample[0]["skill"],"first_profile_maps":sample[0]["matches"]})
	var top:=0
	var elite:=0
	var max_peak:=0.0
	for p in sample:
		var peak:=float(p["development"]["peak_ovr"])
		if peak>=96.0: top+=1
		if peak>=90.0: elite+=1
		max_peak=maxf(max_peak,peak)
	assert(top>=3 and elite>=13 and max_peak>=98.9,"Elite potential cannot be reached with sustained practice")
	print("PASS 10-year controlled learning audit: profiles=",sample.size()," peak96+=",top," peak90+=",elite," maximum=",max_peak)
	quit()
