extends SceneTree
const Refunds = preload("res://scripts/faceit_refund_ledger.gd")

func _loss(account: String,uid: String,serial: String,amount: int,human: bool = false) -> Dictionary:
	return {"account":account,"uid":uid,"participant":"you" if human else account,"human":human,"match":1,"match_id":serial,"day":1,"lost":amount,"opponents":["cheater"],"teammates":["buyer"],"cheating_opponents":["cheater"],"refunded":false}

func _initialize() -> void:
	var c := {"elo":400,"faceit_accounts":{"active":"main","own":{"main":{"account_uid":"uid-human","data":{}}},"npc":{"npc_alt_001_1":{"id":"npc_alt_001_1","owner":"npc_001","account_uid":"uid-alias","elo":700,"history":[]}}},"faceit_players":[{"id":"npc_001","faceit_account_uid":"uid-npc","elo":400,"history":[{"profile_match_id":"1"}]}],"npc_generations":{"retired":{},"retired_aliases":{},"elo_removed":0}}
	var s := {"loss_ledger":{}}
	assert(Refunds.store(s,_loss("main","uid-human","1",7,true)))
	assert(Refunds.store(s,_loss("npc_001","uid-npc","1",7)))
	assert(Refunds.store(s,_loss("npc_alt_001_1","uid-alias","1",25)))
	assert(not Refunds.store(s,_loss("main","uid-human","1",7,true)))
	assert(Refunds.eligible(c,s,"you:main","cheater","SMURFING",2,7).size()==1)
	assert(Refunds.eligible(c,s,"npc_001","cheater","SMURFING",2,7).size()==1)
	assert(Refunds.eligible(c,s,"npc_001","buyer","SMURFING",2,7).is_empty())
	assert(Refunds.eligible(c,s,"npc_001","cheater","SMURFING",9,7).is_empty())
	# The exact account moves from an NPC to a human inactive slot.
	var npc: Dictionary=c["faceit_players"][0]
	c["faceit_accounts"]["own"]["alt_1"]={"account_uid":"uid-npc","data":{"elo":400,"faceit_history":npc["history"]}}
	npc["faceit_account_uid"]="replacement"
	npc["elo"]=650
	# Retired account remains entitled to its verified historical refund.
	var alias: Dictionary=c["faceit_accounts"]["npc"]["npc_alt_001_1"]
	c["npc_generations"]["retired_aliases"]["npc_alt_001_1"]=alias
	c["npc_generations"]["elo_removed"]=700
	c["faceit_accounts"]["npc"].clear()
	var restored: Dictionary=JSON.parse_string(JSON.stringify({"c":c,"s":s}))
	c=restored["c"]; s=restored["s"]
	var verdict := {"number":1,"target":"cheater","reason":"CHEATING","reports":[]}
	var credits := Refunds.settle(c,s,verdict)
	assert(credits.size()==3)
	assert(c["elo"]==407 and c["faceit_players"][0]["elo"]==650)
	assert(c["faceit_accounts"]["own"]["alt_1"]["data"]["elo"]==407)
	assert(c["faceit_accounts"]["own"]["alt_1"]["data"]["faceit_history"][0]["elo_refunded"]==7)
	assert(c["npc_generations"]["retired_aliases"]["npc_alt_001_1"]["elo"]==725 and c["npc_generations"]["elo_removed"]==725)
	assert(Refunds.settle(c,s,verdict).is_empty())
	# Non-cheating refunds require a report tied to the same played account.
	assert(Refunds.store(s,_loss("npc_001","replacement","2",9)))
	var keys := Refunds.eligible(c,s,"npc_001","buyer","ACCOUNT BUYING",2,7)
	assert(keys.size()==1)
	var report := {"reporter":"npc_001","account_uid":"replacement","loss_keys":keys}
	var case := {"number":2,"target":"buyer","reason":"ACCOUNT BUYING","reports":[report]}
	assert(Refunds.settle(c,s,case).size()==1 and c["faceit_players"][0]["elo"]==659)
	# Duplicate UID blocks payment, not a random holder selection.
	assert(Refunds.store(s,_loss("npc_001","replacement","3",12)))
	c["faceit_accounts"]["own"]["alt_2"]={"account_uid":"replacement","data":{"elo":500}}
	assert(Refunds.settle(c,s,verdict).is_empty())
	assert(s["loss_ledger"]["uid:replacement:3"].has("pending_case"))
	Refunds.prune(s,200)
	assert(s["loss_ledger"].size()==1)
	assert(c["faceit_players"][0]["elo"]==659)
	print("PASS: equal actual Elo compensation, transferred and retired accounts, save/load, duplicate UID safety")
	quit()
