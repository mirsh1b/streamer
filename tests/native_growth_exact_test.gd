extends SceneTree
const Attributes=preload("res://scripts/player_attributes.gd")
const Training=preload("res://scripts/npc_training_plan.gd")
func _initialize() -> void:
	if not Attributes.native_growth_enabled or not Training.native_motivation_enabled:
		push_error("Native growth or motivation module is inactive")
		quit(1)
		return
	# Fractional age/attribute ceilings must be applied after snapping.
	var edge := {"attributes":{},"attribute_caps":{"aim":70.1234}}
	for key in Attributes.MECHANICS+Attributes.MENTAL: edge["attributes"][key]=70.1
	var native := Attributes._native_growth_values(edge,["aim"],0.0,99.0,1.0,2.0,1.0)
	if native.size()!=20 or native[1]!=Attributes._bounded_growth(70.1,70.2,70.1234):
		push_error("Native fractional ceiling rounding mismatch")
		quit(1)
		return
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234
	var old_us:=0
	var new_us:=0
	for trial in range(150):
		var p:Dictionary={"id":"npc_%04d"%trial,"name":"Player","elo":1000+trial*10,"skill":rng.randf_range(25,92),"day":1,"career_life":{},"history":[]}
		Attributes.ensure(p)
		var q:=p.duplicate(true)
		for day in range(1,21):
			for source in ["ROLE","FOCUS","FACEIT","TEAM","AIM_DUEL","DEATHMATCH","FACEIT","FACEIT"]:
				var keys: Array = Attributes.MECHANICS if day%2==0 else Attributes.MENTAL
				var broad := 0.45 if source=="FACEIT" else 0.0
				var intensity:=rng.randf_range(0.65,1.15)
				var scale:=1.0/3.0 if source=="ROLE" else 1.0
				Attributes.native_growth_enabled=false
				var start:=Time.get_ticks_usec()
				var a:=Attributes._player_growth(p,p["development"],source,keys,broad,intensity,day,scale)
				old_us+=Time.get_ticks_usec()-start
				Attributes.native_growth_enabled=true
				start=Time.get_ticks_usec()
				var b:=Attributes._player_growth(q,q["development"],source,keys,broad,intensity,day,scale)
				new_us+=Time.get_ticks_usec()-start
				if a!=b or p!=q:
					push_error("Growth ledger mismatch trial %d day %d source %s; credit %s / %s"%[trial,day,source,str(a),str(b)])
					for key in p["development"]:
						if p["development"][key]!=q["development"].get(key): print("DIFF ",key,": ",p["development"][key]," / ",q["development"].get(key))
					quit(1)
					return
			Training.native_motivation_enabled=false
			var m:=Training._motivation_base(p["id"],day)
			Training.native_motivation_enabled=true
			if m!=Training._motivation_base(p["id"],day):
				push_error("Native motivation mismatch trial %d day %d"%[trial,day])
				quit(1)
				return
	print("PASS exact integrated training 24000 sessions, complete skill and ledger state; GDScript us=",old_us," C++ us=",new_us)
	quit()
