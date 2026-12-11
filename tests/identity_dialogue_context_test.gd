extends SceneTree
const Context=preload("res://scripts/identity_dialogue_context.gd")
var checks:=0
var failed:=0
func check(label: String, actual: Variant, expected: Variant) -> void:
	checks+=1
	if actual!=expected:
		failed+=1
		printerr("FAIL ",label,": ",actual," expected ",expected)
	else: print("PASS ",label)
func question(serial: int=1, topic: String="AIM", minute: int=100, id: String="npc_1") -> Dictionary:
	return {"id":id,"source":"PLAYER","serial":serial,"topic":topic,"minute":minute,"delivery":"READ","text":"how to aim"}
func answer(serial: int=2, to: int=1, topic: String="AIM", minute: int=101, id: String="npc_1") -> Dictionary:
	return {"id":id,"source":"DIRECT","serial":serial,"reply_to_serial":to,"topic":topic,"minute":minute,"reply":{"ru":"тренируйся","en":"practice"}}
func get_context(rows: Array, now: int=110, id: String="npc_1") -> Dictionary:
	return Context.last_answered(rows,id,now)
func _initialize() -> void:
	var q:=question()
	var a:=answer()
	var expected:={"topic":"AIM","context_text":"how to aim"}
	check("paired reply",get_context([a,q]),expected)
	check("unordered paired reply",get_context([q,a]),expected)
	var unread:=question(3,"AWP",105); unread["delivery"]="UNREAD"
	check("unanswered newer question cannot replace answered topic",get_context([unread,a,q]),expected)
	check("unanswered only",get_context([unread]),{})
	check("other contact",get_context([a,q],110,"npc_2"),{})
	check("cross-contact forged reply",get_context([answer(2,1,"AIM",101,"npc_2"),q]),{})
	check("future reply",get_context([answer(2,1,"AIM",111),q]),{})
	check("expired discussion",get_context([a,q],11000),{})
	check("invalid chronology",get_context([answer(2,1,"AIM",99),q]),{})
	check("topic mismatch",get_context([answer(2,1,"AWP"),q]),{})
	check("orphan reply",get_context([a]),{})
	var declined:=a.duplicate(true); declined["discussion_answer"]=false
	check("spam or removal response excluded",get_context([declined,q]),{})
	var recall:=a.duplicate(true); recall["reply"]["recall"]=true
	check("recall not new evidence",get_context([recall,q]),{})
	var action:=a.duplicate(true); action["action"]={"type":"PARTY"}
	check("action not discussion",get_context([action,q]),{})
	check("identical duplicate harmless",get_context([a,a,q,q]),expected)
	var conflict:=q.duplicate(true); conflict["text"]="different"
	check("conflicting serial fails closed",get_context([a,q,conflict]),{})
	var more:=question(3,"AWP",105); more["context_text"]="how to AWP"
	check("latest delivered response wins",get_context([a,q,more,answer(4,3,"AWP",106)]),{"topic":"AWP","context_text":"how to AWP"})
	var snapshot: Array=[a,q]; var before:=snapshot.duplicate(true)
	get_context(snapshot)
	check("read-only projection",snapshot,before)
	check("malformed rows",get_context([null,1,{}, {"id":"npc_1","serial":"abc"}]),{})
	print("RESULT ",checks-failed,"/",checks," passed")
	quit(0 if failed==0 else 1)
