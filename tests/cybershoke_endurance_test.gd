extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Mail = preload("res://scripts/player_mail.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Progress = preload("res://scripts/dm_progress.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var c := Data.fresh_career()
	var start: Dictionary = Attr.ensure(c)["attributes"].duplicate(true)
	var s := DM.state(c)
	var daily_gains := []
	var max_fatigue := 0.0
	var roster := []
	for i in range(12):
		var p := {"id":"dm_endurance_%d"%i,"name":"NPC %d"%i,"skill":65.0,"elo":1500,"population_slot":i,"preferred_role":"RIFLER"}
		Attr.ensure(p)
		Form.ensure(p)
		roster.append(p)
	c["faceit_players"] = roster
	var run_start := Time.get_ticks_msec()
	for day in range(1,366):
		c["day"] = day
		Attr.sync_age(c,day,false)
		Calendar.complete_sleep(c,480)
		Calendar.state(c)["minute"] = 9*60
		var rows := []
		for p in roster:
			Form.npc_sleep(p,day)
			rows.append(DM.row(p,"AK-47"))
		s["servers"][0]["rows"] = rows
		s["servers"][0]["last"] = DM.stamp(c)
		var before := float(Attr.ensure(c)["attributes"]["aim"])
		assert(DM.join(c,0,"AK-47","SPRAY"))
		for step in range(20):
			assert(DM.train_step(c))
			DM._simulate(c,0,3,DM.stamp(c)+3)
			Calendar.state(c)["minute"] += 3
		var r := DM.finish(c)
		assert(int(r["minutes"])==60 and int(r["energy"])==20)
		assert(int(Calendar.state(c)["energy"])==80)
		assert(float(Attr.progress_state(Attr.ensure(c))["used"])<=Attr.DAILY_PRACTICE_LIMIT)
		max_fatigue = maxf(max_fatigue,float(Form.ensure(c)["fatigue"]))
		daily_gains.append(float(Attr.ensure(c)["attributes"]["aim"])-before)
		if day in [30,180,365]:
			var dm_state := DM.state(c)
			var loaded := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
			DM.recover(loaded)
			assert(int(DM.personal(loaded)["sessions"])==day)
			assert(int(DM.personal(loaded)["minutes"])==day*60)
			assert(DM.state(loaded)["progress_days"].size()==mini(day,90))
			for length in [7,30,90]:
				var period := Progress.period(DM.state(loaded),day,length)
				assert(int(period["total"]["minutes"])==mini(day,length)*60)
				assert(int(period["total"]["sessions"])==mini(day,length))
			assert(dm_state["record_days"].size()<=30 and dm_state["history"].size()<=20)
			assert(dm_state["record_scopes"].size()<=8000 and dm_state["comparison_samples"].size()<=1700)
			print("DM_CHECKPOINT ",JSON.stringify({"day":day,"aim":Attr.ensure(c)["attributes"]["aim"],"spray":Attr.ensure(c)["attributes"]["spray"],"dm_bytes":JSON.stringify(dm_state).to_utf8_buffer().size(),"records":dm_state["record_scopes"].size(),"ms":Time.get_ticks_msec()-run_start}))
		Report.day(day,365,{"aim_gain":daily_gains[-1],"max_fatigue":max_fatigue,"session_minutes":r["minutes"],"elapsed_ms":Time.get_ticks_msec()-run_start})
	var final: Dictionary = Attr.ensure(c)["attributes"]
	assert(int(DM.personal(c)["sessions"])==365 and int(DM.personal(c)["minutes"])==21900)
	assert(s["history"].size()==20)
	assert(is_equal_approx(float(final["communication"]),float(start["communication"])))
	assert(is_equal_approx(float(final["utility"]),float(start["utility"])))
	assert(float(final["aim"])>float(start["aim"]) and float(final["spray"])>float(start["spray"]))
	var restored := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	DM.recover(restored)
	assert(int(DM.personal(restored)["sessions"])==365)
	assert(int(DM.personal(restored)["minutes"])==21900)
	assert(is_equal_approx(float(Attr.ensure(restored)["attributes"]["aim"]),float(final["aim"])))
	# Check the actual mail integration, one alert per day, opt-out and plan gate.
	var notice := Data.fresh_career()
	var ns := DM.state(notice)
	ns["servers"][0]["rows"] = [{"id":"probe","name":"Probe pro","pro":true}]
	DM._notify_pro(notice,ns,480)
	assert(Mail.state(notice)["messages"].is_empty())
	ns["subscription"] = "ELITE"
	ns["expires"] = 30*1440
	DM._notify_pro(notice,ns,480)
	DM._notify_pro(notice,ns,540)
	assert(Mail.state(notice)["messages"].size()==1)
	ns["pro_alerts"] = false
	DM._notify_pro(notice,ns,1920)
	assert(Mail.state(notice)["messages"].size()==1)
	print("DM_ENDURANCE ",JSON.stringify({"days":365,"minutes":DM.personal(c)["minutes"],"aim_before":start["aim"],"aim_after":final["aim"],"spray_before":start["spray"],"spray_after":final["spray"],"first_day_gain":daily_gains[0],"last_day_gain":daily_gains[-1],"max_fatigue":max_fatigue,"saved_sessions":DM.personal(restored)["sessions"]}))
	print("PASS: 365-day DM practice, persistence and notification limits")
	quit()
