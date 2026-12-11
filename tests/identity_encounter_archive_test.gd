extends SceneTree
const Archive=preload("res://scripts/profile_match_archive.gd")
const Memory=preload("res://scripts/identity_encounter_memory.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
func result_fixture() -> Dictionary:
	var board: Array=[]
	var stamps: Dictionary={}
	for i in range(10):
		var id: String="you" if i==0 else "npc_%d"%i
		var name: String="Player%d"%i
		if i==1: id="npc_alt_1_2"
		board.append({"id":id,"name":name,"team":int(i>=5),"role":"ENTRY","kills":10,"deaths":10,"assists":2,"elo_before":1000})
		stamps[id]={"account_uid":"uid_%d"%i,"operator_id":"you" if i==0 else "npc_%d"%i,"owner_id":"npc_client" if i==1 else ("you" if i==0 else "npc_%d"%i),"slot":"alt1" if i==0 else id,"nick":name}
	return {"scoreboard":board,"map":"Mirage","our_score":13,"enemy_score":9,"lobby":{"_identity_at_start":stamps}}
func _initialize() -> void:
	var c: Dictionary={"day":2}
	var result:=result_fixture()
	var id:=Archive.record(c,result,2)
	check(not id.is_empty(),"actual archive writer")
	check(not c.has(Memory.FIELD),"archive creation alone grants no memory")
	for i in range(9):
		Archive.record_elo(c,id,{"id":result["scoreboard"][i]["id"],"elo_before":1000,"elo_after":1025,"elo_delta_actual":25})
	check(not c.has(Memory.FIELD),"nine Elo updates still incomplete")
	Archive.record_elo(c,id,{"id":result["scoreboard"][9]["id"],"elo_before":1000,"elo_after":975,"elo_delta_actual":-25})
	check(Memory.history(c,"you",[],2).size()==1,"player memory from real hook")
	check(Memory.history(c,"npc_1",[],2).size()==1,"alternate account remembers for operator")
	check(Memory.history(c,"npc_client",[],2).is_empty(),"loan owner did not play")
	var before:=c.duplicate(true)
	Archive.record_elo(c,id,{"id":result["scoreboard"][9]["id"],"elo_before":1000,"elo_after":975,"elo_delta_actual":-25})
	check(c==before,"repeat Elo callback idempotent")
	Archive.prune(c)
	check(c["profile_match_archive"]["maps"].has(id),"observer reference protects archive")
	check(c["profile_match_archive"]["identity_by_match"].has(id),"stamp retained with card")
	var saved: Dictionary=JSON.parse_string(JSON.stringify(c))
	check(Memory.history(saved,"you",[],2)==Memory.history(c,"you",[],2),"JSON archive and memory roundtrip")
	print("Identity encounter archive: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
