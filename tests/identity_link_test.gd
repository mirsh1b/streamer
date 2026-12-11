extends SceneTree
const Identity = preload("res://scripts/identity_link.gd")
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	var s := {"nickname":"LegacyHuman","registered":false,"channels":{"old":[{"id":"you","name":"Old","text":"hi"}]}}
	var old := s.duplicate(true)
	check(not Identity.initialize_player(s) and s==old,"unregistered profile stays unregistered")
	check(Identity.player_author(s).is_empty(),"unregistered cannot author")
	check(not Identity.register_player(s,"x") and s==old,"short name rejected")
	check(not Identity.register_player(s,"X\nY") and s==old,"control character rejected")
	check(not Identity.register_player(s,"X\u202eY") and s==old,"bidi override rejected")
	check(Identity.register_player(s,"  LinkHero  ") and s["link_uid"]=="link:you","register independent human")
	var first := Identity.player_author(s)
	check(first=={"id":"you","name":"LinkHero","link_uid":"link:you"},"human author snapshot")
	check(Identity.register_player(s,"Renamed") and Identity.player_author(s)["link_uid"]==first["link_uid"],"rename same identity")
	check(first["name"]=="LinkHero" and s["channels"]==old["channels"],"old messages unchanged")
	var legacy := {"registered":true,"nickname":"Legacy"}
	check(Identity.initialize_player(legacy) and legacy["link_uid"]=="link:you","legacy registration migrated")
	legacy["link_uid"]="link:npc_0001"
	check(not Identity.initialize_player(legacy) and not Identity.register_player(legacy,"Another") and Identity.player_author(legacy).is_empty(),"contradictory human UID preserved and not used")
	var p := {"id":"npc_0001","name":"PersonName","faceit_name":"PurchasedName","faceit_account_uid":"old_uid"}
	old=p.duplicate(true)
	check(Identity.npc_name(p)=="PersonName" and p==old,"read-only legacy name independent from FACEIT")
	check(Identity.initialize_npc(p),"NPC identity initialized")
	var author := Identity.npc_author(p["id"],p)
	check(author=={"id":"npc_0001","name":"PersonName","link_uid":"link:npc_0001"},"NPC author snapshot")
	p["faceit_account_uid"]="new_uid"
	p["faceit_name"]="DifferentFACEIT"
	check(Identity.npc_author(p["id"],p)==author,"FACEIT trade does not rename LINK")
	p["name"]="ChangedPhysicalCaption"
	check(Identity.npc_name(p)=="PersonName","stored nickname independent from person caption changes")
	p["faceit_no_account"]=true
	check(Identity.npc_author(p["id"],p)==author,"zero FACEIT accounts does not delete LINK")
	check(Identity.initialize_npc(p) and p["link_identity"]["nickname"]=="PersonName","initialization idempotent")
	var clone := p.duplicate(true)
	clone["id"]="npc_0002"
	check(Identity.npc_identity(clone).is_empty(),"copied identity cannot become another person's")
	var alias := p.duplicate(true)
	alias["id"]="npc_alt_0001_1"
	alias["is_alias"]=true
	check(Identity.npc_identity(alias).is_empty() and not Identity.initialize_npc(alias),"alias not a LINK identity")
	check(Identity.npc_author("npc_0002",p).is_empty(),"wrong roster index rejected")
	check(Identity.npc_author("npc_0999",{"name":"LegacyFixture"})["link_uid"]=="link:npc_0999","legacy keyed person projection")
	p["retired_day"]=90
	check(Identity.npc_name(p)=="PersonName" and Identity.npc_author(p["id"],p).is_empty(),"retired public history remains but no new author")
	var restored: Dictionary=JSON.parse_string(JSON.stringify(p))
	check(Identity.npc_identity(restored)==Identity.npc_identity(p),"JSON roundtrip")
	p["link_identity"]["link_uid"]="wrong"
	check(not Identity.initialize_npc(p) and Identity.npc_name(p).is_empty() and p["link_identity"]["link_uid"]=="wrong","malformed explicit evidence not overwritten")
	var newer := {"id":"npc_0003","name":"PersonName"}
	check(Identity.initialize_npc(newer) and newer["link_identity"]["link_uid"]!=author["link_uid"],"new person same name unique identity")
	print("IDENTITY LINK: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
