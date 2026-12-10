extends SceneTree
const Plan = preload("res://scripts/npc_training_plan.gd")
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Calendar = preload("res://scripts/career_calendar.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var p := {"id":"adaptive_probe","name":"Probe","elo":1500,"skill":65.0}
	Attr.ensure(p)
	Form.ensure(p)
	for i in range(5):
		Plan.observe(p,{"profile_match_id":i+1,"won":false,"rating":0.76,"rounds":24,"kills":10,"deaths":20,"opening_win":1,"opening_loss":4},20+i)
	assert(Plan.current(p,24).is_empty())
	var program := Plan.current(p,25)
	assert(program["focus"]=="OPENING" and program["streak"]==5 and program["opening_loss"]==20)
	assert(DM.npc_weapon(p,25)=="AK-47" and DM.npc_style(p,"AK-47",25)=="TAP")
	var before := float(Attr.ensure(p)["attributes"]["aim"])
	DM._npc_load(p,"AK-47","TAP",25,30,10)
	assert(int(program["minutes"])==30 and float(Attr.ensure(p)["attributes"]["aim"])>before)
	assert(DM.npc_minutes(p,25)==30)
	assert(Plan.current(p,32).is_empty())
	var other := {"id":"neglect_probe","skill":65.0}
	Form.ensure(other)
	for day in range(1,61): Plan.daily(other,day)
	var rust := float(other["condition"]["practice_rust"])
	assert(rust>0.0 and rust<=4.0)
	Plan.practice(other,61,60)
	assert(float(other["condition"]["practice_rust"])<rust)
	var c := Data.fresh_career()
	c["day"]=25
	Calendar.state(c)["minute"]=19*60
	var s := DM.state(c)
	var now := DM.stamp(c)
	var rows := []
	for i in range(20):
		var person := {"id":"server_%d"%i,"name":"Probe %d"%i,"skill":65.0,"elo":1000+i*100}
		var r := DM.row(person,"AK-47")
		r["joined_at"]=now-30
		r["departure_bucket"]=floori(float(now)/15.0)+1+i
		rows.append(r)
	rows[0]["club"]="TEAM"
	rows[1]["club"]="TEAM"
	rows[0]["pro"]=true
	rows[1]["pro"]=true
	s["servers"][0]["rows"]=rows
	var free := DM.server_summary(c,0)
	assert(int(free["avg_elo"])==1950 and int(free["avg_minutes"])==30 and int(free["pros"])>=2 and int(free["eta"])==45)
	assert("TEAM ×2" in free["groups"])
	s["subscription"]="PREMIUM"
	s["expires"]=now+1000
	assert(int(DM.server_summary(c,0)["eta"])==15)
	var team := "TEAM"
	var days := 0
	for day in range(1,351): days+=int(Plan.camp_day(team,day))
	assert(days==10)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(p))
	assert(Plan.current(saved,25)==program)
	print("PASS: actual match evidence, adaptive DM style, practice rust, saved plans, rare club dates and roster-based ETA")
	quit()
