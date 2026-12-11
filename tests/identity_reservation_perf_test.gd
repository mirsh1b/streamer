extends SceneTree
const Evidence = preload("res://scripts/identity_match_evidence.gd")
var checks:=0
var failures:=0

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func parity(c: Dictionary,accounts: Dictionary={}) -> void:
	var before:=c.duplicate(true)
	var inventory_before:=accounts.duplicate(true)
	var full:=Evidence.scan(c,accounts)
	var fast:=Evidence.reserved_uids(c,accounts)
	check(fast.size()==full["refs"].size(),"UID count parity")
	check(full["refs"].keys().all(func(uid):return fast.has(uid)),"UID set parity")
	check(c==before and accounts==inventory_before,"read only")

func _initialize() -> void:
	var stamp: Dictionary={"you":{"account_uid":"faceit_you_alt_15"},"a":{"account_uid":"npc_alt_0001_9"},"b":{"account_uid":"npc_alt_0001_9"},"c":{"account_uid":"  invalid"},"d":{"account_uid":42},"e":null}
	var result: Dictionary={"lobby":{Evidence.KEY:stamp}}
	var c: Dictionary={"profile_match_archive":{"identity_by_match":{"1":stamp,"2":null}},"last_match":result,"live_faceit":{"active":[result,null],"recent":[],"recovery_rooms":[]},"recovery_background_results":[{"recovery_job":result},{"recovery_job":null}],"faceit_accounts":{"own":{"main":{"data":{"last_match":result}}}},"faceit_players":[{"legacy_last_match":result}],"npc_generations":{"retired":{"x":{"faceit_account_payload":{"last_match":result}}}},"world_prehistory":{"maps":[{"scoreboard":[{"id":"not_evidence"}]}]}}
	parity(c)
	check(Evidence.reserved_uids(c).size()==2,"reserve damaged UID without guessing")
	check(not Evidence.scan(c)["issues"].is_empty(),"diagnostics remain active")
	parity(JSON.parse_string(JSON.stringify(c)))
	parity({}, {"own":{"alt":{"data":{"last_match":result}}}})
	parity({"profile_match_archive":{"identity_by_match":[]},"live_faceit":{"active":42}})
	parity({})
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		var f:=FileAccess.open(args[0],FileAccess.READ)
		check(f!=null,"fixture readable")
		if f!=null:
			var parsed: Variant=JSON.parse_string(f.get_as_text())
			check(parsed is Dictionary,"fixture parsed")
			if parsed is Dictionary: parity(parsed)
	print("IDENTITY RESERVATION: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
