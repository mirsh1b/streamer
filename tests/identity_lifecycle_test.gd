extends SceneTree

# Uses real game methods, not a second implementation. The optional overlay
# argument supports running the same test against a published PCK for comparison.
var Data: Script
var Schema: Script
var Accounts: Script
var Trade: Script
var Service: Script
var Identity: Script
var Audit: Script
var Save: Script
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok

func _persist(_c: Dictionary) -> bool: return true
func _reject(_c: Dictionary) -> bool: return false

func _initialize() -> void:
	call_deferred("_run")

func fixture() -> Dictionary:
	var c: Dictionary=Data.call("fresh_career")
	c["player_name"]="IdentityLifecycleQA"
	c["day"]=21
	c["pro_career"]={"balance":30000}
	c["skin_market"]={"npc":{}}
	c["faceit_players"]=[]
	for i in range(1200,1300):
		var id := "npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"qa_%d"%i,"elo":650+i%100,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""}})
		c["skin_market"]["npc"][id]={"balance":1000,"reserve":0}
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	return c

func row(c: Dictionary, uid: String) -> Dictionary:
	var snap: Dictionary=Identity.call("snapshot",c)
	return snap["accounts"].get(uid,{})

func owner_is(c: Dictionary, uid: String, owner: String, holder: String, loan: bool=false) -> bool:
	var r := row(c,uid)
	return r.get("owner_id")==owner and r.get("holder_id")==holder and r.get("loan")==loan

func _sale() -> void:
	var c := fixture()
	var seller := "npc_1200"
	var buyer := "npc_1201"
	var uid: String=Trade.call("slot_uid",c,seller,seller)
	var person: Dictionary=Trade.call("person",c,seller)
	person["history"]=[{"kills":20,"won":true}]
	person["faceit_social"]={"friends":[buyer],"friendship_v2":true}
	person["faceit_account_payload"]={"faceit_social":person["faceit_social"].duplicate(true)}
	var before: Dictionary=Identity.call("snapshot",c)
	var migrated: Dictionary=Audit.call("materialize",c)
	if not check(migrated["applied"] and migrated["written"]==100,"materialize legacy NPC primary UIDs through real normalized career"): return
	check(Identity.call("snapshot",c)==before,"materialization leaves projection unchanged")
	if not check(Trade.call("publish",c,seller,uid,100,21),"publish actual sale"): return
	var lot: String=Trade.call("public_lot",c["darknet_market"]["listings"][uid])
	var pending := JSON.stringify(c)
	check(not Trade.call("action",c,"buy",lot,100,_reject) and JSON.stringify(c)==pending,"rejected disk commit rolls back sale")
	if not check(Trade.call("action",c,"buy",lot,100,_persist),"actual NPC-to-player sale"): return
	check(owner_is(c,uid,"you","you"),"UID and owner after sale")
	var bought: Dictionary=Trade.call("find",c,"you",uid)
	check(bought["data"]["faceit_history"][0]["kills"]==20 and bought["data"]["faceit_social"]["friends"]==[buyer],"account history and contacts transferred")
	check(c["pro_career"]["balance"]==29900 and c["skin_market"]["npc"][seller]["balance"]==1095,"existing price and fee unchanged")
	check(Identity.call("snapshot",c)["people"]==before["people"],"person keys unchanged by sale")
	check(Audit.call("inspect",c)["ready"],"audit after sale")
	if not check(Trade.call("publish",c,"you",uid,100,21,true),"publish resale"): return
	if not check(Trade.call("purchase",c,buyer,uid,21),"actual player-to-NPC sale"): return
	check(owner_is(c,uid,buyer,buyer),"UID preserved after resale")
	check(Audit.call("inspect",c)["ready"],"audit after resale")
	var restored: Dictionary=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	Accounts.call("state",restored)
	check(owner_is(restored,uid,buyer,buyer),"sale ownership after real schema reload")
	check(Identity.call("snapshot",restored)["people"]==before["people"],"people survive reload")
	var save=Save.new()
	root.add_child(save)
	var path := "user://qa_identity_lifecycle_%d.json"%Time.get_ticks_usec()
	save.save_path=path
	if check(save.save_career(restored),"actual SaveManager write"):
		var loaded: Dictionary=save.load_career()
		if check(not loaded.is_empty(),"actual SaveManager load"):
			Accounts.call("state",loaded)
			check(owner_is(loaded,uid,buyer,buyer),"disk roundtrip preserves sold UID")
			check(Audit.call("inspect",loaded)["ready"],"audit after actual disk load")
	var dir := DirAccess.open("user://")
	for name in dir.get_files():
		if name.begins_with(path.get_file()): dir.remove(name)
	save.free()

func _loan() -> void:
	var c := fixture()
	var migrated: Dictionary=Audit.call("materialize",c)
	if not check(migrated["applied"],"materialize pre-loan identities"): return
	var people: Dictionary=Identity.call("snapshot",c)["people"]
	var jobs: Array=Service.call("offers",c)
	jobs=jobs.filter(func(j): return j.get("kind")=="BOOST")
	if not check(not jobs.is_empty(),"actual boost offers"): return
	var job: Dictionary=jobs[0]
	var client: String=job["client"]
	var uid: String=job["uid"]
	var before := JSON.stringify(c)
	check(not Service.call("action",c,"accept",job["id"],_reject) and JSON.stringify(c)==before,"rejected loan commit rolls back")
	if not check(Service.call("action",c,"accept",job["id"],_persist),"actual player boost acceptance"): return
	check(owner_is(c,uid,client,"you",true),"loan owner distinct from inventory holder")
	check(Audit.call("inspect",c)["ready"],"audit during active loan")
	check(Identity.call("snapshot",c)["people"]==people,"loan does not alter people")
	c=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	Accounts.call("state",c)
	check(owner_is(c,uid,client,"you",true),"active loan after schema reload")
	check(Audit.call("inspect",c)["ready"],"audit after loan reload")
	c["day"]=int(Service.call("state",c)["active"]["deadline"])+1
	if not check(Service.call("action",c,"cancel","",_persist),"actual expired loan return"): return
	check(owner_is(c,uid,client,client),"account returns to original owner")
	check(Audit.call("inspect",c)["ready"],"audit after loan return")
	check(Identity.call("snapshot",c)["people"]==people,"person keys survive loan return")

func _npc_loan() -> void:
	var c := fixture()
	if not check(Audit.call("materialize",c)["applied"],"materialize pre-NPC-loan identities"): return
	var people: Dictionary=Identity.call("snapshot",c)["people"]
	var jobs: Array=Service.call("offers",c)
	jobs=jobs.filter(func(j): return j.get("kind")=="BOOST")
	if not check(not jobs.is_empty(),"NPC boost offer exists"): return
	var job: Dictionary=jobs[0]
	var client: String=job["client"]
	var uid: String=job["uid"]
	var executor := ""
	# Select a qualified worker using the actual game rules, not a bypass.
	for p in c["faceit_players"]:
		if p["id"]==client: continue
		p["elo"]=3500
		p["skill"]=75.0
		if Service.call("worker_allowed",c,p,21) and Service.call("accept_npc",c,job,p["id"],21):
			executor=p["id"]
			break
	if not check(not executor.is_empty(),"actual NPC boost acceptance"): return
	check(owner_is(c,uid,client,executor,true),"NPC loan owner distinct from holder")
	check(Audit.call("inspect",c)["ready"],"audit during NPC loan")
	c=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	Accounts.call("state",c)
	check(owner_is(c,uid,client,executor,true),"NPC loan after schema reload")
	check(Audit.call("inspect",c)["ready"],"audit after NPC loan reload")
	if not check(Service.call("close_npc",c,executor,21,true),"actual NPC loan return"): return
	check(owner_is(c,uid,client,client),"NPC loan returns to original owner")
	check(Audit.call("inspect",c)["ready"],"audit after NPC loan return")
	check(Identity.call("snapshot",c)["people"]==people,"NPC loan preserves person keys")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--identity-overlay="):
			if not check(ProjectSettings.load_resource_pack(arg.trim_prefix("--identity-overlay=")),"load identity overlay"): quit(1); return
	Data=load("res://scripts/game_data.gd")
	Schema=load("res://scripts/save_schema.gd")
	Accounts=load("res://scripts/faceit_accounts.gd")
	Trade=load("res://scripts/darknet_trade.gd")
	Service=load("res://scripts/darknet_service.gd")
	Identity=load("res://scripts/identity_foundation.gd")
	Audit=load("res://scripts/identity_uid_audit.gd")
	Save=load("res://scripts/save_manager.gd")
	_sale()
	_loan()
	_npc_loan()
	print("IDENTITY LIFECYCLE: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
