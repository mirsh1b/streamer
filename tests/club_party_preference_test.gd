extends SceneTree
const Parties = preload("res://scripts/npc_parties.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")

func pair(club: String,sample: int = -1) -> Array:
	var a := {"id":"club_qa_a","elo":1800,"career_life":{"club":club,"relations":{"club_qa_b":4}}}
	var b := {"id":"club_qa_b","elo":1800,"career_life":{"club":club,"relations":{"club_qa_a":4}}}
	if sample>=0:
		a["id"]="club_qa_host_%d"%sample
		b["id"]="club_qa_partner_%d"%(sample*7919+13)
		a["career_life"]["relations"]={b["id"]:4}
		b["career_life"]["relations"]={a["id"]:4}
	# Identical saved friendships: isolate club preference from baseline trust.
	var saved: Dictionary={"trust":70,"status":"FRIEND","tension":0,"cooldown":0}
	Parties._store(a,b,saved)
	Parties._store(b,a,saved)
	return [a,b]

func _initialize() -> void:
	var teammates := pair("QA")
	var club_sessions := 0
	var friend_sessions := 0
	# Multiple IDs avoid the correlated hash rolls of a single deterministic duo.
	for sample in range(24):
		var club_pair:=pair("QA",sample)
		var friend_pair:=pair("",sample)
		for day in range(1,61):
			for minute in [480,720,960,1200]:
				var groups := Parties.form(club_pair,day,minute)
				if not groups.is_empty(): club_sessions+=1
				if not Parties.form(friend_pair,day,minute).is_empty(): friend_sessions+=1
				assert(groups.size()<=1)
	assert(club_sessions>friend_sessions,"Same club should increase eligible party proposals")
	assert(float(club_sessions)/maxf(1.0,friend_sessions)<1.30,"Keep the preference modest")
	assert(club_sessions<5760,"Do not guarantee club parties")
	# ELO, availability, conflicts and cooldowns remain hard constraints.
	var far := pair("QA")
	far[1]["elo"]=5000
	var feud := pair("QA")
	Parties.interact(feud[0],feud[1],1,-8)
	var cool := pair("QA")
	var saved := Parties.bond(cool[0],cool[1])
	saved["cooldown"]=200
	Parties._store(cool[0],cool[1],saved)
	Parties._store(cool[1],cool[0],saved)
	for day in range(2,32):
		assert(Parties.form(far,day,1080).is_empty())
		assert(Parties.form(feud,day,1080).is_empty())
		assert(Parties.form(cool,day,1080).is_empty())
		assert(Parties.form([teammates[0]],day,1080).is_empty())
	# A poorly cooperating pair retains the same chemistry penalty.
	var c: Dictionary={Chemistry.FIELD:{}}
	Chemistry._store(c[Chemistry.FIELD],"club_qa_a","club_qa_b",[20,2,0,0,300,1,10.0],1)
	var weak := 0
	for day in range(1,31):
		for minute in [480,720,960,1200]:
			if not Parties.form(teammates,day,minute,c).is_empty(): weak+=1
	assert(weak<60)
	# Real admission and team assignment retain the club duo and Elo balance.
	var lobby: Array=teammates.duplicate()
	for i in range(8):
		lobby.append({"id":"solo_%d"%i,"elo":1800,"career_life":{}})
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234
	var admitted:=0
	for day in range(1,31):
		var groups:=Parties.form(lobby,day,1080)
		var pool:=lobby.duplicate()
		var group:=Parties.take(groups,pool,3,rng)
		if group.is_empty(): continue
		var balanced:=Parties.balance(lobby,Parties.ids(group))
		assert(balanced.size()==2 and balanced[0].size()==5 and balanced[1].size()==5)
		assert(teammates[0] in balanced[0] and teammates[1] in balanced[0])
		assert(pool.size()==8)
		admitted+=1
	assert(admitted>0)
	assert(not Parties.same_club(teammates[0],{"id":"npc_alt_hidden","career_life":{"club":"QA"}}))
	print("PASS: club party preference ",club_sessions," vs ",friend_sessions,"/5760 eligible sessions; weak chemistry ",weak,"/120; admitted ",admitted,"/30; availability, ELO, feud, cooldown and alias guards")
	quit()
