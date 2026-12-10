extends SceneTree
const Aim = preload("res://scripts/aim_hub.gd")
const Activity = preload("res://scripts/npc_activity.gd")

static func verify() -> void:
	# Compare the same player, day and condition. Only contract tier changes.
	var p := {"id":"activity_probe","name":"Probe","elo":2500,"matches":900,"career_life":{"club":""},"condition":{"fatigue":0.0}}
	var c := {"day":1,"club_market":{"clubs":{"TEST":{"tier":2,"roster":[{"id":"activity_probe","daily":300}]}}},"living_world":{}}
	var base := Aim.activity_weight(c,p)
	p["career_life"]["club"] = "TEST"
	var ratios := []
	var expected := [0.265,0.125,0.060]
	for tier in range(3):
		c["club_market"]["clubs"]["TEST"]["tier"] = tier
		var ratio := Aim.activity_weight(c,p)/base
		assert(is_equal_approx(ratio,expected[tier]))
		ratios.append(ratio)
	# The old and new decisions share exactly the same identity/hour rolls.
	var old_fans := 0
	var fans := 0
	var old_willing := 0
	var willing := 0
	for i in range(1000):
		var npc := {"id":"npc_%04d"%i}
		var old_fan := posmod(str(npc["id"]).hash(),1000)<4
		old_fans += int(old_fan)
		fans += int(Aim.money_enthusiast(npc))
		for day in range(1,31):
			for hour in [10,14,18,21]:
				var roll := Activity.life_roll(npc,day,"cash-interest/%d"%hour,10000)
				var before := roll<(2400 if old_fan else 12)
				var after := Aim.money_wants(npc,day,hour)
				assert(not before or after)
				old_willing += int(before)
				willing += int(after)
	assert(fans>old_fans and fans<15)
	assert(willing>old_willing and willing<old_willing*1.7)
	assert(willing<120000*0.005,"Cash interest must stay rare")
	print("AIM INTEREST: tier ratios T3/T2/T1=",ratios," fans ",old_fans," -> ",fans,"; interested player-hours ",old_willing," -> ",willing," / 120000")
	print("PASS: rare professionals, modest cash interest, no lost previous interest")

func _initialize() -> void:
	verify()
	quit()
