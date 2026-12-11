extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const FaceitUI = preload("res://scripts/faceit_ui.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	var p := {"id":"npc_0000","name":"Presence probe","elo":700,"skill":40.0,"development":{"age":25},"career_life":{}}
	c["faceit_players"] = [p]
	# The online count includes the signed-in human account; this fixture measures NPC presence only.
	Accounts.sign_out(c)
	var day_found := -1
	var minute_found := -1
	for day in range(2, 60):
		c["day"] = day
		for hour in range(24):
			c["calendar"] = {"minute":hour*60}
			if Activity.can_play(c,p,day,hour*60) and not Rules.online_at(str(p["id"]),day,hour):
				day_found = day
				minute_found = hour*60
				break
		if day_found>0:
			break
	assert(day_found>0,"Expected a scheduled player hidden by the legacy random filter.")
	c["day"] = day_found
	c["calendar"] = {"minute":minute_found}
	assert(Rules.available(c,str(p["id"]),day_found,minute_found))
	assert(Rules.online_count(c)==1)
	print("Scheduled player: ",Rules.presence(c,str(p["id"])),"; queue eligible: true; online count: ",Rules.online_count(c))
	assert(Rules.presence(c,str(p["id"]))=="ONLINE")
	assert(Rules.availability_reason(c,str(p["id"])).is_empty())
	assert(Rules.presence(c,str(p["id"]),[p["id"]])=="PARTY")
	c["live_faceit"] = {"active":[{"lobby":{"ours":[p],"theirs":[]}}]}
	assert(Rules.presence(c,str(p["id"]))=="IN MATCH")
	assert(Rules.online_count(c)==1)
	assert(Rules.online_snapshot(c)["in_match"]==1)
	assert(Rules.online_snapshot(c)["searching"]==0)
	assert(Rules.availability_reason(c,str(p["id"]))=="IN MATCH")
	c["live_faceit"] = {"active":[]}
	c["shared_faceit_queue"]={"entries":{str(p["id"]):{"since":0}}}
	var snapshot := Rules.online_snapshot(c)
	assert(snapshot["searching"]==1 and snapshot["in_match"]==0)
	assert(snapshot["queue_elo_bands"]==[1,0,0,0])
	assert(snapshot["queue_levels"]==[0,1,0,0,0,0,0,0,0,0])
	p["elo"]=4200
	var elite_snapshot := Rules.online_snapshot(c)
	assert(elite_snapshot["queue_levels"][9]==1 and elite_snapshot["searching"]==1)
	p["elo"]=700
	assert(Rules.queue_elo_band(999)==0 and Rules.queue_elo_band(1000)==1)
	assert(Rules.queue_elo_band(2000)==2 and Rules.queue_elo_band(3000)==3)
	# AIM DUEL is a busy presence, not offline. Its UI tint and lifetime must
	# agree with the exact reservation and stop when the real duel ends.
	c["shared_faceit_queue"]["entries"].erase(str(p["id"]))
	Activity.reserve_aim(p,day_found,minute_found,15)
	assert(Rules.presence(c,str(p["id"]))=="AIM DUEL")
	assert(FaceitUI.is_busy_presence("AIM DUEL"))
	assert(FaceitUI.presence_color("AIM DUEL")==Color("#ffb35a"))
	Activity.finish_aim(p,day_found,minute_found,15,7)
	var duel_end: int=(day_found-1)*1440+minute_found+7
	c["day"]=floori(float(duel_end)/1440.0)+1
	c["calendar"]={"minute":posmod(duel_end,1440)}
	assert(Rules.presence(c,str(p["id"]))=="ON BREAK","AIM DUEL must end at the settled match duration")
	Activity.ledger(p)["until"] = (day_found-1)*1440+minute_found+30
	assert(Rules.presence(c,str(p["id"]))=="ON BREAK")
	assert(Rules.online_count(c)==0)
	assert(not Rules.available(c,str(p["id"]),day_found,minute_found))
	print("PASS: scheduled presence, party admission, active matches and recovery agree with online count.")
	quit()
