extends SceneTree
const Q=preload("res://scripts/identity_qualification.gd")
var checks:=0
var failures:=0
func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)
func attempt(c: Dictionary,id: String,uid: String,break_at: int=-1) -> Dictionary:
	var q: Dictionary={"status":"ACTIVE","identity_version":1,"season":1,"played":0,"wins":0}
	Q.begin(c,id,uid,1,1)
	for i in range(5):
		Q.observe(c,q,id,uid,{"operator_id":"npc_99" if i==break_at else id,"account_uid":uid},i+2)
		q["played"]+=1
		q["wins"]+=int(i<3)
	q["status"]="QUALIFIED"
	Q.finish(c,q,id,uid,6)
	return q
func _initialize() -> void:
	var c: Dictionary={}
	var q:=attempt(c,"you","uid_a")
	check(Q.until(c,"you",6,q)==36,"earned personal grant")
	check(Q.until(c,"npc_9",6,q)==0,"transferred account not grant")
	check(Q.until(c,"you",6,{})==36,"switch account preserves grant")
	check(Q.until(c,"you",37,{})==0,"expiry")
	check(Q.until(JSON.parse_string(JSON.stringify(c)),"you",6,{})==36,"JSON")
	Q.consume(c,"you",q)
	check(Q.until(c,"you",6,q)==0,"consumed once")
	q=attempt(c,"npc_1","uid_b")
	check(Q.until(c,"npc_1",6,q)==36,"same NPC rule")
	check(Q.until(c,"you",6,q)==0,"NPC grant private")
	q=attempt(c,"you","uid_c",2)
	check(Q.until(c,"you",6,q)==0,"mixed operator cannot earn grant")
	check(q["status"]=="QUALIFIED","account badge retained")
	var legacy: Dictionary={"status":"QUALIFIED","scouting_until":30}
	check(Q.until(c,"you",10,legacy)==30,"legacy behavior retained")
	check(Q.until(c,"npc_1",10,legacy)==36,"legacy never applied to NPC")
	Q.consume(c,"you",legacy)
	check(legacy["scouting_until"]==0,"legacy consumption")
	check(Q.active_uid({"faceit_accounts":{"active":"main","own":{"main":{"account_uid":"uid_d"}}}})=="uid_d","explicit UID")
	check(Q.active_uid({"faceit_accounts":{"active":"main","own":{"main":{}}}}).is_empty(),"missing UID not guessed")
	var bad: Dictionary={"status":"QUALIFIED","identity_version":1,"scouting_until":99}
	check(Q.until(c,"you",10,bad)==0,"new account badge cannot bypass personal grant")
	print("IDENTITY QUALIFICATION: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
