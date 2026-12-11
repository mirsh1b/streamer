extends SceneTree
const Form = preload("res://scripts/player_form.gd")
const Injuries = preload("res://scripts/player_injuries.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Market = preload("res://scripts/club_market.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Attributes = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	_feedback_regression()
	# A tired NPC recovers even if excluded from FACEIT or booked for a cup.
	var veteran := {"id":"npc_test_sleep","skill":85.0}
	var condition := Form.ensure(veteran)
	condition["fatigue"] = 100.0
	var old_steps := int(condition["steps"])
	Form.npc_sleep(veteran,2)
	var recovered := float(condition["fatigue"])
	assert(recovered>=46.0 and recovered<=64.0)
	assert(Form.freshness(condition)==100.0-recovered)
	Form.npc_sleep(veteran,2)
	assert(float(condition["fatigue"])==recovered)
	assert(int(condition["steps"])==old_steps+1)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(veteran))
	Form.npc_sleep(saved,2)
	assert(float(saved["condition"]["fatigue"])==recovered)
	Form.npc_sleep(veteran,3)
	assert(float(condition["fatigue"])<recovered)
	for day in range(4,369):
		Form.npc_sleep(veteran,day)
		Form.npc_training_load(veteran,day)
		for map_index in range(3):
			Form.update(veteran,"MATCH",day,1.0,true,24,true)
		assert(Form.freshness(condition)>0.0)
	assert(float(veteran["skill"])==85.0)
	assert(condition["history"].size()==1827,"NPC condition history must retain every sleep, training and match transition.")
	assert(int(condition["history"][0]["day"])==2,"The oldest NPC condition event must remain available.")
	var c := Data.fresh_career()
	World.ensure_world(c)
	var initial := Form.ensure(c)
	assert(initial["form"]==55.0)
	initial["fatigue"] = 50.0
	Form.npc_sleep(c,2)
	assert(float(initial["fatigue"])==50.0)
	initial["fatigue"] = 0.0
	var base := float(c["skill"])
	for i in range(8):
		Form.update(c,"TRAIN",i+1)
	assert(float(initial["fatigue"])>=90.0)
	var tired := Form.modifier(initial)
	Form.update(c,"REST",9)
	assert(float(initial["fatigue"])==88.0)
	for d in range(10,14):
		Form.update(c,"SLEEP",d)
	assert(float(initial["fatigue"])==0.0)
	assert(Form.modifier(initial)>tired)
	assert(float(c["skill"])==base)
	for i in range(100):
		Form.update(c,"MATCH" if i%3!=0 else "REST",i+12,0.7 if i%2==0 else 1.3,i%2==0)
		for key in ["form","fatigue","confidence"]:
			assert(float(initial[key])>=0.0 and float(initial[key])<=100.0)
	assert(initial["history"].size()==113,"Player condition history must not be capped at 60 entries.")
	var peak := c.duplicate(true)
	var slump := c.duplicate(true)
	peak["condition"].merge({"form":90.0,"fatigue":0.0,"confidence":80.0},true)
	slump["condition"].merge({"form":20.0,"fatigue":85.0,"confidence":25.0},true)
	var lobby := World.make_lobby(c,[],"MIRAGE",45)
	var high_kills := 0
	var low_kills := 0
	var high_wins := 0
	var low_wins := 0
	var sim := Sim.new()
	for seed_value in range(1,81):
		var a := sim.simulate_match(peak,"MIRAGE",seed_value,lobby.duplicate(true))
		high_kills += int(a["scoreboard"][0]["kills"])
		high_wins += int(a["won"])
		var b := sim.simulate_match(slump,"MIRAGE",seed_value,lobby.duplicate(true))
		low_kills += int(b["scoreboard"][0]["kills"])
		low_wins += int(b["won"])
	assert(high_kills>low_kills and high_wins>low_wins,"Form must affect live match results.")
	assert(high_wins<80 and low_wins>0,"No form state should guarantee wins or losses against similar opponents.")
	var p: Dictionary = c["faceit_players"][0]
	var before := int(Form.ensure(p)["steps"])
	c["day"] = int(c["day"])+1
	World.advance_world(c)
	assert(int(Form.ensure(p)["steps"])>=before+1)
	print("PASS: fatigue, recovery, bounded form, permanent skill, simulated impact. Kills %d/%d; wins %d/%d." % [high_kills,low_kills,high_wins,low_wins])
	_injury_regression()
	_injury_balance_guards()
	quit()

func _injury_regression() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 85
	var c := Data.fresh_career()
	c["injury_seed"] = 17265
	World.ensure_world(c)
	var healthy := Form.modifier(Form.ensure(c))
	var e := Injuries.start_episode(c,1,2,rng)
	assert(not e.is_empty())
	assert(c["condition"]["injury_history"].size()==1 and c["condition"]["injury_history"][0]["event"]=="INJURY")
	assert(Form.modifier(Form.ensure(c)) < healthy-10.0)
	assert(not Calendar.reason(c,"FACEIT").is_empty())
	assert(not Calendar.reason(c,"TRAINING").is_empty())
	assert(Calendar.reason(c,"REST").is_empty())
	assert(World.make_lobby(c,[],"MIRAGE",45).is_empty())
	assert(not Pro.play(c,false))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Injuries.blocked(saved,1))
	var end_day := int(e["end"])
	assert(Injuries.daily(saved,int(e["leave_until"]),17265,false)["event"]=="RETURNED")
	assert(not Injuries.blocked(saved,int(e["leave_until"])))
	assert(Injuries.penalty(Form.ensure(saved))>0.0)
	assert(Injuries.daily(saved,int(e["leave_until"]),17265,false).is_empty())
	assert(Injuries.daily(saved,end_day,17265,false)["event"]=="RECOVERED")
	assert(saved["condition"]["injury_history"].size()==3,"Injury, return and full recovery must remain in the lifetime medical history.")
	assert(saved["condition"]["injury_history"][-1]["event"]=="RECOVERED")
	assert(Injuries.penalty(Form.ensure(saved))==0.0)
	var team := Market.lineup(c,"POL",false)
	assert(team.size()==5)
	var injured_id := str(team[0]["id"])
	var npc := World.profile(c,injured_id)
	assert(not npc.is_empty())
	Injuries.start_episode(npc,1,2,rng)
	assert(not Activity.can_play(c,npc,1,1080,true))
	var replacement := Market.lineup(c,"POL",false)
	assert(replacement.size()==5)
	assert(not replacement.any(func(p: Dictionary) -> bool: return str(p["id"])==injured_id))
	print("PASS: injury blocks activities, survives JSON, returns gradually, and club uses healthy reserve.")

# Keep injuries an occasional career event rather than a recurring time gate.
func _injury_balance_guards() -> void:
	assert(is_equal_approx(Injuries.chance({}),0.0000125))
	assert(Injuries.chance({"fatigue":100.0,"strain":60.0}) <= 0.00001875)
	for severity in range(4):
		for seed_value in range(1,101):
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var p := {"id":"you","condition":{"fatigue":0.0,"strain":0.0}}
			var e := Injuries.start_episode(p,10,severity,rng)
			assert(not e.is_empty())
			assert(Injuries.blocked(p,10)==(severity>0))
			assert(int(e["leave_until"])-10 <= [0,5,18,45][severity])
			assert(int(e["end"])-10 <= [5,14,53,135][severity])
			assert(Injuries.practice_factor(p["condition"])>=0.5)
			var saved: Dictionary = JSON.parse_string(JSON.stringify(p))
			assert(Injuries.daily(saved,10,1).is_empty())
			if severity>0:
				assert(Injuries.daily(saved,int(e["leave_until"]),1,false)["event"]=="RETURNED")
				assert(not Injuries.blocked(saved,int(e["leave_until"])))
			assert(Injuries.daily(saved,int(e["end"]),1,false)["event"]=="RECOVERED")
			assert(Injuries.penalty(saved["condition"])==0.0)
			assert(Injuries.daily(saved,int(e["end"]),1).is_empty())
			assert(Injuries.daily(saved,int(e["end"])+89,1).is_empty())
	print("PASS: 400 injury episodes, duration caps, recovery, save/load, and 90-day cooldown.")

# Same identity, same random stream and base ability, different streaks.
# Temporary match feedback must never create a huge permanent skill gap.
func _feedback_regression() -> void:
	var total := 0.0
	for i in range(100):
		var hot := {"id":"npc_qa_%d"%i,"skill":85.0,"development":{"consistency":85.0}}
		Form.ensure(hot).merge({"form":55.0,"fatigue":0.0,"confidence":50.0,"trend":0.0,"steps":0},true)
		var cold := hot.duplicate(true)
		for day in range(1,61):
			Form.npc_sleep(hot,day)
			Form.npc_sleep(cold,day)
			Form.update(hot,"MATCH",day,1.35,true,22,true)
			Form.update(cold,"MATCH",day,0.75,false,22,true)
		var gap := Form.modifier(Form.ensure(hot))-Form.modifier(Form.ensure(cold))
		assert(gap>0.0 and gap<18.0)
		total+=gap
		assert(float(hot["skill"])==85.0 and float(cold["skill"])==85.0)
		# Existing careers converge too, without rewriting historical results.
		var restored: Dictionary=JSON.parse_string(JSON.stringify(cold))
		restored["condition"]["form"]=0.0
		restored["condition"]["confidence"]=0.0
		for day in range(61,81):
			Form.npc_sleep(restored,day)
			Form.update(restored,"MATCH",day,1.0,false,22,true)
		assert(float(restored["condition"]["form"])>25.0)
	print("PASS: bounded NPC form feedback; mean temporary duel-power gap ",total/100.0)
