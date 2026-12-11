extends RefCounted

# A conversation can continue only from an actual, paired response. This is
# a projection of the supplied private thread, not a lookup of a hidden owner.
const EXCLUDED := ["OTHER", "PLAY", "FRIEND", "INSULT", "APOLOGY"]
const MAX_AGE := 7 * 1440

static func _integer(value: Variant) -> int:
	if not (value is int or value is float): return -1
	if not is_finite(float(value)) or float(value)<0.0 or float(value)>9007199254740991.0 or floor(float(value))!=float(value): return -1
	return int(value)

static func last_answered(history: Array, contact: String, now: int) -> Dictionary:
	if contact.is_empty() or now<0: return {}
	var by_serial: Dictionary={}
	var conflicts: Dictionary={}
	for raw in history:
		if not raw is Dictionary or raw.get("id")!=contact: continue
		var serial := _integer(raw.get("serial"))
		if serial<1: continue
		if by_serial.has(serial) and by_serial[serial]!=raw:
			conflicts[serial]=true
		else:
			by_serial[serial]=raw
	var best: Dictionary={}
	var best_serial := -1
	for serial in by_serial:
		var row: Dictionary=by_serial[serial]
		if serial<=best_serial or conflicts.has(serial) or row.get("source")!="DIRECT" or row.has("action") or row.get("discussion_answer",true)!=true: continue
		var received := _integer(row.get("minute"))
		if received<0 or received>now or now-received>MAX_AGE: continue
		var reply: Variant=row.get("reply")
		if not reply is Dictionary or reply.get("recall",false)!=false: continue
		if not reply.get("ru") is String or not reply.get("en") is String or reply["ru"].strip_edges().is_empty() or reply["en"].strip_edges().is_empty(): continue
		var question_serial := _integer(row.get("reply_to_serial"))
		if question_serial<1 or question_serial>=serial or conflicts.has(question_serial) or not by_serial.has(question_serial): continue
		var question: Dictionary=by_serial[question_serial]
		if question.get("source")!="PLAYER" or question.get("delivery")!="READ" or question.get("recall",false)!=false or question.has("action"): continue
		var sent := _integer(question.get("minute"))
		if sent<0 or sent>received or now-sent>MAX_AGE: continue
		var topic: Variant=question.get("topic")
		if not topic is String or topic.is_empty() or topic in EXCLUDED or row.get("topic")!=topic: continue
		var context: Variant=question.get("context_text",question.get("text"))
		if not context is String or context.strip_edges().is_empty() or context.length()>300: continue
		best={"topic":topic,"context_text":context}
		best_serial=serial
	return best
