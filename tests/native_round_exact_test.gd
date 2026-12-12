extends SceneTree
const EngineModel = preload("res://scripts/match_simulator.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Bridge = preload("res://scripts/native_faceit_round.gd")

# Cheap deterministic ABI fixtures. These do not simulate matches or consume RNG.
func _check_terminal_trace_contract() -> void:
	var trace := PackedFloat64Array([0,0,0,-1,-1,-1])
	for victim in range(5,10):
		trace.append_array(PackedFloat64Array([1,0,victim,-1,0,0,-1]))
	assert(Bridge._current_round_valid(trace,0),"Complete lethal elimination must remain valid")
	var truncated := trace.slice(0,trace.size()-7)
	assert(Bridge._valid(truncated) and not Bridge._current_round_valid(truncated,0),"Truncated elimination must never be published")
	var obsolete := trace.duplicate()
	obsolete[6]=9
	assert(Bridge._valid(obsolete) and not Bridge._current_round_valid(obsolete,0),"Historical nonlethal contact must not enter current matches")
	var incorrect := trace.duplicate()
	incorrect[0]=1
	assert(not Bridge._current_round_valid(incorrect,0),"Winner must agree with the lethal ledger")
	var early_timeout := PackedFloat64Array([0,3,0,-1,-1,-1,1,0,5,-1,0,0,-1,7,-1,-1,-1,0,0,-1])
	assert(not Bridge._current_round_valid(early_timeout,0),"Timer cannot end a round before six eliminations")
	# Same terminal contract for GPU and CPU. Early plants and an explosion
	# without a completed timer or save cannot be authoritative results.
	var early_plant := PackedFloat64Array([1,2,1,-1,-1,1,1,5,0,-1,0,0,-1,2,5,-1,-1,0,0,-1,4,-1,-1,-1,0,0,-1])
	assert(Bridge._valid(early_plant) and not Bridge._current_round_valid(early_plant,0,4))
	var premature_explosion := PackedFloat64Array([1,2,1,-1,-1,3,1,5,0,-1,0,0,-1,1,5,1,-1,0,0,-1,1,5,2,-1,0,0,-1,2,5,-1,-1,0,0,-1,4,-1,-1,-1,0,0,-1])
	assert(Bridge._valid(premature_explosion) and not Bridge._current_round_valid(premature_explosion,0,4))
	assert(Bridge._current_round_valid(trace,0,4,true,0))
	assert(not Bridge._current_round_valid(trace,0,4,true,1))

func _initialize() -> void:
	_check_terminal_trace_contract()
	assert(ClassDB.class_exists(&"NRNativeRoundV1"))
	assert(is_equal_approx(EngineModel.ROUND_MOMENTUM_PER_KD,0.48),"Current round momentum must remain 0.48")
	assert(is_equal_approx(EngineModel.ROUND_MOMENTUM_LIMIT,8.0),"Current round momentum cap must remain +/-8")
	assert(EngineModel.ROUND_TIMER_START_KILLS==6,"Round timer checks must start after six kills")
	var old_us := 0
	var new_us := 0
	var rounds := 0
	var native_count := 0
	var kill_events := 0
	var timer_expiries := 0
	var timeouts_before_six_kills := 0
	var rng := RandomNumberGenerator.new()
	rng.seed=451
	for trial in range(160):
		var fixture: Array = []
		for i in range(10):
			fixture.append({"id":"npc_%04d"%i,"name":"Probe%d"%i,"elo":1000+i*150,"skill":rng.randf_range(25,92),"grief_protected":false})
		var job := Batch.job(fixture.slice(0,5),fixture.slice(5,10),["MIRAGE","NUKE","INFERNO","ANCIENT","ANUBIS"][trial%5],777+trial)
		var lobby: Dictionary=job["lobby"]
		lobby["round_balance_model"]=1+trial%EngineModel.ROUND_BALANCE_VERSION
		lobby["rating_model_version"]=1+floori(float(trial)/12.0)%2
		lobby["overtime_rules_version"]=1+trial/4%3
		lobby["ranked_grief_v1"]=true
		var a:=EngineModel.new()
		var b:=EngineModel.new()
		a.native_round_enabled=false
		b.native_round_enabled=true
		a.start_match({},job["map"],job["seed"],lobby)
		b.start_match({},job["map"],job["seed"],lobby)
		# Incidents are outside this combat/form regression; suppress them deterministically.
		a.incident_pending={"test_suppressed":true}
		b.incident_pending={"test_suppressed":true}
		# Directly exercise chemistry, including near-neutral legacy weights.
		if trial%2==0:
			for i in range(100):
				var v:=rng.randf_range(25,85)
				a.pair_scores[i]=v
				b.pair_scores[i]=v
			a.chemistry_active=true
			b.chemistry_active=true
		if trial%7==0:
			a.grief_plan={"round":4,"actor":1,"target":2,"penalty":42.0}
			b.grief_plan=a.grief_plan.duplicate(true)
		var count:=0
		while not a.finished:
			var form_before: Array[float] = []
			for i in range(10): form_before.append(float(a.players[i]["form"]))
			var tactic: String=["AUTO_META","BALANCED","FAST","DEFAULT"][count%4]
			var buy: String=["AUTO","FORCE","SAVE"][count%3] if trial%4==0 else "AUTO"
			var start:=Time.get_ticks_usec()
			var x:=a.play_round(tactic,buy)
			old_us+=Time.get_ticks_usec()-start
			start=Time.get_ticks_usec()
			var y:=b.play_round(tactic,buy)
			new_us+=Time.get_ticks_usec()-start
			for i in range(10):
				var row: Dictionary=x["player_rounds"][i]
				var kd:=int(row["kills"])-int(row["deaths"])
				var momentum_per_kd:=EngineModel.ROUND_MOMENTUM_LEGACY_PER_KD if a.round_balance_model==1 else EngineModel.ROUND_MOMENTUM_PER_KD
				var expected_form:=clampf(form_before[i]*EngineModel.ROUND_MOMENTUM_DECAY+float(kd)*momentum_per_kd,-EngineModel.ROUND_MOMENTUM_LIMIT,EngineModel.ROUND_MOMENTUM_LIMIT)
				assert(is_equal_approx(float(a.players[i]["form"]),expected_form),"K/D momentum formula drifted for player "+str(i))
			var round_kill_events:=0
			for event in x["events"]:
				var kind:=str(event.get("type",""))
				if kind=="kill":
					kill_events+=1
					round_kill_events+=1
				assert(not ["hit","miss"].has(kind),"Current combat must resolve a selected duel as a kill")
			var round_kills:=int(x["our_kills"])+int(x["enemy_kills"])
			assert(round_kill_events==round_kills,"Every recorded duel must produce exactly one kill")
			var round_damage:=0
			for row in x["player_rounds"]: round_damage+=int(row["damage"])
			assert(round_damage==round_kills*100,"Kill and assist damage must sum to 100 per elimination")
			if str(x["reason"])=="TIME EXPIRED":
				timer_expiries+=1
				if round_kills<6: timeouts_before_six_kills+=1
			assert(x["events"]==y["events"],"Native/fallback combat event trace diverged")
			if x!=y or a.rng.state!=b.rng.state or a.players!=b.players or a.result!=b.result:
				printerr("MISMATCH trial ",trial," round ",count," native ",b.native_round_count," seed ",job["seed"]," format ",lobby["overtime_rules_version"]," model ",lobby["round_balance_model"])
				printerr(JSON.stringify(x));printerr(JSON.stringify(y));printerr(a.rng.state," / ",b.rng.state)
				quit(2);return
			assert(a.pair_opportunities==b.pair_opportunities and a.pair_trades==b.pair_trades and a.pair_assists==b.pair_assists)
			assert(a.finished==b.finished)
			count+=1
			assert(count<1000)
		rounds+=count
		native_count+=b.native_round_count
	assert(rounds==native_count,"Native silently fell back")
	assert(kill_events>0,"Combat must record lethal duel events")
	assert(timer_expiries>0,"Kill-based round timer must be exercised")
	assert(timeouts_before_six_kills==0,"Round timer must never expire before six kills")
	print("PASS exact native complete combat ",rounds," rounds / 160 matches; lethal contacts, kill/assist damage accounting, six-kill timer, native/fallback RNG and event parity, form, equipment, Rating 1.0/2.0, legacy and MR15; baseline_us=",old_us," native_us=",new_us)
	quit()
