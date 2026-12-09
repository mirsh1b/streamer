extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const RatingModel = preload("res://scripts/match_rating.gd")
const A = preload("res://scripts/player_attributes.gd")
const F = preload("res://scripts/player_form.gd")
const Roles = preload("res://scripts/role_system.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	A.ensure(c)
	F.ensure(c)
	var lobby := {"ours":[],"theirs":[],"our_avg":650.0,"enemy_avg":650.0}
	for i in range(10):
		var p := Data.fresh_career()
		p["id"] = "you" if i==0 else "qa_%d"%i
		p["name"] = p["id"]
		p["development"] = c["development"].duplicate(true)
		p["condition"] = c["condition"].duplicate(true)
		p["preferred_role"] = Roles.ROLES[i%5]
		p["role"] = Roles.ROLES[i%5]
		lobby["ours" if i<5 else "theirs"].append(p)
	var sum := 0.0
	var human := 0.0
	var below_one := 0
	var human_below_one := 0
	var rounds := 0
	var sim := Sim.new()
	for n in range(60):
		var result := sim.simulate_match(c,"MIRAGE",n+42,lobby)
		var count: int = result["rounds"].size()
		rounds += count
		for row in result["scoreboard"]:
			var rating := float(row["rating"])
			assert(rating==RatingModel.calculate(float(row["kills"]),float(row["deaths"]),float(row["assists"]),float(row["kas"])/count,count))
			sum += rating
			below_one += int(rating<1.0)
			assert(rating<=float(result["scoreboard"][int(result["mvp_index"])]["rating"]))
		human += float(result["player_rating"])
		human_below_one += int(float(result["player_rating"])<1.0)
	print("RATING: 60 matches, rounds=",rounds," mean=",sum/600.0," human=",human/60.0," below 1.0=",below_one," human below 1.0=",human_below_one)
	assert(sum/600.0>=0.90 and sum/600.0<=1.10 and below_one>100 and human_below_one>0)
	assert(RatingModel.calculate(30,10,5,0.9,24)>RatingModel.calculate(10,20,3,0.5,24))
	assert(RatingModel.calculate(0,0,0,0,0)==0.0)
	var d := A.ensure(c)
	A.train(c,"AIM")
	A.train(c,"UTILITY")
	var previous := 1.0
	for i in range(5):
		A.practice(c,"MIRAGE","ENTRY",1.0,false,"FACEIT",24)
		var gain := float(A.progress_state(d)["last"]["gain"])
		print("PRACTICE: match=",i+1," gain=",gain)
		assert(gain>0.0 and gain<previous)
		previous = gain
	# The entire legal five-match day can learn; unlimited direct calls cannot.
	for i in range(10):
		A.practice(c,"MIRAGE","ENTRY",1.0,false,"FACEIT",24)
	var total := float(d["training_units"])
	for i in range(20):
		A.train(c,"AIM")
		A.practice(c,"MIRAGE","ENTRY",1.0,false,"FACEIT",24)
	assert(is_equal_approx(float(d["training_units"]),total))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(is_equal_approx(float(A.progress_state(A.ensure(saved))["match_overflow"]),A.MATCH_OVERFLOW_LIMIT))
	c["day"] = 2
	A.sync_age(c,2)
	assert(float(A.progress_state(d)["match_overflow"])==0.0)
	A.practice(c,"MIRAGE","ENTRY",1.0,false,"FACEIT",24)
	assert(float(A.progress_state(d)["last"]["gain"])>previous)
	var heavy := Data.fresh_career()
	var light := Data.fresh_career()
	for day in range(1,6):
		for i in range(2):
			F.update(heavy,"TRAIN",day)
		for i in range(3):
			F.update(heavy,"MATCH",day,1.0,true,24)
			F.update(heavy,"REST",day)
		F.update(heavy,"SLEEP",day,1.0,false,24,false,540)
		F.update(light,"TRAIN",day)
		F.update(light,"MATCH",day,1.0,true,24)
		F.update(light,"SLEEP",day,1.0,false,24,false,540)
		print("FATIGUE: day=",day," heavy=",F.ensure(heavy)["fatigue"]," overload=",F.strain(F.ensure(heavy))," light=",F.ensure(light)["fatigue"])
	var condition := F.ensure(heavy)
	assert(F.strain(condition)>=20.0 and float(condition["fatigue"])>=8.0)
	assert(F.strain(F.ensure(light))==0.0)
	assert(F.modifier(condition)<F.modifier(F.ensure(light)))
	var restored: Dictionary = JSON.parse_string(JSON.stringify(heavy))
	assert(F.strain(F.ensure(restored))==F.strain(condition))
	var strain_before := F.strain(condition)
	for i in range(10):
		F.update(heavy,"REST",6)
	assert(F.strain(condition)==strain_before and float(condition["fatigue"])>0.0)
	for day in range(6,10):
		F.update(heavy,"SLEEP",day,1.0,false,24,false,540)
		print("RECOVERY: day=",day," fatigue=",condition["fatigue"]," overload=",F.strain(condition))
	assert(F.strain(condition)==0.0 and float(condition["fatigue"])==0.0)
	var legacy := Data.fresh_career()
	F.ensure(legacy).erase("strain")
	assert(F.strain(F.ensure(legacy))==0.0)
	print("PASS: calibrated ratings, diminishing match learning, persistent overload, save and recovery")
	quit()
