extends SceneTree
# Pure, constructed-state checks. No world generation or clock simulation.
const LFG=preload("res://scripts/underground_lfg.gd")
const Queue=preload("res://scripts/shared_faceit_queue.gd")

func _initialize() -> void:
	assert(LFG.compatible_elo(613,850))
	assert(LFG.compatible_elo(613,1000))
	assert(LFG.compatible_elo(613,1613))
	assert(not LFG.compatible_elo(613,1614))
	assert(not LFG.compatible_elo(613,3500))
	assert(LFG.compatible_elo(3200,3500))
	assert(LFG.compatible_elo(1990,2400))
	assert(LFG.compatible_elo(1999,2999))
	assert(not LFG.compatible_elo(1999,3000))
	assert(LFG.compatible_elo(2000,6000))
	assert(LFG.compatible_elo(6000,2000))
	assert(not LFG.compatible_elo(6000,1999))
	var c: Dictionary={"day":1,"calendar":{"minute":600},"shared_faceit_queue":{"entries":{"a":{"since":590,"until":650},"b":{"since":590,"until":650}}}}
	var s:=LFG.state(c)
	s["groups"]["a"]={"members":["a","b"],"phase":"QUEUED","role":"AWP","posted":585,"until":650,"matches":0}
	var a: Dictionary={"id":"a","elo":700}
	var b: Dictionary={"id":"b","elo":750}
	assert(LFG.members(c,"a")==["a","b"])
	# Legacy full duos remain visible but have no vacancy.
	assert(LFG.listing_rows(c).size()==1)
	assert(LFG.public_rows(c).is_empty())
	assert(not LFG.join_target_reason(c,["a","b"]).is_empty())
	var vacancy: Dictionary=c.duplicate(true)
	var row: Dictionary=LFG.state(vacancy)["groups"]["a"]
	row["phase"]="OPEN"
	row["target"]=2
	assert(not LFG.join_target_reason(vacancy,["a","b"]).is_empty())
	row["target"]=3
	assert(LFG.public_rows(vacancy).size()==1)
	assert(LFG.join_target_reason(vacancy,["a","b"]).is_empty())
	assert(not LFG.join_target_reason(vacancy,["b","a"]).is_empty())
	row["phase"]="BREAK"
	assert(not LFG.join_target_reason(vacancy,["a","b"]).is_empty())
	row["phase"]="OPEN"
	row["target"]=2
	row["members"]=["a"]
	assert(LFG.join_target_reason(vacancy,["a"]).is_empty())
	row.erase("target")
	assert(LFG.join_target_reason(vacancy,["a"]).is_empty())
	row["until"]=600
	assert(not LFG.join_target_reason(vacancy,["a"]).is_empty())
	assert(LFG.ready_groups(c,[a]).is_empty())
	assert(LFG.ready_groups(c,[a,b]).size()==1)
	var half: Dictionary={"ours":[a],"theirs":[],"party_groups":[]}
	assert(LFG.invalid_members(c,half)==["a"])
	assert(Queue.invite(c,half,1,600)==["a"])
	assert(Queue.queued(c,"a") and Queue.queued(c,"b"))
	var split: Dictionary={"ours":[a],"theirs":[b],"party_groups":[["a","b"]]}
	assert(LFG.invalid_members(c,split).size()==2)
	var together: Dictionary={"ours":[a,b],"theirs":[],"party_groups":[["a","b"]]}
	assert(LFG.invalid_members(c,together).is_empty())
	# A rating change between queue refresh and the offer must not admit a
	# stale incompatible duo. The exact 2000 threshold restores eligibility.
	a["elo"]=1999
	b["elo"]=4000
	assert(LFG.ready_groups(c,[a,b]).is_empty())
	assert(LFG.invalid_members(c,together).size()==2)
	a["elo"]=2000
	assert(LFG.ready_groups(c,[a,b]).size()==1)
	assert(LFG.invalid_members(c,together).is_empty())
	a["elo"]=700
	b["elo"]=750
	var saved: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(LFG.members(saved,"b")==["a","b"])
	Queue.consume(saved,together)
	assert(LFG.state(saved)["groups"]["a"]["phase"]=="PLAYING")
	assert(LFG.public_rows(saved).is_empty())
	assert(not Queue.queued(saved,"a") and not Queue.queued(saved,"b"))
	LFG.finish(saved,together,true,{"a":a,"b":b})
	assert(LFG.state(saved)["groups"].is_empty() or LFG.state(saved)["groups"]["a"]["phase"]=="BREAK")
	LFG.prune(c,{"a":{"until":650}},601)
	assert(LFG.state(c)["groups"].is_empty())
	assert(LFG.locked(c).is_empty())
	print("PASS: public LFG rank limits, atomic offers, persistence and retirement")
	quit()
