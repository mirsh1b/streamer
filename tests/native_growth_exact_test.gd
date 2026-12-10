extends SceneTree
const Attributes=preload("res://scripts/player_attributes.gd")
const Training=preload("res://scripts/npc_training_plan.gd")
func _initialize() -> void:
	assert(Attributes.native_growth_enabled and Training.native_motivation_enabled)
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
				assert(a==b and p==q,"Growth ledger mismatch trial %d day %d source %s"%[trial,day,source])
			Training.native_motivation_enabled=false
			var m:=Training._motivation_base(p["id"],day)
			Training.native_motivation_enabled=true
			assert(m==Training._motivation_base(p["id"],day))
	print("PASS exact integrated training 24000 sessions, complete skill and ledger state; GDScript us=",old_us," C++ us=",new_us)
	quit()
