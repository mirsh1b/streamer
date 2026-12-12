extends SceneTree
const Repair = preload("res://scripts/darknet_index_repair.gd")
var checks:=0
var failures:=0
func check(ok:bool,caption:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)
func _initialize()->void:
	var job:Dictionary={"id":"job","client":"you","uid":"loan_uid","executor":"npc_1","helper":"npc_2","slot":"npc_alt_1_1","accepted":4,"escrow":20}
	var post:Dictionary={"id":"post","client":"npc_3","uid":"post_uid","reserved":true,"escrow":7,"price":7}
	var c:Dictionary={"faceit_accounts":{"own":{},"npc":{"npc_alt_1_1":{"id":"npc_alt_1_1","owner":"npc_1","account_uid":"loan_uid","locked":true,"history":[{"match_id":"old"}]}}},"faceit_players":[],"darknet_service":{"npc_active":{"npc_1":job},"posted":{"post":post}},"pro_career":{"balance":40}}
	c=JSON.parse_string(JSON.stringify(c))
	var s:Dictionary=c["darknet_service"]
	var before:=JSON.stringify(c)
	check(Repair.plan(c).size()==4,"four derived indexes")
	check(JSON.stringify(c)==before,"plan is read-only")
	check(Repair.apply(c)==4,"repair missing keys")
	check(s["npc_clients"]["you"]=="npc_1" and s["npc_helpers"]["npc_2"]=="npc_1","active loan indexes")
	check(s["posted_clients"]["npc_3"]=="post" and s["posted_uids"]["post_uid"]=="post","posted indexes")
	check(Repair.apply(c)==0,"idempotent")
	check(c["pro_career"]["balance"]==40 and c["faceit_accounts"]["npc"]["npc_alt_1_1"]["history"][0]["match_id"]=="old","cash and history unchanged")
	c=JSON.parse_string(JSON.stringify(c))
	check(Repair.apply(c)==0,"reload idempotent")
	s=c["darknet_service"]
	s["npc_clients"]={"you":"wrong"}
	s["npc_helpers"].clear()
	check(Repair.apply(c)==0 and s["npc_clients"]["you"]=="wrong","conflicting index untouched")
	s["npc_clients"].clear()
	c["faceit_accounts"]["own"]["main"]={"account_uid":"loan_uid"}
	check(Repair.apply(c)==0,"duplicate live uid blocks repair")
	c["faceit_accounts"]["own"].clear()
	c["faceit_accounts"]["npc"]["npc_alt_1_1"]["locked"]=false
	check(Repair.apply(c)==0,"unlocked account blocks repair")
	c["faceit_accounts"]["npc"]["npc_alt_1_1"]["locked"]=true
	s["posted"]["post"]["client"]="you"
	s["posted_clients"].clear()
	s["posted_uids"].clear()
	check(Repair.apply(c)==0,"posted and active claims conflict")
	s["posted"]["post"]["client"]="npc_3"
	s["posted_clients"]={"other":"post"}
	check(not Repair.plan(c).has("posted_uids"),"contradictory reverse key blocks both repairs")
	print("DARKNET INDEX REPAIR: %d/%d"%[checks-failures,checks])
	quit(0 if failures==0 else 1)
