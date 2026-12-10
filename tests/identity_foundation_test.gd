extends SceneTree

const Identity = preload("res://scripts/identity_foundation.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var c := {"player_name":"A","faceit_players":[{"id":"npc_0001","name":"A"},{"id":"npc_0002","faceit_no_account":true}],"faceit_accounts":{"account_schema_v5":true,"active":"main","own":{"main":{"name":"A"},"alt_1":{"account_uid":"bought","name":"A"}},"npc":{"npc_alt_0001_1":{"owner":"npc_0001"}}},"npc_generations":{"retired":{"npc_0003":{"id":"npc_0003"}},"retired_aliases":{"old":{"owner":"npc_0003"}}},"faceit_social":{"friends":["npc_0001"]}}
	var original := c.duplicate(true)
	var first := Identity.snapshot(c)
	check(c==original,"read-only snapshot")
	check(first["people"].size()==4,"human, active and retired people")
	check(first["accounts"].size()==4,"only active inventory, no archived alias or accountless NPC")
	check(first["issues"].is_empty(),"normalized fixture")
	check(first["people"]["you"]["link_uid"]=="link:you","stable LINK key")
	check(first["people"]["you"]["darknet_uid"]!="link:you","separate namespaces")
	check(first["people"]["npc_0001"]["link_uid"]!="link:you","same nick does not merge people")
	c["player_name"]="B"
	c["faceit_accounts"]["active"]="alt_1"
	check(first==Identity.snapshot(c),"rename and switch do not change identity keys")
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	check(Identity.snapshot(restored)==first,"JSON round trip")
	c["faceit_accounts"]["own"].erase("alt_1")
	c["faceit_players"][1]["faceit_no_account"]=false
	c["faceit_players"][1]["faceit_account_uid"]="bought"
	var sale := Identity.snapshot(c)
	check(sale["accounts"]["bought"]["owner_id"]=="npc_0002","sale preserves UID, changes owner")
	check(sale["people"]==first["people"],"sale does not transfer identity")
	c["darknet_service"]={"npc_active":{"npc_0002":{"uid":"bought","slot":"npc_0002","client":"you","kind":"BOOST"}}}
	var loan := Identity.snapshot(c)
	check(loan["accounts"]["bought"]["owner_id"]=="you","NPC loan owner")
	check(loan["accounts"]["bought"]["holder_id"]=="npc_0002","NPC loan holder")
	check(loan["accounts"]["bought"]["loan"],"loan flag")
	c["darknet_service"]={"active":{"uid":"faceit_you_main","slot":"main","client":"npc_0002","kind":"BOOST"}}
	var human := Identity.snapshot(c)
	check(human["accounts"]["faceit_you_main"]["owner_id"]=="npc_0002","human loan owner")
	check(human["accounts"]["faceit_you_main"]["holder_id"]=="you","human loan holder")
	c["darknet_service"]["active"]["slot"]="wrong"
	var broken := Identity.snapshot(c)
	check(broken["conflicts"].has("faceit_you_main") and not broken["accounts"].has("faceit_you_main"),"invalid loan fails closed")
	c.erase("darknet_service")
	c["faceit_accounts"]["own"]["alt_2"]={"account_uid":"bought"}
	var duplicate := Identity.snapshot(c)
	check(duplicate["conflicts"].has("bought") and not duplicate["accounts"].has("bought"),"duplicate UID fails closed")
	c["faceit_accounts"]["own"].clear()
	var empty := Identity.snapshot(c)
	check(empty["people"].has("you") and empty["accounts"].size()==3,"no account does not erase person or mint new account")
	check(Identity.snapshot({})["issues"].has("UNNORMALIZED_ACCOUNTS"),"legacy uninitialized state explicitly flagged")
	check(Identity.snapshot({"faceit_players":null,"faceit_accounts":{"own":null,"npc":null}})["issues"].has("INVALID_ROSTER"),"malformed data reported")
	print("IDENTITY FOUNDATION: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
