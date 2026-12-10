extends SceneTree

const Audit = preload("res://scripts/identity_uid_audit.gd")
const Identity = preload("res://scripts/identity_foundation.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func fixture() -> Dictionary:
	return {"player_name":"A","elo":1550,"skill":65,"faceit_social":{"friends":["npc_0001"]},"faceit_players":[{"id":"npc_0001","elo":1800,"history":[{"kills":20}]},{"id":"npc_0002","faceit_no_account":true}],"faceit_accounts":{"account_schema_v5":true,"active":"main","own":{"main":{"name":"A"},"alt_1":{"account_uid":"transferred","data":{"elo":900}}},"npc":{"npc_alt_0001_1":{"owner":"npc_0001","history":[{"kills":10}]}}}}

func _initialize() -> void:
	var c := fixture()
	var before := c.duplicate(true)
	var old := Identity.snapshot(c)
	var report := Audit.inspect(c)
	check(c==before,"audit is read-only")
	check(report["ready"] and report["missing"].size()==3,"three safe legacy fallbacks")
	var result := Audit.materialize(c)
	check(result["applied"] and result["written"]==3,"materialize three known fallbacks")
	check(c["faceit_accounts"]["own"]["main"]["account_uid"]=="faceit_you_main","human main UID")
	check(c["faceit_players"][0]["faceit_account_uid"]=="faceit_primary_npc_0001","NPC primary UID")
	check(c["faceit_accounts"]["npc"]["npc_alt_0001_1"]["account_uid"]=="npc_alt_0001_1","NPC alias UID")
	check(not c["faceit_players"][1].has("faceit_account_uid"),"no invented account")
	check(c["faceit_accounts"]["own"]["alt_1"]["account_uid"]=="transferred","existing UID unchanged")
	check(Identity.snapshot(c)==old,"same account identity projection")
	before["faceit_accounts"]["own"]["main"]["account_uid"]="faceit_you_main"
	before["faceit_players"][0]["faceit_account_uid"]="faceit_primary_npc_0001"
	before["faceit_accounts"]["npc"]["npc_alt_0001_1"]["account_uid"]="npc_alt_0001_1"
	check(c==before,"all other data identical")
	check(Audit.materialize(c)["written"]==0,"idempotent")
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(c))
	check(Audit.inspect(loaded)["ready"] and Audit.materialize(loaded)["written"]==0,"JSON round trip")
	c=fixture()
	c["faceit_players"][0]["faceit_account_uid"]="faceit_you_main"
	before=c.duplicate(true)
	report=Audit.inspect(c)
	check(report["duplicates"]["faceit_you_main"].size()==2,"fallback collides with explicit UID")
	check(not Audit.materialize(c)["applied"] and c==before,"duplicate blocks all writes")
	c=fixture()
	c["faceit_accounts"]["npc"]["bad"]={"owner":"unknown","account_uid":"transferred"}
	check(Identity.snapshot(c)["accounts"].has("transferred"),"reproduce old partial snapshot ambiguity")
	check(Audit.inspect(c)["duplicates"].has("transferred"),"invalid holder still counted for duplicate diagnosis")
	c=fixture()
	c["faceit_accounts"]["own"]["main"]["account_uid"]=""
	before=c.duplicate(true)
	check(Audit.inspect(c)["invalid"].size()==1,"empty explicit UID distinct from missing")
	check(not Audit.materialize(c)["applied"] and c==before,"empty explicit UID not replaced")
	c["faceit_accounts"]["own"]["main"]["account_uid"]=123
	check(not Audit.inspect(c)["ready"],"non-string explicit UID blocked")
	c["faceit_accounts"]["own"]["main"]["account_uid"]=" padded "
	check(not Audit.inspect(c)["ready"],"padded explicit UID blocked")
	c=fixture()
	c["darknet_market"]={"history":{"1":{"uid":"faceit_you_main"}}}
	before=c.duplicate(true)
	check(Audit.inspect(c)["review"][0]["sources"].has("darknet_market/history"),"historic sale requires review")
	check(not Audit.materialize(c)["applied"] and c==before,"no ownership guess from sale")
	c=fixture()
	c["npc_generations"]={"retired_aliases":{"old":{"account_uid":"npc_alt_0001_1"}}}
	check(not Audit.inspect(c)["ready"],"retired UID overlap requires review")
	c=fixture()
	c["darknet_service"]={"active":{"kind":"BOOST","client":"npc_0001","uid":"faceit_you_main","slot":"main"}}
	check(not Audit.inspect(c)["ready"],"active loan references missing UID")
	c["faceit_accounts"]["own"]["main"]["account_uid"]="faceit_you_main"
	check(Audit.inspect(c)["ready"],"known explicit loan UID does not block unrelated safe fallbacks")
	c=fixture()
	c["faceit_accounts"]["own"]["main"].make_read_only()
	check(not Audit.materialize(c)["applied"],"read-only row blocks batch")
	c=fixture()
	c["faceit_accounts"]["own"].clear()
	c["faceit_accounts"]["active"]=""
	check(Audit.materialize(c)["written"]==2 and c["faceit_accounts"]["own"].is_empty(),"zero accounts stays zero")
	check(not Audit.materialize({})["applied"],"unnormalized input blocked")
	check(not Audit.inspect({"faceit_players":null,"faceit_accounts":{"own":null,"npc":null}})["ready"],"malformed root blocked")
	c=fixture()
	var planned := Audit.inspect(c)
	c["faceit_players"][0]["faceit_account_uid"]="faceit_you_main"
	check(planned["ready"] and not Audit.materialize(c)["applied"],"revalidate stale plan")
	c=fixture()
	c["darknet_service"]={"active":null}
	check(not Audit.inspect(c)["ready"],"damaged active contract ledger blocks migration")
	c=fixture()
	c["darknet_market"]={"history":null}
	check(not Audit.inspect(c)["ready"],"damaged sale history blocks migration")
	c=fixture()
	c["faceit_accounts"]["active"]="missing"
	check(not Audit.inspect(c)["ready"],"invalid active slot blocks migration")
	c=fixture()
	c["darknet_market"]={"history":{"1":null}}
	before=c.duplicate(true)
	check(not Audit.materialize(c)["applied"] and c==before,"malformed nested sale evidence blocks batch")
	c=fixture()
	c["darknet_service"]={"npc_history":[{"uid":null}]}
	check(not Audit.inspect(c)["ready"],"malformed historical contract UID blocks batch")
	c=fixture()
	c["npc_generations"]={"retired_aliases":{"old":null}}
	check(not Audit.inspect(c)["ready"],"malformed retired alias blocks batch")
	c=fixture()
	c["darknet_market"]={"cost_basis":{"":{}}}
	check(not Audit.inspect(c)["ready"],"invalid ledger UID key blocks batch")
	c=fixture()
	c["darknet_service"]={"npc_clients":{"npc_0001":"npc_0002"},"npc_active":{}}
	check(not Audit.inspect(c)["ready"],"orphan client index blocks batch")
	c=fixture()
	c["faceit_moderation"]={"log":[{"account_uid":"faceit_you_main"}]}
	check(not Audit.inspect(c)["ready"],"moderation evidence blocks ambiguous fallback")
	c["faceit_accounts"]["own"]["main"]["account_uid"]="faceit_you_main"
	check(Audit.inspect(c)["ready"],"explicit UID with moderation evidence is valid")
	c=fixture()
	c["faceit_moderation"]={"log":[null]}
	check(not Audit.inspect(c)["ready"],"malformed moderation evidence blocks batch")
	print("IDENTITY UID AUDIT: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
