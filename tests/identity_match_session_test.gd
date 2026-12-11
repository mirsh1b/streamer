extends SceneTree

const Session = preload("res://scripts/identity_match_session.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

# JSON restores integral numbers as floats. Compare the entire saved
# structure, allowing only exact numeric equivalence across those two
# types; missing keys, changed voice settings and all other type changes
# must still fail. The identity stamp itself remains an exact string map.
func same_saved_value(expected: Variant,actual: Variant) -> bool:
	if expected is Dictionary:
		if not actual is Dictionary or expected.size()!=actual.size(): return false
		for key in expected:
			if not actual.has(key) or not same_saved_value(expected[key],actual[key]): return false
		return true
	if expected is Array:
		if not actual is Array or expected.size()!=actual.size(): return false
		for i in range(expected.size()):
			if not same_saved_value(expected[i],actual[i]): return false
		return true
	if typeof(expected)!=typeof(actual):
		if not ((expected is int and actual is float) or (expected is float and actual is int)): return false
		return is_finite(float(expected)) and is_finite(float(actual)) and absf(float(expected))<=9007199254740991.0 and float(expected)==float(actual)
	return expected==actual

func fixture() -> Dictionary:
	return {"faceit_accounts":{"active":"main","own":{"main":{"account_uid":"bought_human"},"alt_1":{"account_uid":"other"}},"npc":{"npc_alt_0001_1":{"owner":"npc_0001","account_uid":"bought_npc"},"npc_alt_0002_1":{"owner":"npc_0002","darknet_contract":true,"locked":true,"account_uid":"borrowed_npc"}}},"darknet_service":{"npc_active":{"npc_0002":{"uid":"borrowed_npc","slot":"npc_alt_0002_1","client":"npc_0003","kind":"BOOST"}}}}

func _initialize() -> void:
	var c := fixture()
	var you := {"id":"you","name":"HumanNick","account_id":"main"}
	var primary := {"id":"npc_0003","name":"NPCNick"}
	var alias := {"id":"npc_alt_0001_1","name":"AliasNick","is_alias":true}
	var loan := {"id":"npc_alt_0002_1","name":"LoanNick","is_alias":true}
	var before := c.duplicate(true)
	var a := Session.capture(c,you)
	check(a["account_uid"]=="bought_human" and a["operator_id"]=="you" and a["owner_id"]=="you","human purchased account")
	check(Session.capture(c,primary)["account_uid"]=="faceit_primary_npc_0003","legacy NPC primary UID")
	primary["faceit_account_uid"]="transferred_primary"
	check(Session.capture(c,primary)["account_uid"]=="transferred_primary","purchased NPC primary")
	check(Session.capture(c,alias)["account_uid"]=="bought_npc" and Session.capture(c,alias)["operator_id"]=="npc_0001","NPC alias stable UID and controller")
	var n := Session.capture(c,loan)
	check(n["owner_id"]=="npc_0003" and n["operator_id"]=="npc_0002","NPC borrower distinguished from owner")
	check(c==before,"read-only capture")
	c["darknet_service"]["active"]={"kind":"BOOST","slot":"main","uid":"bought_human","client":"npc_0004"}
	a=Session.capture(c,you)
	check(a["owner_id"]=="npc_0004" and a["operator_id"]=="you","human borrower distinguished from owner")
	c["darknet_service"]["active"]["uid"]="wrong"
	check(Session.capture(c,you)["owner_id"]=="","inconsistent loan ownership unknown")
	c["darknet_service"].erase("active")
	c["faceit_accounts"]["own"]["main"]["locked"]=true
	check(Session.capture(c,you)["owner_id"]=="","orphan locked loan ownership unknown")
	c["faceit_accounts"]["own"]["main"].erase("locked")
	var lobby := {"map":"MIRAGE"}
	Session.freeze(c,lobby,[you,alias],[primary,loan])
	check(lobby[Session.KEY].size()==4 and lobby["map"]=="MIRAGE","capture both teams without modifying simulation input")
	check(Session.matches_human(c,lobby),"unchanged session valid")
	check(Session.matches_npc(c,lobby,"npc_0003",primary),"unchanged NPC primary valid")
	var alt_person := {"id":"npc_0001"}
	check(Session.matches_npc(c,lobby,"npc_alt_0001_1",alt_person),"unchanged NPC alias valid")
	c["faceit_accounts"]["npc"]["npc_alt_0001_1"]["account_uid"]="replacement"
	check(not Session.matches_npc(c,lobby,"npc_alt_0001_1",alt_person),"recycled alias rejected")
	c["faceit_accounts"]["npc"]["npc_alt_0001_1"]["account_uid"]="bought_npc"
	check(not Session.matches_npc(c,lobby,"npc_0003",{"id":"npc_0003","faceit_account_uid":"replacement"}),"recycled primary rejected")
	check(not Session.matches_npc(c,lobby,"npc_0003",{"id":"npc_0003","faceit_no_account":true}),"accountless primary rejected")
	check(Session.matches_npc(c,{},"npc_0003",primary),"legacy NPC match accepted")
	c["faceit_accounts"]["own"]["main"]["account_uid"]="replacement"
	check(not Session.matches_human(c,lobby),"same slot replacement rejected")
	check(Session.matches_human(c,{}),"legacy no-stamp lobby preserves old behavior")
	check(lobby[Session.KEY]["you"]["account_uid"]=="bought_human","UID frozen despite replacement")
	c["faceit_accounts"]["active"]="alt_1"
	check(not Session.matches_human(c,lobby),"switch rejected")
	c["faceit_accounts"]["active"]="main"
	c["faceit_accounts"]["own"]["main"]["account_uid"]="bought_human"
	you["name"]="NewNick"
	check(lobby[Session.KEY]["you"]["nick"]=="HumanNick" and Session.matches_human(c,lobby),"rename does not rewrite old nick")
	var restored: Dictionary=JSON.parse_string(JSON.stringify(lobby))
	check(Session.matches_human(c,restored) and restored[Session.KEY]==lobby[Session.KEY] and same_saved_value(lobby,restored),"save roundtrip")
	var archive := Session.for_archive({"lobby":lobby},[{"id":"you"},{"id":"npc_alt_0002_1"},{"id":"unknown"}])
	check(archive.size()==2 and archive["npc_alt_0002_1"]["owner_id"]=="npc_0003","archive includes only actual board rows")
	lobby[Session.KEY]["you"]["nick"]="tampered"
	check(archive["you"]["nick"]=="HumanNick","archive owns independent snapshot")
	check(Session.for_archive({},[{"id":"you"}]).is_empty(),"legacy not reconstructed")
	c["faceit_accounts"]["npc"]["npc_alt_0001_1"]["account_uid"]="bought_human"
	Session.freeze(c,lobby,[you,alias],[primary,loan])
	check(lobby[Session.KEY].size()==2 and not lobby[Session.KEY].has("you") and not lobby[Session.KEY].has(alias["id"]),"duplicate UID excludes both rows")
	check(not Session.matches_human(c,lobby),"ambiguous stamped human fails closed")
	c=fixture()
	Session.freeze(c,lobby,[alias],[{"id":"npc_0001","name":"SamePerson"}])
	check(lobby[Session.KEY].is_empty(),"one operator cannot appear twice")
	Session.freeze(c,lobby,[you],[you])
	check(lobby[Session.KEY].is_empty(),"duplicate member id excluded")
	c["faceit_accounts"]["npc"]["npc_alt_0001_1"]["owner"]="npc_9999"
	check(Session.capture(c,alias).is_empty(),"inconsistent alias owner rejected")
	check(Session.capture(c,{"id":"npc_0003","name":"No account","faceit_no_account":true}).is_empty(),"accountless person not stamped")
	check(Session.capture(c,{"id":"npc_0003","name":"Retired","retired_day":2}).is_empty(),"retired person not stamped")
	check(Session.capture(c,{"id":"npc_0003","name":"Invalid","faceit_account_uid":123}).is_empty(),"malformed explicit UID rejected")
	check(Session.capture(c,{"id":"you","name":"Wrong","account_id":"alt_1"}).is_empty(),"inactive human profile rejected")
	check(Session.capture(c,{"id":"fictional","name":"Not FACEIT"}).is_empty(),"non-FACEIT participant ignored")
	check(not Session.matches_human(c,{Session.KEY:null}),"malformed stamp fails closed")
	c["faceit_accounts"]["own"].erase("main")
	check(not Session.matches_human(c,restored),"deleted account rejected")
	print("IDENTITY MATCH SESSION: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
