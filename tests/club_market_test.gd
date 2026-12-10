extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Market = preload("res://scripts/club_market.gd")
const Pro = preload("res://scripts/pro_career.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var s := Market.state(c)
	assert(s["clubs"].size()==Data.club_tags().size())
	for tag in Data.club_tags():
		assert(s["clubs"].has(tag))
	var used := {}
	for tag in s["clubs"]:
		var b: Dictionary = s["clubs"][tag]
		assert(b["roster"].size()==6)
		for d in b["roster"]:
			assert(not used.has(d["id"]))
			used[d["id"]]=true
		assert(Market.lineup(c,tag,false).size()==5)
	var pol := Market.club(c,"POL")
	var balance := int(pol["cash"])
	var payroll := Market.wage_bill(c,"POL")
	c["day"] = 2
	Market.advance(c)
	var expected := balance+Market.SPONSOR[0]-Market.OPERATIONS[0]-payroll+int(pol["transfer_in"])-int(pol["transfer_out"])
	assert(int(pol["cash"])==expected)
	var after := int(pol["cash"])
	Market.advance(c)
	assert(int(pol["cash"])==after)
	Market.transfer(c,"POL","LBC",100)
	assert(int(pol["cash"])==after+100)
	var saved := int(pol["cash"])
	pol["cash"]=0
	assert(not Market.affordable(c,"POL",20))
	pol["cash"]=saved
	var agents := Market.free_agents(c)
	for agent in agents:
		assert(str(agent["career_life"]["club"]).is_empty())
	var ps := Pro.state(c)
	ps["contract"]={"tag":"POL","tier":"T3","daily":20,"start":2,"end":100,"duration":56,"buyout":100}
	c["preferred_role"]="ENTRY"
	c["role_skills"]["ENTRY"]=1.0
	ps["confidence"]=40
	c["day"]=5
	Pro._update_selection(c)
	assert(int(ps["bench_since"])>0)
	c["role_skills"]["ENTRY"]=100.0
	c["skill"]=100.0
	ps["confidence"]=100
	Pro._update_selection(c)
	assert(int(ps["bench_since"])==0)
	var five := Market.lineup(c,"POL",true)
	assert(five[0]["id"]=="you")
	var lobby := {"ours":five,"theirs":Market.lineup(c,"LBC",false)}
	Market.prepare_lobby(lobby,"MIRAGE")
	assert(lobby["role_plan_ours"]["roles"]["you"]=="ENTRY")
	var occupied := {}
	for member in five:
		assert(not occupied.has(member["role"]))
		occupied[member["role"]]=true
	c["day"]=100
	Market.advance(c)
	used.clear()
	for tag in s["clubs"]:
		for d in s["clubs"][tag]["roster"]:
			assert(not used.has(d["id"]))
			used[d["id"]]=true
		assert(Market.lineup(c,tag,false).size()==5)
	assert(not s["news"].is_empty())
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(Market.state(restored)["last_day"]==100)
	# Explicit boundary and old-save fallback checks.
	for tier in range(3):
		var minimum: int = Market.CONTRACT_DAYS[tier]
		assert(not Market.transfer_eligible({"career_life":{"joined":10}},{},10+minimum-1,tier))
		assert(Market.transfer_eligible({"career_life":{"joined":10}},{},10+minimum,tier))
		assert(not Market.transfer_eligible({"career_life":{"joined":1}},{"signed_day":100},100+minimum-1,tier))
	_audit_transfers()
	print("PASS: persistent club identities, financial ledger, market, role competition, save migration.")
	quit()

# Advance the real market one day at a time, before the bounded news log
# can discard events. This isolates the market, not full match simulation.
func _audit_transfers() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var s := Market.state(c)
	var start := int(c["day"])
	var counts := {}
	var last_paid := {}
	var total := 0
	var signs := 0
	var releases := 0
	for elapsed in range(1,366):
		var day := start+elapsed
		c["day"] = day
		var tiers := {}
		for tag in s["clubs"]:
			for deal in s["clubs"][tag]["roster"]:
				tiers[str(deal["id"])] = int(s["clubs"][tag]["tier"])
		Market.advance(c)
		var changed := {}
		for event in s["news"]:
			if int(event["day"])!=day: continue
			var kind := str(event["kind"])
			if not kind in ["TRANSFER","SIGN","RELEASE"]: continue
			var id := str(event["id"])
			assert(not changed.has(id),"Multiple market changes for "+id)
			changed[id]=true
			if kind=="SIGN": signs+=1
			elif kind=="RELEASE": releases+=1
			else:
				if last_paid.has(id):
					assert(day-int(last_paid[id])>=Market.CONTRACT_DAYS[int(tiers.get(id,0))],"Premature paid transfer: "+id)
				last_paid[id]=day
				counts[id]=int(counts.get(id,0))+1
				total+=1
		if elapsed in [30,180,365]:
			var max_moves := 0
			for count in counts.values(): max_moves=maxi(max_moves,int(count))
			print("TRANSFER AUDIT days=",elapsed," paid=",total," signs=",signs," releases=",releases," unique_paid_players=",counts.size()," max_paid_per_player=",max_moves)
			var occupied := {}
			for tag in s["clubs"]:
				for deal in s["clubs"][tag]["roster"]:
					assert(not occupied.has(deal["id"]),"Duplicate roster membership")
					occupied[deal["id"]]=true
				assert(Market.lineup(c,tag,false).size()==5)
