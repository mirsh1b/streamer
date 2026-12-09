extends SceneTree
const Parties = preload("res://scripts/npc_parties.gd")

func person(id: String,elo: int,club: String="") -> Dictionary:
	return {"id":id,"elo":elo,"career_life":{"relations":{},"club":club}}

func _initialize() -> void:
	var a := person("a",4000,"NAVI")
	var b := person("b",2800,"NAVI")
	var c := person("c",3300,"NAVI")
	assert(Parties.friends(a,b))
	for i in range(10):
		Parties.interact(a,b,1,1,true,true)
	var row := Parties.bond(a,b)
	assert(row["games"]==10 and row["wins"]==10 and row["trust"]>=90)
	assert(row==Parties.bond(b,a))
	Parties.interact(a,b,2,-2,true,false)
	assert(Parties.friends(a,b) and Parties.bond(a,b)["games"]==11)
	for i in range(8):
		Parties.interact(a,b,3,-2,true,false)
	row=Parties.bond(a,b)
	assert(row["status"]=="FORMER" and row["cooldown"]==17)
	assert(not Parties.can_group(a,b,3))
	for i in range(20):
		Parties.interact(a,b,10,2)
	assert(not Parties.friends(a,b),"Cooldown must not be bypassed by positive contact")
	Parties.interact(a,b,17,1)
	assert(Parties.friends(a,b))
	var restored: Array=JSON.parse_string(JSON.stringify([a,b,c]))
	assert(Parties.bond(restored[0],restored[1])==Parties.bond(a,b))
	assert(Parties.bond(restored[1],restored[0])==Parties.bond(a,b))
	var players: Array=[a,b,c]
	for i in range(60):
		var p:=person("p%d"%i,2600+i*30,"team%d"%floori(float(i)/5.0))
		players.append(p)
	var feuding := [person("f1",2000,"T"),person("f2",2000,"T"),person("f3",2000,"T")]
	feuding[0]["career_life"]["relations"]["f3"]=-1
	feuding[2]["career_life"]["relations"]["f1"]=-1
	for day in range(1,21):
		for group in Parties.form(feuding,day,1080):
			assert(group.size()==2)
	var first:=Parties.form(players,20,1080)
	assert(not first.is_empty())
	assert(first==Parties.form(players,20,1120))
	var seen:={}
	for group in first:
		assert(group.size() in [2,3])
		for p in group:
			assert(not seen.has(p["id"]))
			seen[p["id"]]=true
	for i in range(40):
		Parties.interact(a,person("new%d"%i,3900),30,2)
	assert(a["career_life"]["social_bonds"].size()<=Parties.BOND_LIMIT)
	print("PASS: persistent mutual trust, 19 counted matches, friendship durability, breakup and 14-day recovery, stable groups, bounded records")
	quit()
