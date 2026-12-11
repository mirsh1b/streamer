extends SceneTree
const Pro = preload("res://scripts/pro_stats.gd")
const Awards = preload("res://scripts/annual_awards.gd")
var checks := 0
var failures := 0

func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)

func _initialize() -> void:
	var board: Array=[]
	var ours: Array=[]
	var theirs: Array=[]
	for i in range(10):
		var id := "you" if i==0 else "npc_%d"%i
		var p := {"id":id,"name":"same nickname","development":{"age":24}}
		if i<5: ours.append(p)
		else: theirs.append(p)
		board.append({"id":id,"team":0 if i<5 else 1,"rating":1.25,"kills":20,"deaths":15,"assists":5})
	var result := {"scoreboard":board,"our_score":13,"enemy_score":9,"map":"MIRAGE"}
	var c := {}
	var event := {}
	check(Pro.record(c,result,1,"AAA","BBB","T1","TEST",ours,theirs),"official map accepted")
	Awards.track_map(event,board,ours,theirs,"AAA","BBB",true,false)
	check(int(event.get("award_maps",0))==1 and event.get("award_players",{}).size()==10,"ten people credited")
	check(int(event["award_players"]["you"]["maps"])==int(event["award_players"]["npc_1"]["maps"]),"hero and NPC same credit")
	var before := JSON.stringify(c)
	var before_awards := JSON.stringify(event)
	var bad := result.duplicate(true)
	bad["scoreboard"][0]["id"]="alt_1"
	check(not Pro.record(c,bad,2,"AAA","BBB","T1","TEST"),"account not official person")
	Awards.track_map(event,bad["scoreboard"],ours,theirs,"AAA","BBB",true,false)
	check(JSON.stringify(c)==before and JSON.stringify(event)==before_awards,"no partial writes for alias")
	bad=result.duplicate(true)
	bad["scoreboard"][9]["rating"]=NAN
	check(not Pro.record(c,bad,2,"AAA","BBB","T1","TEST"),"nonfinite rating rejected")
	Awards.track_map(event,bad["scoreboard"],ours,theirs,"AAA","BBB",true,false)
	check(JSON.stringify(c)==before and JSON.stringify(event)==before_awards,"no partial writes for damaged final row")
	bad=result.duplicate(true)
	bad["scoreboard"][0]["team"]=1
	bad["scoreboard"][5]["team"]=0
	check(not Pro.record(c,bad,2,"AAA","BBB","T1","TEST",ours,theirs),"HLTV rejects swapped sides")
	Awards.track_map(event,bad["scoreboard"],ours,theirs,"AAA","BBB",true,false)
	check(JSON.stringify(c)==before and JSON.stringify(event)==before_awards,"swapped sides rejected atomically")
	var restored: Dictionary=JSON.parse_string(before)
	check(Pro.record(restored,result,2,"AAA","BBB","T1","TEST"),"JSON reload permits same valid rules")
	print("IDENTITY PRO INTEGRATION: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
