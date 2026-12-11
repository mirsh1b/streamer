extends SceneTree
const Report = preload("res://scripts/identity_club_report.gd")
var checks:=0
var failures:=0
func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)
func game(id: int,day: int,a: String,b: String,sa: int,sb: int,side: int) -> Dictionary:
	return {"id":id,"day":day,"a":a,"b":b,"score_a":sa,"score_b":sb,"tier":"T1","map":"MIRAGE","event":"CUP","rows":[["you","Old name",side,20,10,5,0,0,0,1.5,"ENTRY"],["former","Former",side,20,10,5,0,0,0,1.1,"AWP"],["enemy","Enemy",1-side,20,10,5,0,0,0,0.9,"AWP"]]}
func _initialize() -> void:
	var maps: Array=[game(2,2,"B","A",13,8,1),game(1,1,"A","B",13,7,0),game(3,3,"B","C",13,6,0)]
	var roster: Array=[{"id":"you","name":"Current name","team":"A","role":"ENTRY"},{"id":"new","name":"New","team":"A","role":"AWP"},{"id":"former","name":"Former","team":"B","role":"AWP"}]
	var before:=JSON.stringify([maps,roster])
	var data:=Report.build(maps,roster,"A")
	check(data["maps"]==2 and data["wins"]==1 and data["losses"]==1,"team-side results")
	check(data["rounds_for"]==21 and data["rounds_against"]==20,"round totals")
	check(data["tiers"]["T1"]==2,"tier totals")
	check(data["recent"][0]["id"]==2 and data["recent"][0]["score_for"]==8,"chronology and perspective")
	check(data["roster"].size()==2 and data["roster"][0]["id"]=="you","current roster")
	check(data["roster"][0]["rating"]==1.5 and data["roster"][0]["maps"]==2,"personal club rating")
	check(data["roster"][0]["name"]=="Current name","current nickname retained")
	check(data["roster"][1]["maps"]==0 and not data["roster"][1].has("rating"),"no invented rating")
	check(data["players"].has("former") and not data["players"].has("enemy"),"former player only in history")
	check(JSON.stringify([maps,roster])==before,"read-only")
	check(Report.build([],roster,"A")["roster"].size()==2,"club with no maps")
	check(Report.build(maps,roster,"Z")["maps"]==0,"unknown club")
	var restored: Array=JSON.parse_string(before)
	check(Report.build(restored[0],restored[1],"A")==data,"JSON reload")
	for i in range(4,10): maps.append(game(i,i,"A","B",13,7,0))
	check(Report.build(maps,roster,"A")["recent"].size()==5,"bounded form")
	print("IDENTITY CLUB REPORT: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
