extends SceneTree
const Form = preload("res://scripts/player_form.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Attributes = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var initial := Form.ensure(c)
	assert(initial["form"]==55.0)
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
	assert(initial["history"].size()==60)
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
	assert(int(Form.ensure(p)["steps"])==before+1)
	print("PASS: fatigue, recovery, bounded form, permanent skill, simulated impact. Kills %d/%d; wins %d/%d." % [high_kills,low_kills,high_wins,low_wins])
	quit()
