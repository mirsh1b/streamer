extends SceneTree
const Evidence = preload("res://scripts/identity_ranked_person_evidence.gd")
var checks := 0
var failures := 0

func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)

func fixture() -> Dictionary:
	var board: Array=[]
	var stamp := {}
	for i in range(10):
		var id := "you" if i==0 else "npc_%d"%i
		var member := "npc_alt_1_2" if i==1 else id
		board.append({"id":member,"team":0 if i<5 else 1,"rating":1.25,"elo_before":1000,"elo_after":1025,"elo_delta_actual":25})
		stamp[member]={"operator_id":id,"owner_id":id,"account_uid":"uid_%d"%i,"slot":"main" if i==0 else member,"nick":"same"}
	return {"day":2,"elo":650,"profile_match_archive":{"maps":{"1":{"day":1,"our_score":13,"enemy_score":8,"scoreboard":board}},"identity_by_match":{"1":stamp}}}

func _initialize() -> void:
	var c := fixture()
	var before := JSON.stringify(c)
	var own := Evidence.summary(c,"you")
	check(own["maps"]==1 and own["own_maps"]==1 and own["wins"]==1 and own["rating"]==1.25,"own match")
	check(Evidence.summary(c,"npc_1")==own,"same rules for NPC alt operator")
	check(JSON.stringify(c)==before,"read-only")
	check(Evidence.summary(c,"npc_alt_1_2").is_empty(),"not an account lookup")
	check(Evidence.summary(c,"npc_6")["wins"]==0,"opposite side")
	c["faceit_accounts"]={"active":"alt_1","own":{"alt_1":{"account_uid":"purchased"}}}
	c["elo"]=5000
	c["matches"]=500
	check(Evidence.summary(c,"you")==own,"inventory and purchased stats irrelevant")
	var archive: Dictionary=c["profile_match_archive"]
	var stamp: Dictionary=archive["identity_by_match"]["1"]
	stamp["you"]["owner_id"]="npc_42"
	check(Evidence.summary(c,"you")["other_maps"]==1,"other recorded owner")
	check(Evidence.summary(c,"npc_42")["maps"]==0,"owner not credited as operator")
	stamp["you"]["owner_id"]=""
	check(Evidence.summary(c,"you")["unknown_owner_maps"]==1,"unknown owner not guessed")
	check(Evidence.summary(JSON.parse_string(JSON.stringify(c)),"you")==Evidence.summary(c,"you"),"JSON reload")
	stamp["you"]["owner_id"]="you"
	stamp["npc_alt_1_2"]["account_uid"]="uid_0"
	check(Evidence.summary(c,"you")["maps"]==0,"duplicate UID")
	stamp["npc_alt_1_2"]["account_uid"]="uid_1"
	stamp["npc_alt_1_2"]["operator_id"]="you"
	check(Evidence.summary(c,"you")["maps"]==0,"duplicate operator")
	stamp["npc_alt_1_2"]["operator_id"]="npc_1"
	var card: Dictionary=archive["maps"]["1"]
	card["scoreboard"][0]["elo_delta_actual"]=26
	check(Evidence.summary(c,"you")["maps"]==0,"inconsistent settlement")
	card["scoreboard"][0]["elo_delta_actual"]=25
	card["scoreboard"][0].erase("elo_after")
	check(Evidence.summary(c,"you")["maps"]==0,"unsettled card")
	card["scoreboard"][0]["elo_after"]=1025
	card["scoreboard"][0]["rating"]=NAN
	check(Evidence.summary(c,"you")["maps"]==0,"invalid rating")
	card["scoreboard"][0]["rating"]=1.25
	card["day"]=3
	check(Evidence.summary(c,"you")["maps"]==0,"future card")
	card["day"]=1
	archive["identity_by_match"]["01"]=stamp.duplicate(true)
	archive["maps"]["01"]=card.duplicate(true)
	check(Evidence.summary(c,"you")["maps"]==1,"noncanonical duplicate key")
	stamp.erase("npc_9")
	check(Evidence.summary(c,"you")["maps"]==0,"incomplete stamp")
	check(Evidence.summary({},"you")["maps"]==0,"no fabricated legacy evidence")
	print("IDENTITY RANKED PERSON EVIDENCE: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
