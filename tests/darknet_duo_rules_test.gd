extends SceneTree
const Duo=preload("res://scripts/darknet_duo.gd")
const Ledger=preload("res://scripts/darknet_order_ledger.gd")
const Terms=preload("res://scripts/darknet_service_terms.gd")
func _initialize()->void:
	var loan: Dictionary={"id":"npc_alt_1300_1","elo":700,"darknet_duo_partner":"npc_1301"}
	# Paid consent is stable across reloads, depends on actual payout and
	# does not require the helper to independently register for solo work.
	assert(Duo.consent_chance(0,5,0,true,90,30.0,true)==0)
	assert(Duo.consent_chance(20,5,0,false,40,0.0,false)>Duo.consent_chance(1,5,0,false,40,0.0,false))
	assert(Duo.consent_chance(5,5,0,true,90,30.0,false)>Duo.consent_chance(5,5,500,false,40,0.0,false))
	assert(Duo.consent_chance(5,5,100,false,40,0.0,false,8.0)<Duo.consent_chance(5,5,100,false,40,0.0,false))
	assert(Duo.consent_chance(50,5,100,false,40,0.0,false,1.0)==Duo.consent_chance(50,5,100,false,40,0.0,false))
	for day in range(1,31):
		assert(Duo.accepts("stable","npc_1301",day,40)==Duo.accepts("stable","npc_1301",day,40))
	var decision_row: Dictionary={}
	Duo.remember_decision(decision_row,"npc_1301",3,"DECLINED")
	assert(Duo.decision(decision_row,"npc_1301",3)=="DECLINED")
	assert(Duo.decision(JSON.parse_string(JSON.stringify(decision_row)),"npc_1301",3)=="DECLINED")
	assert(Duo.decision(decision_row,"npc_1301",4)=="")
	Duo.remember_decision(decision_row,"npc_1302",4,"ACCEPTED")
	assert(Duo.decision(decision_row,"npc_1301",3)=="")
	assert(Duo.decision(decision_row,"npc_1302",4)=="ACCEPTED")
	assert(Duo.slot_score(1000,1300,1150)<Duo.slot_score(1000,1300,1000))
	assert(Duo.slot_score(1000,1300,1351)==-1)
	var helper: Dictionary={"id":"npc_1301","elo":800}
	var stranger: Dictionary={"id":"npc_1302","elo":750}
	assert(Duo.pair([loan,helper,stranger])==[loan,helper])
	assert(Duo.pair([loan,stranger]).is_empty())
	assert(Duo.pair([helper,stranger]).is_empty())
	helper["elo"]=1051
	assert(Duo.pair([loan,helper]).is_empty())
	helper["elo"]=1050
	assert(Duo.pair([loan,helper]).size()==2)
	assert(Duo.ready_loan_count([loan],[helper,stranger])==1)
	assert(Duo.ready_loan_count([loan],[stranger])==0)
	assert(Duo.ready_loan_count([loan,loan.duplicate(true)],[helper])==1)
	var second_loan: Dictionary={"id":"npc_alt_1302_1","elo":700,"darknet_duo_partner":"npc_1303"}
	var second_helper: Dictionary={"id":"npc_1303","elo":730}
	assert(Duo.pairs([loan,helper,second_loan,second_helper]).size()==2)
	assert(Duo.pairs([loan,loan.duplicate(true),helper,second_loan,second_helper]).size()==2)
	second_loan["darknet_duo_partner"]=helper["id"]
	assert(Duo.pairs([loan,helper,second_loan,second_helper]).size()==1)
	var shift: Dictionary={"day":2,"windows":[{"start":600,"end":780}]}
	assert(Duo.wait_for_partner(shift,2,615,5,false))
	assert(not Duo.wait_for_partner(shift,2,615,15,false))
	assert(not Duo.wait_for_partner(shift,2,615,5,true))
	assert(not Duo.wait_for_partner(shift,2,800,5,false))
	var result: Dictionary={"scoreboard":[{"id":loan["id"],"team":0},{"id":helper["id"],"team":0}],"lobby":{"party_groups":[[loan["id"],helper["id"]]]}}
	assert(Duo.played(result,loan["id"],helper["id"]))
	result["scoreboard"][1]["team"]=1
	assert(not Duo.played(result,loan["id"],helper["id"]))
	result["scoreboard"][1]["team"]=0
	result["lobby"]["party_groups"]=[]
	assert(not Duo.played(result,loan["id"],helper["id"]))
	result["lobby"]["party_groups"]=[[loan["id"],helper["id"]]]
	assert(not Duo.played(result,loan["id"],stranger["id"]))
	result=JSON.parse_string(JSON.stringify(result))
	assert(Duo.played(result,loan["id"],helper["id"]))
	for cost in range(1,201):
		for n in range(101):
			var x:=Terms.settlement({"start":650,"target":750,"escrow":cost},n,false)
			var share:=Ledger.share(int(x["paid"]),true)
			assert(int(x["paid"])-share+share+int(x["fee"])+int(x["refund"])==cost)
			assert(absi(int(x["paid"])-2*share)<=1)
	print("PASS: actual NPC pair selection, same-party/same-team guard, reload, 20200 balanced settlements")
	quit()
