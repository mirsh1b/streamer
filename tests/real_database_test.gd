extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Names = preload("res://scripts/npc_nicknames.gd")
const Cups = preload("res://scripts/tournaments.gd")
const A = preload("res://scripts/player_attributes.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const Birthdays = preload("res://scripts/real_player_birthdays.gd")
const World = preload("res://scripts/faceit_world.gd")

func _initialize() -> void:
	assert(Streamers.lookup_profile("you").is_empty())
	assert(Streamers.lookup_profile("npc_899999").is_empty())
	assert(Streamers.lookup_profile("npc_900130").is_empty())
	for slot in range(Streamers.BASE_POPULATION, Streamers.LEGACY_TOTAL):
		var id := Streamers.identity(slot)
		var creator := Streamers.lookup_profile(id)
		assert(not creator.is_empty())
		assert(creator == Streamers.DATA[slot - Streamers.BASE_POPULATION])
		assert(A.talent_class(id) == str(creator["talent"]))
	var handles := {}
	for handle in Names.NAMES:
		var key := str(handle).to_lower()
		assert(not handles.has(key))
		handles[key] = true
	assert(handles.size()==1000)
	assert(Names.CATEGORIES[673]=="PRO" and Names.NAMES[673]=="Ax1Le")
	assert(Birthdays.DATES["npc_0673"]=="2002-04-29")
	var counts := {}
	for category in Names.CATEGORIES:
		counts[category] = int(counts.get(category,0))+1
	assert(int(counts["PRO"])==241)
	assert(int(counts.get("VETERAN",0))>=15 and int(counts.get("STREAMER",0))>=10)
	assert(int(counts.get("FACEIT",0))+int(counts.get("CIS",0))+int(counts.get("ANIME",0))+int(counts.get("DEAD_INSIDE",0))+int(counts.get("OLD_SCHOOL",0))>=600)
	assert(Names.TALENT_IDS.size()==20 and Names.PROMISING_IDS.size()==75)
	var teams := {}
	var players := {}
	for division in Data.scene_rosters():
		assert(division["teams"].size()==16)
		var visited := {}
		for edition in range(1,17):
			var entries := Cups._entrants(division["teams"],edition)
			assert(entries.size()==3)
			for tag in entries:
				visited[tag]=true
		assert(visited.size()==16)
		for club in division["teams"]:
			assert(not teams.has(club["tag"]))
			teams[club["tag"]]=true
			assert(club["players"].size()==5)
			for handle in club["players"]:
				assert(handles.has(str(handle).to_lower()))
				assert(not players.has(str(handle).to_lower()))
				players[str(handle).to_lower()]=true
	assert(teams.size()==48 and players.size()==240)
	assert(Names.NAMES[30]=="donk" and Names.NAMES[31]=="m0NESY" and Names.NAMES[35]=="ZywOo")
	var donk := {"id":"npc_0030","name":"donk","skill":91.0}
	var dev := A.ensure(donk)
	assert(dev["age"]==18)
	assert(A.age_on_day(dev,21)==19)
	assert(A.age_on_day(dev,20)==18)
	var before := dev["attributes"].duplicate(true) as Dictionary
	dev.erase("birth_reference_v1")
	dev["birth_day"] = -29*365
	donk["career_life"] = {"birth_day":dev["birth_day"]}
	A.ensure(donk)
	assert(dev["age"]==18 and donk["career_life"]["birth_day"]==dev["birth_day"])
	assert(dev["attributes"]==before)
	A.sync_age(donk,366,false)
	assert(dev["age"]==19)
	# A loaded career is dated independently of when the public data was retrieved.
	var loaded := {"day":366,"faceit_players":[donk]}
	dev.erase("birth_reference_v1")
	dev["birth_day"] = -29*365
	donk["career_life"]["birth_day"] = dev["birth_day"]
	World._migrate_reference_ages(loaded)
	assert(dev["age"]==19 and dev["age_day"]==366 and loaded["real_birthdays_v2"])
	var monesy := A.ensure({"id":"npc_0031","name":"m0NESY","skill":90.0})
	assert(monesy["age"]==20)
	var zywoo := A.ensure({"id":"npc_0035","name":"ZywOo","skill":94.0})
	assert(zywoo["age"]==25)
	assert(Birthdays.DATES.size()+Birthdays.UNKNOWN.size()==Names.REAL_PROFILES.size()+Streamers.DATA.size())
	for id in Birthdays.DATES:
		var bday := Birthdays.birth_day(str(id),A.EPOCH)
		assert(bday<1)
		var sample := A.ensure({"id":str(id),"skill":60.0})
		assert(sample["birth_day"]==bday)
		assert(int(sample["age"])>=13 and int(sample["age"])<=65)

	for i in range(4):
		assert(not players.has(Names.NAMES[i].to_lower()))
	var known_roles_checked := 0
	for id in Names.REAL_PROFILES:
		var reference: Dictionary = Names.REAL_PROFILES[id]
		if not bool(reference.get("role_known",false)): continue
		var profile := {"id":str(id),"skill":float(reference["base"])}
		A.ensure(profile)
		assert(profile["preferred_role"]==reference["role"],"Known reference role mismatch for %s"%str(id))
		known_roles_checked += 1
	assert(known_roles_checked==102)
	var ids := {"donk":"npc_0030","m0NESY":"npc_0031","Ax1Le":"npc_0673"}
	for nick in ["sh1ro","apEX","b1t","flameZ","mezii"]:
		ids[nick] = "npc_%04d" % Names.NAMES.find(nick)
	for nick in ids:
		var p := {"id":ids[nick],"name":nick,"skill":50.0}
		var model := A.ensure(p)
		assert(model.get("real_profile_v1",false))
		assert(p["preferred_role"]==Names.REAL_PROFILES[ids[nick]]["role"])
		if nick=="Ax1Le":
			assert(float(model["potential"])>=88.0 and int(model["reference_profile_version"])==1)
			assert(A.overall(model)>=80.0)
		for key in A.MECHANICS+A.MENTAL:
			assert(float(model["attributes"][key])<=A.attribute_limit(model,key))
	print("PASS: real database: 1000 mixed unique handles, 48 clubs, 240 unique core players, cup rotation")
	quit()
