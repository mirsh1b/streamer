extends SceneTree
const C=preload("res://scripts/identity_communication.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
func pair_rows(day: int) -> Array:
	var p: Dictionary={"human":"human_uid","contact":"npc_uid","recipient":"npc_1"}
	var minute: int=(day-1)*1440+480
	var text: String="We should play a calm round and keep good trades."
	return [{"id":"npc_1","source":"PLAYER","delivery":"READ","topic":"TACTICS","serial":day*2-1,"minute":minute,"text":text,C.STAMP:p.duplicate()},{"id":"npc_1","source":"DIRECT","discussion_answer":true,"topic":"TACTICS","serial":day*2,"reply_to_serial":day*2-1,"minute":minute,"reply":{"en":text},C.STAMP:p.duplicate()}]
func count(c: Dictionary,observer: String,uid: String) -> int:
	return c.get(C.FIELD,{}).get(observer,{}).get(uid,[]).size()
func _initialize() -> void:
	var c: Dictionary={}
	var a:=pair_rows(1)
	var b:=pair_rows(2)
	C.read_thread(c,a+b,[4])
	check(count(c,"you","npc_uid")==1 and c[C.FIELD]["you"]["npc_uid"][0]["day"]==2,"only selected incoming serial")
	check(count(c,"npc_1","human_uid")==1,"authenticated peer receipt")
	var before:=c.duplicate(true)
	C.read_thread(c,a+b,[4])
	check(c==before,"read replay idempotent")
	var d: Dictionary={}
	var mirror: Dictionary=a[1].duplicate(true)
	mirror["owner_seen"]=true
	mirror["owner_read_minute"]=600
	C.read_thread(d,[a[1],a[0],mirror,a[0].duplicate(true)],[2])
	check(count(d,"you","npc_uid")==1,"identical mirrors with read metadata accepted once")
	var conflict: Dictionary=a[1].duplicate(true)
	conflict["reply"]={"en":"Another conflicting answer about the game today."}
	d={}
	C.read_thread(d,a+[conflict],[2])
	check(d.is_empty(),"conflicting incoming mirrors denied")
	conflict=a[0].duplicate(true)
	conflict["text"]="Another conflicting question about the game today."
	C.read_thread(d,a+[conflict],[2])
	check(d.is_empty(),"conflicting outgoing mirrors denied")
	C.read_thread(d,[a[1],a[0]],[])
	check(d.is_empty(),"empty explicit selection not a read")
	C.read_thread(d,[a[1],a[0]],"2")
	check(d.is_empty(),"malformed selection not a read")
	var incoming: Dictionary=a[1].duplicate(true)
	incoming.erase(C.STAMP)
	check(not C.exchange(d,a[0],incoming,a[0][C.STAMP],true),"missing response stamp")
	incoming=a[1].duplicate(true)
	incoming[C.STAMP]["contact"]="other_uid"
	check(not C.exchange(d,a[0],incoming,a[0][C.STAMP],true),"mismatched response stamp")
	incoming=a[1].duplicate(true)
	incoming["recall"]=true
	check(not C.exchange(d,a[0],incoming,a[0][C.STAMP],true),"recalled response")
	C.read_thread(d,[b[1],a[1],b[0],a[0]],[4,2])
	check(count(d,"you","npc_uid")==2 and d[C.FIELD]["you"]["npc_uid"][0]["day"]==1,"chronological processing despite mixed order")
	check(not JSON.stringify(d).contains("We should play"),"no message text copied")
	var saved: Dictionary=JSON.parse_string(JSON.stringify(d))
	C.read_thread(saved,a+b,[2,4])
	check(count(saved,"you","npc_uid")==2,"JSON replay remains idempotent")
	print("Identity communication visibility: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
