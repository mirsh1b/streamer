extends SceneTree
const Parties=preload("res://scripts/npc_parties.gd")
const Chemistry=preload("res://scripts/team_chemistry.gd")
const LinkPlans=preload("res://scripts/link_group_plans.gd")
const Special=preload("res://scripts/special_npc.gd")

func _initialize() -> void:
	var players: Array=[]
	var c: Dictionary={"team_chemistry":{}}
	var graph: Dictionary=c["team_chemistry"]
	for i in range(1300):
		var id:=Special.ID if i==0 else "npc_%04d"%i
		players.append({"id":id,"elo":650+(i*137)%3100,"career_life":{"relations":{},"social_bonds":{},"club":"club_%d"%(i/5) if i%7<3 else ""},"community_reputation":float(i%85)})
		graph[id]={}
	for i in range(players.size()):
		var p: Dictionary=players[i]
		var life: Dictionary=p["career_life"]
		for j in range(1,25):
			var other: Dictionary=players[(i+j*13)%players.size()]
			var id: String=other["id"]
			var games:=1+(i+j)%30
			var record: Array=[games,mini(games,3),0,j,30,1+i%30,float((i+j*9)%100)]
			graph[p["id"]][id]=record if j%7!=0 else ["invalid"]
			if j%3==0: life["relations"][id]=4 if j%6==0 else -3
			if j%5==0: life["social_bonds"][id]={"status":"FRIEND","trust":68,"games":5,"tension":0,"cooldown":i%3}
	c["link_groups"]={"groups":{"test":{"owner":"npc_0004","members":["npc_0004","npc_0011"],"plan":{"day":13,"status":"PENDING"}}}}
	players[4]["career_life"]["relations"]["npc_0011"]=4
	players[11]["career_life"]["relations"]["npc_0004"]=4
	# Compare the old full contact enumeration and decision logic with the new
	# filtered, single-validation path. Include queue changes, plans and feuds.
	var before:=c.duplicate(true)
	var old_times: Array[int]=[]
	var new_times: Array[int]=[]
	var groups:=0
	for tick in range(36):
		var pool: Array=[]
		for i in range(players.size()):
			if (i+tick)%7==0 or (i*3+tick)%13==0: pool.append(players[i])
		var day:=1+tick*4
		var minute:=720+(tick%4)*120
		var a:=Time.get_ticks_usec()
		var expected:=legacy_form(pool,day,minute,c)
		old_times.append(Time.get_ticks_usec()-a)
		a=Time.get_ticks_usec()
		var actual:=Parties.form(pool,day,minute,c)
		new_times.append(Time.get_ticks_usec()-a)
		assert(expected==actual,"Party selection differs at tick %d"%tick)
		groups+=actual.size()
		var available: Dictionary={}
		for p in pool: available[p["id"]]=true
		for p in pool.slice(0,20):
			var id: String=p["id"]
			assert(Chemistry.partners(c,id,day,available)==Chemistry.partners(c,id,day).filter(func(q): return available.has(q["id"])))
			for member in graph[id]:
				assert(Chemistry.willing(c,id,member,day,tick)==legacy_willing(c,id,member,day,tick))
	assert(c==before and groups>0)
	old_times.sort()
	new_times.sort()
	print("BENCH: median party formation old=",old_times[18]," us new=",new_times[18]," us; identical groups=",groups)
	print("PASS: optimized party selection and chemistry exactly match legacy choices")
	quit()

static func legacy_willing(c: Dictionary,a: String,b: String,day: int,session: int) -> bool:
	var v := Chemistry.row(c,a,b)
	if Special.is_identity(a) or Special.is_identity(b):
		# No cold auto-stacks; sustained positive chemistry can earn a rare party.
		if v.is_empty() or int(v[0])<12 or Chemistry._score_valid(v,day)<70.0: return false
		var pair := [a,b]
		pair.sort()
		if posmod(("%s/%s/%d/%d/solo"%[pair[0],pair[1],day,session]).hash(),100)>=12: return false
	if v.is_empty() or int(v[0])<8 or Chemistry._score_valid(v,day)>=43.0: return true
	var ids := [a,b]
	ids.sort()
	return posmod(("%s/%s/%d/%d/chemistry-retry"%[ids[0],ids[1],day,session]).hash(),100)<25

static func legacy_form(players: Array,day: int,minute: int,c: Dictionary = {}) -> Array:
	var ordered := players.duplicate()
	ordered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return str(a["id"])<str(b["id"]))
	var by_id := {}
	var clubs := {}
	for p in ordered:
		var id := str(p["id"])
		by_id[id] = p
		var club := str(p.get("career_life",{}).get("club",""))
		if not club.is_empty():
			if not clubs.has(club):
				clubs[club] = []
			clubs[club].append(id)
	var planned := LinkPlans.partners(c,day,minute,by_id)
	if not planned.is_empty():
		ordered.sort_custom(func(a,b):
			var x := str(a["id"])
			var y := str(b["id"])
			return planned.has(x) if planned.has(x)!=planned.has(y) else x<y)
	var taken := {}
	var groups: Array = []
	var session := floori(float(minute)/240.0)
	for host in ordered:
		var id := str(host["id"])
		if taken.has(id):
			continue
		var key := "%s/%d/%d/npc-party-v2" % [id,day,session]
		var roll := posmod(key.hash(),100)
		# A modest extra opportunity to initiate a club session, not a
		# guaranteed party. The extra roll may only recruit clubmates.
		var club_only := roll>=Parties.PARTY_INITIATIVE and not planned.has(id)
		if not planned.has(id) and (roll>=Parties.PARTY_INITIATIVE+Parties.CLUB_INITIATIVE_BONUS or (club_only and Parties.club_id(host).is_empty())):
			continue
		var life: Dictionary = host.get("career_life",{})
		var contacts: Array = life.get("relations",{}).keys()
		var seen := {}
		for member in contacts: seen[member]=true
		for source in [life.get("social_bonds",{}).keys(),clubs.get(str(life.get("club","")),[])]:
			for member in source:
				if not seen.has(member):
					seen[member]=true
					contacts.append(member)
		for partner in Chemistry.partners(c,id,day):
			if not seen.has(partner["id"]):
				seen[partner["id"]]=true
				contacts.append(partner["id"])
		var ranked: Array = []
		for raw in contacts:
			var member := str(raw)
			if member==id or taken.has(member) or not by_id.has(member):
				continue
			var person: Dictionary = by_id[member]
			var teammate := Parties.same_club(host,person)
			if club_only and not teammate: continue
			var gap := absf(float(host["elo"])-float(person["elo"]))
			var row := Parties.bond(host,person)
			var chemistry := Chemistry.row(c,id,member)
			var affinity := Chemistry.score(chemistry,day)
			var familiar := not chemistry.is_empty() and int(chemistry[0])>=5 and affinity>=56.0 and Parties.compatible(host,person,row) and int(row["cooldown"])<=day
			if (mini(int(host["elo"]),int(person["elo"]))<2000 and gap>1000.0) or (not Parties.can_group(host,person,day,row) and not familiar): continue
			if not legacy_willing(c,id,member,day,session): continue
			if not Parties.reputation_willing(host,person,day,session): continue
			var score := float(row["trust"])*2.0-float(row["tension"])*2.0+minf(30.0,float(row["games"]))-gap/100.0+float(posmod((key+member).hash(),25))+(affinity-50.0)*1.25
			score+=(Parties.reputation(person)-50.0)*0.6
			if teammate: score+=Parties.CLUB_PARTNER_PREFERENCE
			if member in planned.get(id,[]): score+=1000.0
			ranked.append({"id":member,"score":score})
		ranked.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["score"])>float(b["score"]) if a["score"]!=b["score"] else str(a["id"])<str(b["id"]))
		var group: Array = [host]
		var limit := int(planned[id].size()) if planned.has(id) else (3 if posmod((key+"/size").hash(),100)<40 else 2)
		for option in ranked:
			var person: Dictionary = by_id[option["id"]]
			# Friends of friends are welcome, but not rivals or people cooling off.
			var allowed := true
			for existing in group:
				var row := Parties.bond(existing,person)
				if not Parties.reputation_willing(existing,person,day,session) or not Parties.reputation_willing(person,existing,day,session) or not Parties.compatible(existing,person,row) or int(row["cooldown"])>day or (mini(int(existing["elo"]),int(person["elo"]))<2000 and absf(float(existing["elo"])-float(person["elo"]))>1000.0) or not legacy_willing(c,str(existing["id"]),str(person["id"]),day,session):
					allowed=false
					break
			if not allowed:
				continue
			group.append(person)
			if group.size()==limit:
				break
		if group.size()>1:
			for member in group:
				taken[str(member["id"])]=true
			groups.append(group)
	return groups
