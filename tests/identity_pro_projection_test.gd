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
	var c := {"day":10,"player_name":"Hero","faceit_players":[{"id":"npc_1","name":"Same"},{"id":"npc_2","name":"Same"}],"club_market":{"clubs":{"A":{"roster":[{"id":"npc_1","signed_day":1,"end":20,"role":"AWP"}]},"B":{"roster":[{"id":"npc_2","signed_day":1,"end":10,"role":"ENTRY"}]}}},"pro_career":{"contract":{"tag":"A","start":1,"end":20,"role":"ENTRY"}}}
	var board: Array=[]
	for i in range(10):
		board.append({"id":"you" if i==0 else "npc_%d"%i,"team":0 if i<5 else 1,"rating":1.25,"kills":20,"deaths":15,"assists":5})
	var result := {"scoreboard":board,"our_score":13,"enemy_score":9,"map":"MIRAGE"}
	check(Pro.record(c,result,1,"A","B","T1","TEST"),"map one")
	check(Pro.record(c,result,9,"A","B","T2","TEST"),"map two")
	var before := JSON.stringify(c)
	check(Pro.filtered(c).size()==2 and Dossier.build(c,"you")["maps"]==2,"same official source")
	check(Pro.filtered(c,3).size()==1 and Pro.filtered(c,0,"T1").size()==1,"filters preserved")
	check(Pro.filtered(c,0,"","MIRAGE","TEST","B").size()==2,"map event team filters")
	check(Pro.roster(c).size()==2,"expired NPC excluded; human and NPC active")
	check(JSON.stringify(c)==before,"read-only projections")
	var restored: Dictionary=JSON.parse_string(before)
	check(Pro.filtered(restored).size()==2 and Pro.roster(restored).size()==2,"JSON reload")
	var maps: Array=c["pro_stats"]["maps"]
	maps.append(maps[0].duplicate(true))
	check(Pro.filtered(c).size()==1 and Dossier.build(c,"you")["maps"]==1,"duplicate serial excluded everywhere")
	maps[1]["rows"][9][3]=-1
	check(Pro.filtered(c).is_empty() and Dossier.build(c,"you")["maps"]==0,"negative stats excluded")
	maps[1]["rows"][9][3]=20
	maps[1]["rounds"]=99
	check(Pro.filtered(c).is_empty(),"invalid round total")
	maps[1]["rounds"]=22
	maps[1]["a"]="B"
	check(Pro.filtered(c).is_empty(),"same team invalid")
	maps[1]["a"]="A"
	maps[1]["day"]=11
	check(Pro.filtered(c).is_empty(),"future map invalid")
	maps[1]["day"]=9
	maps[1]["rows"][0][0]="npc_alt_1_2"
	check(Pro.filtered(c).is_empty(),"account alias invalid")
	var clubs: Dictionary=c["club_market"]["clubs"]
	clubs["B"]["roster"].append({"id":"npc_1","signed_day":1,"end":20})
	check(Pro.roster(c).size()==1 and Dossier.membership(c,"npc_1")["status"]=="CONFLICT","conflicting current clubs withheld")
	clubs["B"]["roster"].pop_back()
	c["npc_generations"]={"retired":{"npc_1":{}}}
	check(Pro.roster(c).size()==1 and Dossier.membership(c,"npc_1")["status"]=="CONFLICT","retired contract withheld")
	c.erase("npc_generations")
	c["pro_career"]["contract"]["tag"]="B"
	check(Dossier.membership(c,"you")["team"]=="B" and Pro.roster(c).size()==2,"active loan club")
	c["faceit_players"].append({"id":"npc_1","name":"Duplicate"})
	check(Pro.roster(c).size()==1,"ambiguous roster identity withheld")
	print("IDENTITY PRO PROJECTION: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
