extends SceneTree

const Migration = preload("res://scripts/identity_uid_migration.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var ac := {"own":{"main":{"account_uid":"faceit_you_main"},"alt_2":{"account_uid":"npc_alt_0004_9"}},"npc":{"npc_alt_0001_3":{"account_uid":"faceit_you_alt_7"},"npc_alt_0002_2":{"account_uid":"faceit_registered_npc_0003_12"}},"next_alt_serial":1,"next_npc_serial":{"npc_0001":2,"npc_0009":50}}
	var c := {"faceit_accounts":ac,"faceit_players":[{"id":"npc_0005","faceit_account_uid":"faceit_you_alt_8","elo":2000}],"npc_generations":{"retired":{"npc_0006":{"faceit_account_uid":"faceit_registered_npc_0006_5"}},"retired_aliases":{"npc_alt_0007_6":{"account_uid":"npc_alt_0008_11"}}},"darknet_market":{"history":{"1":{"uid":"faceit_you_alt_10"},"2":{"uid":"npc_alt_0004_14"}},"cost_basis":{"faceit_registered_npc_0003_15":{}},"listings":{"npc_alt_0002_8":{}}},"darknet_service":{"active":{"uid":"npc_alt_0001_9"},"npc_active":{"npc_0002":{"uid":"npc_alt_0002_10"}},"history":[{"uid":"faceit_you_alt_13"}],"npc_history":[{"uid":"npc_alt_0008_15"}],"posted":{"x":{"uid":"npc_alt_0010_3"}},"posted_uids":{"faceit_you_alt_14":true}},"faceit_social":{"friends":["npc_0001"]}}
	var before := c.duplicate(true)
	Migration.repair(c,ac)
	var s: Dictionary=ac["next_npc_serial"]
	check(ac["next_alt_serial"]==15,"transferred human UID and contract history")
	check(s["npc_0001"]==10,"human executor contract")
	check(s["npc_0002"]==11,"NPC contract and listing")
	check(s["npc_0003"]==16,"re-registration UID and cost basis")
	check(s["npc_0004"]==15,"sold alias history")
	check(s["npc_0006"]==6,"retired primary UID")
	check(s["npc_0007"]==7,"retired alias slot")
	check(s["npc_0008"]==16,"retired transferred UID and NPC service history")
	check(s["npc_0009"]==50,"higher counter preserved")
	check(s["npc_0010"]==4,"posted contract")
	before["faceit_accounts"]["next_alt_serial"]=ac["next_alt_serial"]
	before["faceit_accounts"]["next_npc_serial"]=s.duplicate(true)
	check(c==before,"only counters changed")
	var once := c.duplicate(true)
	Migration.repair(c,ac)
	check(c==once,"idempotent")
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(c))
	Migration.repair(loaded,loaded["faceit_accounts"])
	check(JSON.parse_string(JSON.stringify(loaded))==JSON.parse_string(JSON.stringify(c)),"JSON round trip")
	var empty := {"own":{},"npc":{},"next_alt_serial":40,"next_npc_serial":{"npc_0001":31}}
	Migration.repair({},empty)
	check(empty["own"].is_empty() and empty["npc"].is_empty(),"no invented account")
	check(empty["next_alt_serial"]==40 and empty["next_npc_serial"]["npc_0001"]==31,"deleted account counter retained")
	var malformed := {"own":{},"npc":{}}
	Migration.repair({"faceit_players":null,"npc_generations":null,"darknet_market":{"history":[null,{"uid":"faceit_you_alt_+8"},{"uid":"faceit_you_alt_0009"},{"uid":"faceit_you_alt_9007199254740991"},{"uid":"npc_alt_0001_0"}]}},malformed)
	check(malformed["next_alt_serial"]==1 and malformed["next_npc_serial"].is_empty(),"malformed and unsafe UID ignored")
	var legacy := {"own":{"alt_6":{}},"npc":{"npc_alt_0001_4":{}}}
	Migration.repair({},legacy)
	check(legacy["next_alt_serial"]==7 and legacy["next_npc_serial"]["npc_0001"]==5,"legacy slot fallback")
	var sold := {"own":{},"npc":{},"next_alt_serial":1,"next_npc_serial":{}}
	var world := {"faceit_players":[{"id":"npc_0001","faceit_account_uid":"faceit_you_alt_1"},{"id":"npc_0002","faceit_account_uid":"npc_alt_0001_1"}]}
	# Old allocator only consulted its local slot and stored counter.
	check("faceit_you_alt_%d"%sold["next_alt_serial"]==world["faceit_players"][0]["faceit_account_uid"],"reproduce old human UID collision")
	check("npc_alt_0001_%d"%sold["next_npc_serial"].get("npc_0001",1)==world["faceit_players"][1]["faceit_account_uid"],"reproduce old NPC UID collision")
	Migration.repair(world,sold)
	check(sold["next_alt_serial"]==2 and sold["next_npc_serial"]["npc_0001"]==2,"both new allocations avoid existing UIDs")
	var invalid := {"next_alt_serial":{},"next_npc_serial":{"npc_0001":[]}}
	Migration.repair(world,invalid)
	check(invalid["next_alt_serial"]==2 and invalid["next_npc_serial"]["npc_0001"]==2,"malformed counters recover from evidence")
	print("IDENTITY UID MIGRATION: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
