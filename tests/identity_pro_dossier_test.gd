extends SceneTree
const Dossier = preload("res://scripts/identity_pro_dossier.gd")
const Pro = preload("res://scripts/pro_stats.gd")
var checks := 0
var failures := 0

func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)

func _initialize() -> void:
	var c := {"day":10,"elo":650,"faceit_accounts":{"active":"main"},"club_market":{"clubs":{"A":{"roster":[{"id":"npc_1","signed_day":1,"end":20,"role":"AWP"}]},"B":{"roster":[]}}},"pro_career":{"contract":{"tag":"A","start":1,"end":20,"role":"ENTRY"}},"annual_awards":{"honors":{"you":{"titles":2,"mvps":1},"npc_1":{"titles":2,"mvps":1}}}}
	var board: Array=[]
	var ours: Array=[]
	var theirs: Array=[]
	for i in range(10):
		var id := "you" if i==0 else "npc_%d"%i
		var p := {"id":id,"name":"same"}
		if i<5: ours.append(p)
		else: theirs.append(p)
		board.append({"id":id,"team":0 if i<5 else 1,"rating":1.25})
	var result := {"scoreboard":board,"our_score":13,"enemy_score":8,"map":"MIRAGE"}
	check(Pro.record(c,result,1,"A","B","T1","TEST",ours,theirs),"verified map")
	check(Pro.record(c,result,2,"A","B","T2","TEST"),"legacy path map")
	var before := JSON.stringify(c)
	var human := Dossier.build(c,"you")
	var npc := Dossier.build(c,"npc_1")
	check(human["maps"]==2 and human["verified_maps"]==1 and human["legacy_maps"]==1,"separate evidence")
	check(human["maps"]==npc["maps"] and human["rating"]==npc["rating"] and human["honors"]==npc["honors"],"same evidence for human and NPC")
	check(human["membership"]["team"]==npc["membership"]["team"],"same current club")
	check(human["tiers"]["T1"]==1 and human["tiers"]["T2"]==1 and human["wins"]==2,"tier and wins")
	check(JSON.stringify(c)==before,"read-only")
	c["elo"]=5000
	c["faceit_accounts"]={"active":"alt_1","own":{"alt_1":{"account_uid":"other"}}}
	check(Dossier.build(c,"you")==human,"account switch/sale data irrelevant")
	check(Dossier.build(c,"alt_1").is_empty() and Dossier.build(c,"npc_alt_1_2").is_empty(),"no alias attribution")
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	check(Dossier.build(restored,"you")==human,"JSON reload")
	c["club_market"]["clubs"]["B"]["roster"].append({"id":"npc_1","signed_day":1,"end":20})
	check(Dossier.membership(c,"npc_1")["status"]=="CONFLICT","ambiguous NPC teams")
	c["club_market"]["clubs"]["B"]["roster"].append({"id":"you","signed_day":1,"end":20})
	check(Dossier.membership(c,"you")["status"]=="CONFLICT","ambiguous human teams")
	c["day"]=20
	check(Dossier.membership(c,"you")["status"]=="NONE" and Dossier.membership(c,"npc_1")["status"]=="NONE","expired contracts")
	c["pro_stats"]["maps"].append(c["pro_stats"]["maps"][0].duplicate(true))
	check(Dossier.build(c,"you")["maps"]==1,"duplicate serial excluded")
	c["pro_stats"]["maps"][1]["rows"][9][9]=NAN
	check(Dossier.build(c,"you")["maps"]==0,"damaged board excluded")
	check(Dossier.build({},"npc_999")["maps"]==0,"no invented evidence")
	print("IDENTITY PRO DOSSIER: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
