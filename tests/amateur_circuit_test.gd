extends SceneTree
const Game=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const R=preload("res://scripts/amateur_roster.gd")
const C=preload("res://scripts/amateur_circuit.gd")
const Pro=preload("res://scripts/pro_career.gd")
const A=preload("res://scripts/faceit_accounts.gd")
const Rules=preload("res://scripts/faceit_rules.gd")
const Activity=preload("res://scripts/npc_activity.gd")
const Calendar=preload("res://scripts/career_calendar.gd")
func _initialize()->void:
	var c:=Game.fresh_career()
	c["matches"]=30
	World.ensure_world(c)
	var d:=R.draft(c)
	for id in Rules.social(c)["friends"].slice(0,4):
		d["members"].append(id)
		d["requests"][id]={"day":1,"status":"ACCEPTED"}
	assert(Pro.create_amateur(c,"Five"))
	assert(not C.register(c),"No fabricated opposition")
	var roster: Array=[]
	for p in c["faceit_players"]:
		if p["id"] in R.members(c) or not R.membership_reason(c,str(p["id"])).is_empty(): continue
		roster.append(p)
		if roster.size()==20: break
	assert(roster.size()==20)
	for i in range(4):
		var key: String="qa_mix_%d"%i
		var ids: Array=[]
		for p in roster.slice(i*5,i*5+5):
			p["career_life"]["mix"]=key
			ids.append(p["id"])
		c["living_world"]["mixes"][key]={"name":"QA Club %d"%i,"roster":ids,"created":1,"maps":0,"wins":0}
	assert(C.register(c))
	assert(not C.register(c))
	var e:=C.current(c)
	assert(e["day"]==5 and e["reserved"].size()==19)
	c["day"]=5
	var own:=str(R.members(c)[0])
	assert(Activity.commitment(c,A.owner(c,own),5,1080)=="TEAM MATCH DAY")
	assert(C.player_reserve(c,5)==1)
	assert(C.player_reserve(c,6)==0)
	c["calendar"]={"minute":1050,"energy":100}
	assert(not Calendar.reason(c,"FACEIT").is_empty())
	var elo:=int(c["elo"])
	var prior:=int(c["matches"])
	var tournaments: Dictionary=load("res://scripts/tournaments.gd").state(c)
	tournaments["last_day"]=4
	tournaments["next_start"]=100
	Calendar.advance(c,30,false,[])
	assert(int(Calendar.state(c)["energy"])==80 and int(Calendar.state(c)["minute"])==1140)
	assert(int(Pro.state(c)["amateur"]["matches"])==1)
	assert(e["results"].size()==2 and e["round"]==1 and e["day"]==12)
	assert(e["results"][0]["kind"]=="PLAYED" and e["results"][1]["kind"]=="PLAYED")
	assert(e["results"][0]["participants"].size()==10)
	assert(int(A.owner(c,own)["career_life"]["amateur_maps"])==1)
	assert(int(c["elo"])==elo and int(c["matches"])==prior)
	assert(C.advance(c,true)==0,"duplicate settlement")
	var saved: Dictionary=JSON.parse_string(JSON.stringify(e))
	assert(saved["results"].size()==2 and saved["finalists"].size()==2)
	c["day"]=12
	# The remaining NPC final resolves even when the player does not attend.
	C.advance(c,false)
	assert(C.current(c).is_empty())
	assert(C.state(c)["archive"][0]["results"].size()==3)
	assert(C.advance(c,true)==0)
	assert(C.state(c)["archive"].size()==1)
	var human_maps:=int(Pro.state(c)["amateur"]["matches"])
	c["day"]=18
	assert(C.auto_schedule(c))
	assert(not C.auto_schedule(c))
	e=C.current(c)
	assert(e["day"]==19 and C.Format.human_index(e)==-1 and e["reserved"].size()==20)
	assert(R.can_recruit(c),"NPC-only cups must not lock human recruitment")
	assert(C.player_reserve(c,19)==0)
	c["day"]=19
	assert(C.advance(c,false)==0)
	assert(e["results"].size()==2)
	assert(e["results"][0]["kind"]=="PLAYED" and e["results"][1]["kind"]=="PLAYED","NPC index zero is not the human")
	assert(e["day"]==26)
	c["day"]=26
	assert(C.advance(c,false)==0)
	assert(C.current(c).is_empty())
	var final: Dictionary=C.state(c)["archive"][0]["results"][2]
	assert(final["best_of"]==3 and final["kind"]=="PLAYED")
	assert(final["maps"].size() in [2,3])
	var seen: Array=[]
	var wins: Dictionary={}
	for row in final["maps"]:
		assert(not row["map"] in seen and row["scoreboard"].size()==10)
		seen.append(row["map"])
		wins[row["winner"]]=int(wins.get(row["winner"],0))+1
	assert(wins[final["winner"]]==2)
	assert(int(Pro.state(c)["amateur"]["matches"])==human_maps and int(c["elo"])==elo)
	assert(C.state(c)["archive"].size()==2)
	print("PASS real teams, calendar reservation, two actual semifinals, NPC progress, no Elo changes, missed final and archive; autonomous NPC cup and actual BO3")
	quit()
