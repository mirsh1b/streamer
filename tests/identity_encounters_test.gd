extends SceneTree
const E=preload("res://scripts/identity_encounters.gd")
var checks:=0
var failures:=0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
func add(c: Dictionary, event: String, day: int, observer: String, targets: Array[String]) -> void:
	var rows: Array=[]
	var stamps: Dictionary={}
	for i in range(10):
		var id: String="slot_%d"%i
		var uid: String="uid_%s_%d"%[event,i]
		if i>0 and i<=targets.size(): uid=targets[i-1]
		var name: String="Nick_%d"%i
		rows.append({"id":id,"name":name,"role":"ENTRY","team":int(i>=5),"skill":99})
		stamps[id]={"account_uid":uid,"operator_id":observer if i==0 else "npc_%d"%i,"nick":name,"owner_id":"SECRET"}
	c["profile_match_archive"]["maps"][event]={"day":day,"map":"Mirage","scoreboard":rows}
	c["profile_match_archive"]["identity_by_match"][event]=stamps
func _initialize() -> void:
	var c: Dictionary={"profile_match_archive":{"maps":{},"identity_by_match":{}}}
	add(c,"1",2,"you",["a"])
	add(c,"2",3,"you",["b"])
	add(c,"3",4,"you",["a","b"])
	add(c,"4",3,"you",["a"])
	add(c,"5",3,"npc_9",["a","b"])
	# npc_9 must not duplicate another operator in fixture.
	c["profile_match_archive"]["identity_by_match"]["5"]["slot_9"]["operator_id"]="npc_99"
	var history: Array=[]
	for id in ["1","2","3","4","5","1"]: history.append({"profile_match_id":id})
	var before:=c.duplicate(true)
	var view:=E.read_match(c,"you","1",4)
	check(view["accounts"].size()==9,"only other participants")
	check(not JSON.stringify(view).contains("SECRET") and not JSON.stringify(view).contains("operator_id") and not JSON.stringify(view).contains("skill"),"private fields excluded")
	check(E.read_match(c,"outsider","1",4).is_empty(),"outsider blocked")
	check(E.read_match(c,"you","5",4).is_empty(),"foreign match blocked")
	check(E.read_match(c,"you","1",1).is_empty(),"future blocked")
	check(E.recent(c,"you",history,4).size()==4,"duplicate history deduped")
	var prior:=E.compare(c,"you",history,"a","b",3)
	check(prior["state"]=="POSSIBLE" and prior["support"]==1,"one weak role/map clue")
	var result:=E.compare(c,"you",history,"a","b",4)
	check(result["state"]=="MIXED" and result["counter"]==1 and not result["confirmed"],"coappearance counter evidence")
	check(result==E.compare(c,"you",history,"b","a",4),"pair symmetry")
	check(E.compare(c,"npc_9",[{"profile_match_id":"5"}],"a","b",4)["counter"]==1,"NPC same API")
	check(E.compare(c,"you",history,"a","unknown",4)["state"]=="UNKNOWN","unknown candidate")
	check(E.compare(JSON.parse_string(JSON.stringify(c)),"you",history,"a","b",4)==result,"JSON reload")
	history.reverse()
	check(E.compare(c,"you",history,"a","b",4)==result,"order independence")
	check(c==before,"read-only")
	var damaged:=c.duplicate(true)
	damaged["profile_match_archive"]["identity_by_match"]["1"]["slot_1"]["account_uid"]=damaged["profile_match_archive"]["identity_by_match"]["1"]["slot_0"]["account_uid"]
	check(E.read_match(damaged,"you","1",4).is_empty(),"duplicate uid blocked")
	damaged=c.duplicate(true)
	damaged["profile_match_archive"]["identity_by_match"]["1"].erase("slot_1")
	check(E.read_match(damaged,"you","1",4).is_empty(),"missing stamp blocked")
	damaged=c.duplicate(true)
	damaged["profile_match_archive"]["maps"]["1"]["scoreboard"][1]["name"]="wrong"
	check(E.read_match(damaged,"you","1",4).is_empty(),"mismatched nickname blocked")
	check(E.read_match(c,"you","01",4).is_empty(),"noncanonical id blocked")
	print("Identity encounters: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
