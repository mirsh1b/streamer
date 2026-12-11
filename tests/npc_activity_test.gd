extends SceneTree
const A = preload("res://scripts/npc_activity.gd")
const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Form = preload("res://scripts/player_form.gd")
const TrainingMemo = preload("res://scripts/npc_training_plan.gd")
const LifePhase = preload("res://scripts/npc_life_phase.gd")
func _initialize() -> void:
	var calendar_probe: Dictionary={"id":"calendar_retention_probe"}
	A.record_calendar(calendar_probe,1,"pro_demo",1)
	A.record_calendar(calendar_probe,3650,"pro_demo",2)
	assert(A.ledger(calendar_probe)["calendar"].has("1") and A.ledger(calendar_probe)["calendar"].has("3650"),"Completed training calendar must retain all career years.")
	var c := Data.fresh_career()
	var p := {"id":"npc_probe","skill":90.0,"career_life":{"club":"unknown"},"development":{"age":22}}
	assert(A.category(p)=="T3")
	var day := 1
	while A.day_type(p,day)!="NORMAL" or not A.can_play(c,p,day,19*60):
		day+=1
	assert(not A.can_play(c,p,day,8*60))
	assert(A.can_play(c,p,day,19*60))
	var counted:=p.duplicate(true)
	for i in range(64):
		A.record(counted,day,0,true)
	assert(A.count(counted,day)==64 and A.week_count(counted,day)==64)
	assert(A.can_play(c,counted,day,19*60),"Counts alone must not block a rested NPC")
	A.record(p,day,19*60)
	assert(not A.can_play(c,p,day,19*60+1))
	var division: Dictionary = Data.scene_rosters()[0]
	var teams: Array = division["teams"]
	var entrants := A.entrants(teams,1)
	p["career_life"]["club"] = entrants[0]
	var cup_start := LifePhase.cup_start(day+1)
	c["tournaments"]={"next_start":cup_start,"edition":0,"events":[],"archive":[]}
	for d in range(cup_start,cup_start+4):
		assert(A.club_day(c,p,d))
		assert(A.commitment(c,p,d,12*60).is_empty())
		assert(not A.can_play(c,p,d,0,true)) # Legacy day-only catch-up.
		assert(A.commitment(c,p,d,19*60)==("" if d==cup_start+1 else "IN TOURNAMENT"))
	assert(A.commitment(c,p,day,22*60)!="PREPARING FOR TOURNAMENT")
	assert(not A.club_day(c,p,cup_start+4))
	if teams.size()>3:
		var outsider := p.duplicate(true)
		outsider["career_life"]["club"] = str(teams[3]["tag"])
		assert(not A.club_day(c,outsider,cup_start))
	c["tournaments"]={"next_start":day+15,"edition":1,"events":[],"archive":[{"name":"TEST CUP","start":day+1,"teams":entrants,"finished":true}]}
	assert(A.tournament(c,p,day+2)=="TEST CUP")
	var public := p.duplicate(true)
	public["id"] = "npc_0123"
	A.reserve_activity(public,day+2,18*60,90,"IN TOURNAMENT")
	assert(A.LifeTime.status(public,day+2,19*60+29)=="IN TOURNAMENT")
	assert(A.LifeTime.status(public,day+2,19*60+30).is_empty())
	var overnight: Dictionary={}
	A.LifeTime.reserve(overnight,day,23*60+30,90,"TEAM PRACTICE")
	assert(A.LifeTime.status(overnight,day+1,59)=="TEAM PRACTICE")
	assert(A.LifeTime.status(overnight,day+1,60).is_empty())
	c["faceit_players"] = [public]
	c["day"] = day+2
	c["calendar"] = {"minute":19*60}
	assert(A.commitment_for(c,"npc_0123",day+2,19*60)=="IN TOURNAMENT")
	assert(A.commitment_for(c,"npc_alt_0123_1",day+2,19*60)=="PLAYER BUSY")
	assert(not A.can_account(c,"npc_alt_0123_1",day+2,19*60))
	assert(Rules.party_reason(c,"npc_0123")=="IN TOURNAMENT")
	assert(Rules.party_invite_reason(c,"npc_0123")=="IN TOURNAMENT")
	assert(Rules.request_party(c,"npc_0123",true,false)=="IN TOURNAMENT")
	assert(Rules.validate_party(c,["npc_0123"])=="IN TOURNAMENT")
	assert(not Rules.available(c,"npc_0123",day+2,19*60))
	assert(Rules.presence(c,"npc_0123",["npc_0123"])=="IN TOURNAMENT")
	assert(Rules.presence_detail(c,"npc_0123","IN TOURNAMENT")=="TEST CUP")
	assert(Rules.presence(c,"npc_alt_0123_1")=="PLAYER BUSY")
	assert(Rules.presence_detail(c,"npc_alt_0123_1","PLAYER BUSY").is_empty())
	assert(Rules.party_accept_reason(c,"npc_0123")=="IN TOURNAMENT")
	# The rotating club calendar now reserves regular fixtures independently
	# of the human. The first day after the cup can be a Sunday league round.
	# Verify those reservations, then put the live-match fixture on a free day.
	var live_day := day+5
	for offset in range(14):
		c["day"] = live_day
		var commitment := A.commitment(c,public,live_day,19*60)
		if commitment.is_empty(): break
		assert(Rules.presence(c,"npc_0123",["npc_0123"])==commitment)
		assert(not A.can_account(c,"npc_alt_0123_1",live_day,19*60))
		live_day+=1
	c["day"] = live_day
	assert(A.commitment(c,public,live_day,19*60).is_empty(),"No unreserved day for the live-match fixture")
	c["live_faceit"] = {"active":[{"lobby":{"ours":[{"id":"npc_alt_0123_1"}],"theirs":[]}}]}
	assert(Rules.presence(c,"npc_0123",["npc_0123"])=="IN MATCH")
	assert(Rules.presence(c,"npc_alt_0123_1")=="IN MATCH")
	assert(Rules.availability_reason(c,"npc_0123")=="IN MATCH")
	assert(A.category({"id":"npc_mix","career_life":{"mix":"mix_1"}})=="SEMI_PRO")
	assert(A.category({"id":"npc_stream","npc_category":"STREAMER"})=="STREAMER")
	assert(A.week_count(p,day)==A.count(p,day))
	var restored: Dictionary=JSON.parse_string(JSON.stringify(p))
	assert(A.count(restored,day)==A.count(p,day))
	var modes := {}
	for i in range(1000):
		var candidate := {"id":"schedule_probe_%04d"%i,"skill":50.0,"development":{"age":23}}
		var mode := A.chronotype(candidate)
		modes[mode] = int(modes.get(mode,0))+1
		var hours := 0
		for hour in range(24):
			hours += int(A.scheduled_at(candidate,1,hour*60))
		assert(hours>0 and hours<=17)
		if A.day_type(candidate,1)=="NORMAL" and mode=="NIGHT":
			assert(A.scheduled_at(candidate,1,23*60))
			assert(A.scheduled_at(candidate,1,2*60))
			assert(not A.scheduled_at(candidate,1,12*60))
		elif A.day_type(candidate,1)=="NORMAL" and mode=="MORNING":
			assert(A.scheduled_at(candidate,1,8*60))
			assert(not A.scheduled_at(candidate,1,23*60))
	assert(modes.has("NIGHT") and modes.has("MORNING") and modes.has("DAY"))
	# Rare days are deterministic across save/load and distinct per person.
	var pro := {"id":"pro_night_probe","career_life":{"club":"unknown"},"skill":90.0}
	var worker := {"id":"worker_probe","skill":40.0,"development":{"age":29}}
	for i in range(100):
		worker["id"]="worker_probe_%d"%i
		if A.category(worker)=="CASUAL":
			break
	assert(A.category(worker)=="CASUAL")
	var leave_day := -1
	var night_day := -1
	var schedules := {}
	for d in range(1,3661):
		var window := A.schedule(pro,d)
		schedules[str(window)] = true
		if A.day_type(pro,d)=="LATE NIGHT" and night_day<0:
			night_day=d
		if A.day_type(worker,d)=="DAY LEAVE" and leave_day<0:
			leave_day=d
	assert(schedules.size()>20 and night_day>0 and leave_day>0)
	var empty := Data.fresh_career()
	Form.ensure(pro)["fatigue"]=0.0
	var night_window := A.schedule(pro,night_day)
	assert(night_window.x>night_window.y)
	assert(A.scheduled_at(pro,night_day,night_window.x))
	assert(A.scheduled_at(pro,night_day+1,120))
	assert(A.scheduled_at(pro,night_day+1,night_window.y-1))
	assert(not A.scheduled_at(pro,night_day+1,night_window.y) or A.schedule(pro,night_day+1).x<=night_window.y)
	Form.ensure(worker)["fatigue"]=0.0
	var at := A.schedule(worker,leave_day).x
	assert(A.can_play(empty,worker,leave_day,at))
	for i in range(9):
		A.record(worker,leave_day,0,true)
	assert(A.can_play(empty,worker,leave_day,at))
	A.record(worker,leave_day,at)
	assert(not A.can_play(empty,worker,leave_day,at+1))
	at = int(A.ledger(worker)["until"])-(leave_day-1)*1440
	assert(A.count(worker,leave_day)==10)
	assert(A.can_play(empty,worker,leave_day,at),"No cap after ten maps, with recovery and time available")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(worker))
	assert(A.day_type(copy,leave_day)==A.day_type(worker,leave_day))
	assert(A.schedule(copy,leave_day)==A.schedule(worker,leave_day))
	assert(A.count(copy,leave_day)==10)
	assert(A.week_count(copy,leave_day)==10)
	assert(A.can_play(empty,copy,leave_day,at,true))
	Form.ensure(copy)["fatigue"]=80.0
	assert(not A.can_play(empty,copy,leave_day,at),"Fatigue still blocks matches")
	var before_recovery := float(Form.ensure(copy)["fatigue"])
	A.recover_break(copy,leave_day,at)
	var recovered := float(Form.ensure(copy)["fatigue"])
	assert(recovered<=before_recovery)
	A.recover_break(copy,leave_day,at)
	assert(float(Form.ensure(copy)["fatigue"])==recovered)
	# Weekly activity is a property of the calendar, not a save/load reroll.
	assert(A.weekday(1)==1 and A.weekday(5)==5 and A.weekday(6)==6 and A.weekday(7)==0)
	# Cup dates follow the current calendar and skip the winter/summer breaks.
	var first_cup := A.cup_start_on_or_after(3)
	var later_cup := A.cup_start_on_or_after(18)
	assert(first_cup>=3 and later_cup>=18)
	for start in [first_cup,later_cup]:
		assert(A.weekday(start)==3)
		for offset in range(4):
			assert(not LifePhase.offseason(start+offset))
	var schedule_c := {"day":1,"tournaments":{"next_start":1000,"events":[],"archive":[]}}
	var weekday_pairs := 0
	var weekend_pairs := 0
	for d in range(1,29):
		var fixtures := A.regular_fixtures(schedule_c,d)
		var used := {}
		for fixture in fixtures:
			var first := str(fixture["tag"])
			var second := str(fixture["opponent"])
			assert(first!=second and not used.has(first) and not used.has(second))
			assert(A.regular_opponent(first,d)==second and A.regular_opponent(second,d)==first)
			assert(A.regular_fixture(schedule_c,d,first)["opponent"]==second)
			used[first]=true
			used[second]=true
		if A.weekend(d): weekend_pairs+=fixtures.size()
		else: weekday_pairs+=fixtures.size()
	assert(weekday_pairs>0 and weekend_pairs==2*weekday_pairs)
	schedule_c["tournaments"]["next_start"]=3
	for d in range(3,7): assert(A.regular_fixtures(schedule_c,d).is_empty())
	var weekday_intents := 0
	var weekend_intents := 0
	var weekday_minutes := 0
	var weekend_minutes := 0
	for i in range(500):
		var candidate := {"id":"weekend_probe_%04d"%i,"skill":45.0,"development":{"age":24}}
		for d in range(1,15):
			var minutes := A.forecast_ranked_minutes(candidate,d)
			if A.weekend(d): weekend_minutes+=minutes
			else: weekday_minutes+=minutes
			for hour in [10,14,18,22]:
				if A.wants_ranked(candidate,d,hour*60):
					if A.weekend(d): weekend_intents+=1
					else: weekday_intents+=1
	assert(weekend_minutes*10>weekday_minutes*4)
	assert(weekend_intents*10>weekday_intents*4)
	print("WEEKLY: weekday intents=",weekday_intents," weekend intents=",weekend_intents," weekday available minutes=",weekday_minutes," weekend available minutes=",weekend_minutes," club rounds=",weekday_pairs,"/",weekend_pairs)
	_test_schedule_memo()
	_test_prechecked_routine_and_training()
	print("PASS: uncapped match counts, cooldown, professional schedule, cup reserve, persistence.")
	quit()

# The memo is derived runtime data, not a save field or a daily frozen
# availability decision. Check both invalidation keys and the worker path.
func _test_schedule_memo() -> void:
	var checked := 0
	for day in [1,2,5,6,7,31,365,364,1]:
		for i in range(1000):
			var p := {"id":"memo_probe_%04d"%i,"skill":45.0+float(i%40),"development":{"age":16+i%22},"career_life":{"club":"unknown" if i%11==0 else "","mix":"mixed" if i%13==0 else ""}}
			var kind := A.category(p)
			var reaction := A.rating_reaction(p,day)
			assert(A.day_type(p,day)==A._day_type_uncached(p,day,kind,reaction))
			var expected := A._schedule_uncached(p,day,kind)
			assert(A.schedule(p,day)==expected and A.schedule(p,day)==expected)
			checked+=1
	var probe := {"id":"memo_mutating_probe","skill":70.0,"development":{"age":20},"career_life":{"club":"","mix":""},"ranked_psychology":{"reaction":"REST","until":7}}
	var day := 7
	for club in ["","unknown",""]:
		probe["career_life"]["club"]=club
		for reaction in ["REST","CHASE","TRAIN",""]:
			probe["ranked_psychology"]["reaction"]=reaction
			var kind := A.category(probe)
			assert(A.day_type(probe,day)==A._day_type_uncached(probe,day,kind,A.rating_reaction(probe,day)))
			assert(A.schedule(probe,day)==A._schedule_uncached(probe,day,kind))
			assert(A.schedule(probe,day+1)==A._schedule_uncached(probe,day+1,kind))
			var worker := Thread.new()
			assert(worker.start(func(): return [A.day_type(probe,day),A.schedule(probe,day)])==OK)
			assert(worker.wait_to_finish()==[A.day_type(probe,day),A.schedule(probe,day)])
	assert(A._day_type_days.size()<=A.MEMO_DAYS and A._schedule_days.size()<=A.MEMO_DAYS)
	print("PASS: exact schedule memo across ",checked," identity/day probes; transfers, psychology, expiry, rewind and worker isolation.")


func _training_motivation_oracle(p: Dictionary,day: int) -> float:
	var id := str(p.get("id",""))
	var phase := floori(float(day+TrainingMemo._roll(id,"routine-offset",28))/28.0)
	var base := 0.85+float(TrainingMemo._roll(id,"discipline",31))/100.0
	if TrainingMemo._roll(id,"routine/%d"%phase,100)<8:
		base *= 0.30
	if not TrainingMemo.current(p,day).is_empty():
		base *= 1.35 if base>=0.65 else 1.05
	return clampf(base,0.20,1.55)

func _test_prechecked_routine_and_training() -> void:
	var c := Data.fresh_career()
	var checks := 0
	for day in [1,2,5,6,31,365,3650,2]:
		for i in range(250):
			var p := {"id":"probe_%04d"%i,"skill":40.0+float(i%40),"development":{"age":16+i%22},"career_life":{"club":"unknown" if i%11==0 else "","mix":"mixed" if i%13==0 else ""},"ranked_psychology":{"reaction":["REST","CHASE","TRAIN",""][i%4],"until":day},"adaptive_training":{"plan":{"start":day-1,"until":day+1} if i%3==0 else {}},"condition":{"fatigue":float(i%90)}}
			assert(TrainingMemo.motivation(p,day)==_training_motivation_oracle(p,day))
			p["adaptive_training"]["plan"] = {}
			assert(TrainingMemo.motivation(p,day)==_training_motivation_oracle(p,day))
			for minute in [120,480,660,720,900,1140,1260,1410]:
				var old: Dictionary = p.duplicate(true)
				var fresh: Dictionary = p.duplicate(true)
				if not A.personal_busy(old,day,minute) and not A.aim_busy(old,day,minute):
					assert(not A.personal_busy(fresh,day,minute) and not A.aim_busy(fresh,day,minute))
					assert(A.routine_status(c,old,day,minute)==A.routine_status(c,fresh,day,minute,false,true))
					assert(old==fresh,"Prechecked path changed NPC state")
					checks+=1
	assert(TrainingMemo._motivation_days.size()<=TrainingMemo.MOTIVATION_MEMO_DAYS)
	var probe := {"id":"probe_worker"}
	var thread := Thread.new()
	assert(thread.start(func(): return TrainingMemo.motivation(probe,3651))==OK)
	assert(thread.wait_to_finish()==_training_motivation_oracle(probe,3651))
	print("PASS: ",checks," exact prechecked routines, 4000 live training motivation comparisons, worker and long-date cache bounds")
