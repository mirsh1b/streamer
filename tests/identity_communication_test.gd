extends SceneTree
const C=preload("res://scripts/identity_communication.gd")
const S=preload("res://scripts/identity_account_suspicion.gd")
const E=preload("res://scripts/identity_boost_evidence.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func messages(day: int,pair: Dictionary,changed: bool=false) -> Array:
	var minute: int=(day-1)*1440+480
	var baseline: String="We should play a calm round and keep good trades."
	var different: String="Coordination! Communication! Positioning! Responsibilities! Preparation! Consistency!"
	var text: String=different if changed else baseline
	var outgoing: Dictionary={"id":"npc_1","source":"PLAYER","delivery":"READ","topic":"TACTICS","serial":day*2-1,"minute":minute,"text":text,C.STAMP:pair.duplicate()}
	var incoming: Dictionary={"id":"npc_1","source":"DIRECT","discussion_answer":true,"topic":"TACTICS","serial":day*2,"reply_to_serial":day*2-1,"minute":minute,"reply":{"en":text},C.STAMP:pair.duplicate()}
	return [outgoing,incoming]
func _initialize() -> void:
	var pair: Dictionary={"human":"human_uid","contact":"npc_uid","recipient":"npc_1"}
	var c: Dictionary={}
	for day in range(1,4):
		var rows:=messages(day,pair)
		check(C.exchange(c,rows[0],rows[1],pair,true),"baseline reciprocal receipt")
	check(S.summary(c,"you","npc_uid",3)["support"]==0,"baseline is not evidence")
	var rows:=messages(4,pair,true)
	check(C.exchange(c,rows[0],rows[1],pair,true),"changed text receipt")
	check(S.summary(c,"you","npc_uid",4)["support"]==1 and S.summary(c,"npc_1","human_uid",4)["support"]==1,"same policy for both readers")
	check(not C.exchange(c,rows[0],rows[1],pair,true),"replay idempotent")
	check(S.summary(c,"you","npc_uid",4)["state"]=="UNKNOWN","one signal insufficient")
	check(S.summary(c,"outsider","npc_uid",4)["support"]==0,"observer isolation")
	check(not JSON.stringify(c[C.FIELD]).contains("Coordination"),"samples retain features, not text")
	var stale:=messages(5,pair,true)
	var other: Dictionary=pair.duplicate()
	other["contact"]="other_uid"
	check(not C.exchange(c,stale[0],stale[1],other,true),"changed account cannot inherit delayed reply")
	stale[0]["delivery"]="UNREAD"
	check(not C.exchange(c,stale[0],stale[1],pair,true),"unread text rejected")
	stale[0]["delivery"]="READ"
	check(C.exchange(c,stale[0],stale[1],pair,false),"delayed NPC receipt")
	check(c[C.FIELD]["you"]["npc_uid"].size()==4 and c[C.FIELD]["npc_1"]["human_uid"].size()==5,"player has not read delayed reply")
	C.read_thread(c,[stale[1],stale[0]])
	check(c[C.FIELD]["you"]["npc_uid"].size()==5,"opening thread remembers reply")
	var before:=c.duplicate(true)
	C.read_thread(c,[stale[1],stale[0]])
	check(c==before,"read replay does not add evidence")
	check(E.report(JSON.parse_string(JSON.stringify(c)),"you","npc_uid",[],5)==E.report(c,"you","npc_uid",[],5),"JSON projection")
	var ledger: Dictionary={}
	S.observe(ledger,"npc_1","uid","ranked:123",6,"STYLE",true)
	S.observe(ledger,"npc_1","uid","match:123",6,"STYLE",true)
	S.observe(ledger,"npc_1","uid","ranked:124",6,"STYLE",true)
	check(S.summary(ledger,"npc_1","uid",6)["support"]==1,"same match and same day cannot multiply")
	S.observe(ledger,"npc_1","uid","ranked:125",6,"STYLE",false)
	check(S.summary(ledger,"npc_1","uid",6)["support"]==0,"mixed day inconclusive")
	for day in range(7,10):
		S.observe(ledger,"npc_1","uid","style:%d"%day,day,"STYLE",true)
		S.observe(ledger,"npc_1","uid","comm:%d"%day,day,"COMMUNICATION",true)
	check(E.discuss(ledger,"npc_1","you","uid",[],"private:1",9,true),"persistent direct evidence may originate hearsay")
	check(not E.discuss(ledger,"you","other","uid",[],"private:2",9,true),"hearsay cannot relay as direct evidence")
	check(E.report(ledger,"you","uid",[],9)["state"]=="HEARSAY","hearsay separate from proof")
	print("IDENTITY COMMUNICATION: %d checks; %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
