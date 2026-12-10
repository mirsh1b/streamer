extends SceneTree
const Form = preload("res://scripts/player_form.gd")
const Rules = preload("res://scripts/match_controller_rules.gd")

func _initialize() -> void:
	var cases := 0
	for seed in range(50):
		for spec in [["REST",60,480],["REST",240,480],["TRAIN",30,480],["TRAIN",90,480],["SLEEP",-1,360],["SLEEP",-1,480],["SLEEP",-1,540],["MATCH",-1,480],["AIM_DUEL",-1,480]]:
			var a := {"id":"parity_%d"%seed,"development":{"consistency":45.0+seed},"dynamic_career":{"motivation":50.0+seed*0.8}}
			Form.ensure(a).merge({"form":45.0,"fatigue":52.0,"confidence":43.0,"trend":1.0,"steps":0,"strain":18.0},true)
			var b := a.duplicate(true)
			Form.update(a,spec[0],10,0.9,false,24,false,spec[2],spec[1])
			Form.update(b,spec[0],10,0.9,false,24,true,spec[2],spec[1])
			for key in ["form","fatigue","confidence","trend","steps","strain"]:
				assert(a["condition"][key]==b["condition"][key],"Controller changed "+str(key))
			assert(is_equal_approx(Form.modifier(a["condition"]),Form.modifier(b["condition"])))
			if spec[0]=="TRAIN":
				Rules.record_training(a,10,float(a["condition"]["fatigue"]),float(spec[1])/90.0)
			elif spec[0]=="MATCH": Rules.record_match(a,10,0.9,false)
			elif spec[0] in ["REST","SLEEP"]: Rules.record_recovery(a,10,spec[0])
			assert(is_equal_approx(Rules.training_factor(a),Rules.training_factor(b)))
			assert(is_equal_approx(Rules.motivation_modifier(a),Rules.motivation_modifier(b)))
			cases+=1
	var p := {"id":"npc_sleep_fixture","skill":50.0}
	Form.ensure(p)["fatigue"]=90.0
	Form.npc_sleep(p,2)
	var after := p.duplicate(true)
	Form.npc_sleep(p,2)
	assert(p==after)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(p))
	Form.npc_sleep(restored,2)
	assert(is_equal_approx(float(restored["condition"]["fatigue"]),float(p["condition"]["fatigue"])))
	for reaction in ["REST","TRAIN","CHASE"]:
		var player := {"id":"you","ranked_psychology":{"reaction":reaction,"until":11,"losses":3,"last_day":10}}
		assert(Form.tilt_strength(player,10,true)>0.0)
		assert(Form.tilt_strength(player,12,true)==0.0)
		var before := Form.tilt_strength(player,10,true)
		ControllerRules.record_ranked(player,1,10)
		assert(Form.tilt_strength(player,10,true)<before)
		ControllerRules.record_ranked(player,1,10)
		assert(Form.tilt_strength(player,10,true)==0.0)
	var human := {"id":"you"}
	for i in range(3): ControllerRules.record_ranked(human,-1,10)
	assert(Form.tilt_strength(human,10,true)>0.0)
	print("PASS: ",cases," identical-duration controller condition and motivation cases; sleep idempotence")
	quit()
