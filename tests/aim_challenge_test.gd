extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Aim = preload("res://scripts/aim_hub.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Save = preload("res://scripts/save_manager.gd")

func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	Calendar.state(c)["minute"] = 1140
	var candidates := Aim.opponents(c, 7, 42)
	if not check(candidates.size() == 7,"No available candidates"):
		return
	var id := str(candidates[0])
	var s := Aim.state(c)
	var before := int(s["elo"])
	var faceit := int(c["elo"])
	if not check(Aim.request_challenge(c,"you","RIFLE",0) == "UNAVAILABLE","Self challenge"):
		return
	Rules.set_restriction(c,id,"blocked",true)
	if not check(Aim.request_challenge(c,id,"RIFLE",0) == "UNAVAILABLE","Blocked challenge"):
		return
	Rules.set_restriction(c,id,"blocked",false)
	# Search deterministic seeds for an accepted direct request, resetting the isolated fixture.
	var accepted := false
	for seed_value in range(100):
		s["challenge_cooldown"] = {}
		if Aim.request_challenge(c,id,"RIFLE",seed_value) == "READY":
			accepted = true
			break
	if not check(accepted,"No accepted direct request"):
		return
	if not check(Aim.request_challenge(c,id,"AWP",1) == "UNAVAILABLE","Overlapping lobby"):
		return
	var save := Save.new()
	save.save_path = "user://aim_challenge_%d.json" % Time.get_ticks_usec()
	if not check(save.save_career(c),"Save failed"):
		save.free()
		return
	c = save.load_career()
	s = Aim.state(c)
	if not check(s["challenge"]["id"] == id and s["challenge"]["status"] == "READY","Private lobby lost after reload"):
		save.free()
		return
	var r := Aim.private_duel(c,1234)
	if not check(not r.is_empty() and bool(r["private"]) and int(r["elo_delta"])==0 and int(s["elo"])==before and int(c["elo"])==faceit,"Private Elo changed"):
		save.free()
		return
	if not check(Aim.private_duel(c,1234).is_empty() and int(s["private_played"])==1 and int(s["public_played"])==0,"Duplicate settlement / public count"):
		save.free()
		return
	if not check(not Aim.enter_cup(c,"AWP",2),"Private farming unlocked cup"):
		save.free()
		return
	var result := {"won":true,"player_rating":1.8,"our_score":13,"enemy_score":4,"scoreboard":[{"id":"you","team":0,"kills":27,"deaths":8},{"id":id,"team":1,"rating":0.55,"role":"AWP"}]}
	if not check(Aim.revenge_probability(result)>0.0 and Aim.revenge_probability(result)<=0.02,"Rare chance bounds"):
		save.free()
		return
	var ordinary := result.duplicate(true)
	ordinary["player_rating"] = 1.1
	if not check(Aim.revenge_probability(ordinary)==0.0,"Ordinary match produced a chance"):
		save.free()
		return
	var events := 0
	for i in range(10000):
		s["challenge"] = {}
		s["last_revenge_day"] = -10000
		c["matches"] = i+1
		if Aim.observe_faceit(c,result,i):
			events += 1
			if not check(s["challenge"]["direction"]=="IN" and s["challenge"]["id"]==id,"Wrong inviter"):
				save.free()
				return
			if not check(not Aim.observe_faceit(c,result,i),"Duplicate revenge"):
				save.free()
				return
	if not check(events>=50 and events<=250,"Unexpected revenge frequency: %d" % events):
		save.free()
		return
	s["challenge"] = {"id":id,"mode":"AWP","status":"INVITED","direction":"IN","created":int(c["day"]),"expires":int(c["day"])+2}
	if not check(Aim.accept_challenge(c),"Accept failed"):
		save.free()
		return
	if not check(Aim.cancel_challenge(c) and Aim.private_duel(c,2).is_empty(),"Cancelled lobby settled"):
		save.free()
		return
	s["challenge"] = {"id":id,"mode":"AWP","status":"INVITED","direction":"IN","created":int(c["day"]),"expires":int(c["day"])+2}
	c["day"] = int(c["day"])+3
	Aim.expire(c)
	if not check(s["challenge"]["status"]=="EXPIRED","Expired invitation persisted"):
		save.free()
		return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(save.save_path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path+suffix))
	save.free()
	print("PASS: direct challenge, save/reload, no rating abuse, one settlement, rarity %d/10000, expiry and cancellation." % events)
	quit(0)
