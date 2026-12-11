extends SceneTree
const Special=preload("res://scripts/special_npc.gd")

func profile(day: int, history: Variant) -> Dictionary:
	return {"id":Special.ID,"special_npc_joined_day":1,"elo":1650,"skill":50.0,"matches":3,"history":history,"arthas_feed":{"stage":Special.arc_stage(day-1),"last_day":day-100,"serial":0,"posts":[]}}

func posts(p: Dictionary) -> Array:
	return p["arthas_feed"]["posts"]

func _initialize() -> void:
	var day:=100
	var stale:=profile(day,[{"day":1,"won":false},{"day":2,"won":false},{"day":100,"won":true}])
	Special.daily_post(stale,day)
	assert(posts(stale).is_empty(),"Months-old losses must not create a fresh losing-streak post")
	var missing:=profile(day,[{"day":99},{"day":99,"won":null},{"day":100,"won":true}])
	Special.daily_post(missing,day)
	assert(posts(missing).is_empty(),"Unknown outcomes are not losses")
	var damaged:=profile(day,[null,12,{"day":"bad","won":false},{"day":99,"griefed_by":null}])
	Special.daily_post(damaged,day)
	assert(posts(damaged).is_empty())
	var invalid:=profile(day,{})
	Special.daily_post(invalid,day)
	assert(posts(invalid).is_empty())
	assert(not Special.profile_status(invalid,day,"ru").is_empty())
	var losing:=profile(day,[{"day":95,"won":false},{"day":99,"won":false},{"day":100,"won":true}])
	Special.daily_post(losing,day)
	assert(posts(losing).size()==1 and posts(losing)[0]["kind"]=="MATCH_REACTION")
	Special.daily_post(losing,day+1)
	assert(posts(losing).size()==1)
	var grief:=profile(day,[{"day":99,"griefed_by":"npc_gen_17"}])
	Special.daily_post(grief,day)
	assert(posts(grief).size()==1 and posts(grief)[0]["text"].contains("руинит"))
	var queued:=profile(day,[{"day":99,"griefed_by":"npc_gen_17","profile_match_id":"grief-99"}])
	queued["arthas_feed"]["last_day"]=day-3
	Special.daily_post(queued,day)
	assert(posts(queued).is_empty() and queued["arthas_feed"].has("pending_grief"),"A recent grievance must survive the post cooldown")
	queued=JSON.parse_string(JSON.stringify(queued))
	queued["history"]=[]
	Special.daily_post(queued,day+18)
	assert(posts(queued).size()==1 and posts(queued)[0]["kind"]=="MATCH_REACTION" and posts(queued)[0]["profile_match_id"]=="grief-99","A queued grievance must publish when the cooldown clears")
	Special.daily_post(queued,day+19)
	assert(posts(queued).size()==1,"A queued grievance must not publish twice")
	var future:=profile(day,[{"day":101,"griefed_by":"npc_gen_17"}])
	Special.daily_post(future,day)
	assert(posts(future).is_empty())
	var after:=profile(1200,[{"day":1198,"won":true},{"day":1199,"won":true},{"day":1200,"won":true}])
	Special.daily_post(after,1200)
	assert(posts(after).size()==1,"Active NPC still posts after the authored arc")
	assert(posts(after)[0]["text"].contains("удовольствие") or posts(after)[0]["text"].contains("спокойно"))
	after["retired_day"]=1201
	Special.daily_post(after,1300)
	assert(posts(after).size()==1)
	# Four years of deterministic synthetic match history, a persisted feed,
	# skipped/inactive days and round-trips. No Elo or skill intervention.
	var p: Dictionary={"id":Special.ID,"special_npc_joined_day":1,"elo":1650,"skill":50.0,"matches":0,"history":[]}
	var count:=0
	var after_count:=0
	var milestones:=0
	for d in range(1,1461):
		if d%7<5:
			for i in range(3):
				p["matches"]+=1
				p["history"].append({"day":d,"won":(d+i)%5<2})
				if p["history"].size()>20: p["history"].pop_front()
		var serial:=int(p.get("arthas_feed",{}).get("serial",0))
		Special.daily_post(p,d)
		var new_serial:=int(p["arthas_feed"].get("serial",0))
		if new_serial>serial:
			count+=1
			milestones+=int(posts(p).back()["kind"]!="MATCH_REACTION")
			after_count+=int(d>1096 and posts(p).back()["kind"]=="MATCH_REACTION")
		Special.daily_post(p,d)
		assert(int(p["arthas_feed"]["serial"])==new_serial)
		assert(posts(p).size()<=Special.POST_LIMIT)
		assert(int(p["elo"])==1650 and float(p["skill"])==50.0)
		if d%90==0: p=JSON.parse_string(JSON.stringify(p))
	assert(milestones==Special.ARC_POSTS.size() and after_count>0)
	print("PASS: EvilArthas recent results, incomplete history, confirmed grief, active aftermath, 1460-day feed; posts=",count," milestones=",milestones," aftermath reactions=",after_count," matches=",p["matches"])
	quit()
