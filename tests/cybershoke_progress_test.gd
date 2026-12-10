extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Progress = preload("res://scripts/dm_progress.gd")
const Data = preload("res://scripts/game_data.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")
const Simulator = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var s := {"history":[{"day":99,"minutes":30,"k":40,"d":20,"hs":15,"gain":{"aim":0.05}},{"day":98,"minutes":15,"k":15,"d":10,"hs":5}],"personal":{"sessions":75}}
	var old := Progress.period(s,100,90)
	assert(old["partial"] and int(old["total"]["sessions"])==2 and int(old["total"]["minutes"])==45)
	assert(not old["points"][0]["known"])
	assert(Progress.period(s,100,90)["total"]["sessions"]==2)
	var c := Data.fresh_career()
	var dm := DM.state(c)
	for day in range(1,111):
		c["day"]=day
		Progress.record_session(dm,{"day":day,"minutes":30,"k":40,"d":20,"hs":15,"gain":{"aim":0.1}},day)
	assert(dm["progress_days"].size()==90)
	for length in [7,30,90]:
		var p := Progress.period(dm,110,length)
		assert(p["points"].size()==length and not p["partial"])
		assert(int(p["total"]["minutes"])==30*length and int(p["total"]["k"])==40*length)
		assert(is_equal_approx(float(p["total"]["gain"]["aim"]),0.1*length))
	# One interrupted session is recorded exactly once, with actual elapsed time.
	Calendar.state(c)["minute"]=600
	Calendar.state(c)["energy"]=100
	assert(DM.join(c,0,"AK-47","BALANCED"))
	dm["session"]["target_minutes"]=15
	for i in range(3):
		assert(DM.train_step(c))
		Calendar.state(c)["minute"]+=DM.STEP
	assert(not Progress.target_reached(dm["session"]))
	var loaded := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	DM.recover(loaded)
	DM.recover(loaded)
	var restored := DM.state(loaded)
	assert(int(Progress.period(restored,110,7)["total"]["minutes"])==7*30+9)
	assert(int(DM.personal(loaded)["sessions"])==1)
	assert(Progress.target_reached({"target_minutes":15,"minutes":15}))
	assert(not Progress.target_reached({"target_minutes":0,"minutes":900}))
	# Actual engine scoreboards, not invented win rates.
	var faceit := Data.fresh_career()
	faceit["day"]=110
	Calendar.state(faceit)["minute"]=600
	Form.ensure(faceit)["fatigue"]=5.0
	Form.record_dm_warmup(faceit,15,15)
	var warm := Simulator.new().simulate_match(faceit,"MIRAGE",12345)
	assert(float(warm["scoreboard"][0]["dm_warmup"])>0.0)
	Progress.record_faceit(faceit,warm)
	Form.clear_dm_warmup(faceit)
	var cold := Simulator.new().simulate_match(faceit,"MIRAGE",12346)
	assert(float(cold["scoreboard"][0]["dm_warmup"])==0.0)
	Progress.record_faceit(faceit,cold)
	var comparison := Progress.faceit_period(DM.state(faceit),110,7)
	for group in ["warm","none"]:
		var result: Dictionary=warm if group=="warm" else cold
		assert(int(comparison[group]["matches"])==1)
		assert(int(comparison[group]["k"])==int(result["scoreboard"][0]["kills"]))
		assert(is_equal_approx(float(comparison[group]["rating"]),float(result["player_rating"])))
	assert(Progress.faceit_period(DM.state(faceit),200,90)["warm"]["matches"]==0)
	print("PASS: 90-day rolling DM progress, legacy coverage, exact-once recovery, timed targets and real FACEIT cohorts")
	quit()
