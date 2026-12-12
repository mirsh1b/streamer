extends SceneTree
const Ledger=preload("res://scripts/darknet_order_ledger.gd")
const Terms=preload("res://scripts/darknet_service_terms.gd")
func _initialize()->void:
	var s: Dictionary={"posted":{},"posted_clients":{},"posted_uids":{}}
	var cash: Dictionary={"balance":200}
	var row: Dictionary={"id":"job_1","client":"npc_1","uid":"account_1","escrow":3}
	assert(Ledger.reserve(s,cash,row))
	assert(cash["balance"]==197 and cash["darknet_service_spent"]==3)
	assert(s["posted"]["job_1"]["reserved"]==true and s["posted"]["job_1"]["price"]==3)
	assert(not Ledger.reserve(s,cash,row))
	var duplicate:=row.duplicate()
	duplicate["id"]="job_2"
	assert(not Ledger.reserve(s,cash,duplicate))
	duplicate["client"]="npc_2"
	assert(not Ledger.reserve(s,cash,duplicate))
	s=JSON.parse_string(JSON.stringify(s))
	assert(Ledger.refund(s,cash,"job_1")["escrow"]==3)
	assert(Ledger.refund(s,cash,"job_1").is_empty())
	assert(cash["balance"]==200 and cash["darknet_service_spent"]==0)
	assert(Ledger.reserve(s,cash,row))
	assert(not Ledger.consume(s,"job_1").is_empty())
	assert(Ledger.consume(s,"job_1").is_empty())
	assert(Ledger.refund(s,cash,"job_1").is_empty())
	assert(cash["balance"]==197)
	var result: Dictionary={"lobby":{"party_ids":["npc_2"]},"scoreboard":[{"id":"you","team":0},{"id":"npc_2","team":0}]}
	assert(Ledger.duo_match(result,"npc_2"))
	result["scoreboard"][1]["team"]=1
	assert(not Ledger.duo_match(result,"npc_2"))
	result["scoreboard"][1]["team"]=0
	result["lobby"]["party_ids"]=[]
	assert(not Ledger.duo_match(result,"npc_2"))
	for gross in range(1,201):
		for n in range(101):
			var settle:=Terms.settlement({"start":650,"target":750,"escrow":gross},n,false)
			var helper:=Ledger.share(int(settle["paid"]),true)
			var executor:=int(settle["paid"])-helper
			assert(executor+helper+int(settle["fee"])+int(settle["refund"])==gross)
			assert(absi(executor-helper)<=1)
	print("PASS: posted order reserve/consume/refund, unique client/account, JSON reload, real party/team guard and 20200 balanced duo settlements")
	quit()
