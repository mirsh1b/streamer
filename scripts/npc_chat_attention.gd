extends RefCounted

# Shared, read-only attention policy. It never advances time, changes bonds,
# consumes world RNG, or equates a mobile notification with a read receipt.
const FREE := ["ONLINE","ON BREAK","RECOVERING","DAY OFF","FACEIT LIMIT REACHED","WEEKLY FACEIT LIMIT"]
const MOBILE := ["AT WORK","AT SCHOOL","OFFLINE","TRAINING","PARTY","QUEUED FOR FACEIT"]

static func _roll(reader: String,scope: String,now: int,salt: String) -> int:
	return posmod((reader+"/"+scope+"/"+str(floori(float(now)/60.0))+"/"+salt).hash(),100)

static func visit(reader: String,scope: String,status: String,now: int,traits: Dictionary,relation: Dictionary={},contract: bool=false) -> bool:
	if reader.is_empty() or reader=="you" or now<int(relation.get("silence_until",-1)): return false
	var sociability:=clampi(int(traits.get("sociability",40)),0,100)
	var trust:=clampi(int(relation.get("trust",40)),0,100)
	var tension:=clampi(int(relation.get("tension",0)),0,100)
	var chance:=0
	if status in FREE:
		chance=35+floori(float(sociability)*0.45)+floori(float(trust-40)*0.25)-floori(float(tension)*0.45)
		if status=="ON BREAK": chance+=12
		if contract: chance+=12
	elif status in MOBILE:
		# Rare check during an actual non-match break or ordinary offline time.
		# No reading during sleep, live play, tournament or team practice.
		chance=3+floori(float(sociability)*0.08)+floori(float(trust)*0.04)-floori(float(tension)*0.10)
		if contract: chance+=3
	else: return false
	return _roll(reader,scope,now,"visit")<clampi(chance,0,95)

static func budget(status: String,traits: Dictionary) -> int:
	if status in MOBILE: return 1
	if not status in FREE: return 0
	return clampi(2+floori(float(clampi(int(traits.get("patience",40)),0,100))/25.0),2,6)

static func mature(reader: String,scope: String,sent: int,now: int,serial: int,status: String) -> bool:
	if sent<0 or sent>now or now-sent>4320: return false
	var lag:=3+posmod((reader+scope+str(sent)+":"+str(serial)+"/lag").hash(),23)
	if status in MOBILE: lag+=30
	return now-sent>=lag

# A conversation with a question or a request is more likely to warrant a
# response than a simple acknowledgment. This does not grant any action.
static func asks(raw: String) -> bool:
	var value:=raw.strip_edges().to_lower()
	if value.contains("?"): return true
	for word in ["когда","сколько","почему","зачем","можно","как ","статус","прогресс","срок","продлен","продлён","оплат","возврат","проверь","уточни","сообщи","when","how ","why","what ","status","progress","deadline","extension","payment","refund","please","check","tell me"]:
		if value.contains(word): return true
	return false

static func reply_delay(reader: String,scope: String,serial: int,traits: Dictionary) -> int:
	return 15+floori(float(100-clampi(int(traits.get("sociability",40)),0,100))*0.6)+posmod((reader+scope+str(serial)+"/reply").hash(),46)


# Exact short closings, not substring matches: "спасибо, а когда?" remains a
# question. A closing is not a request for a further generic reply.
const CLOSINGS := ["спасибо большое","до связи","до встречи","до завтра","got it","thank you","see you","good luck","talk later","ок","окей","понял","поняла","ясно","спасибо","спс","хорошо","ладно","договорились","принято","удачи","gg","гг","ok","okay","understood","thanks","ty","alright","sure","noted"]

static func normalized(raw: String) -> String:
	var value:=raw.strip_edges().to_lower().replace("ё","е")
	for mark in [".","!",",","…","👍","👌","\n","\t"]:
		value=value.replace(mark," ")
	return " ".join(value.split(" ",false))

static func closing(raw: String) -> bool:
	if raw.contains("?"): return false
	var value:=normalized(raw)
	if value.is_empty(): return not raw.strip_edges().is_empty()
	# Accept up to four exact acknowledgment phrases in combination.
	# Never swallow a substantive clause or a new question.
	for i in range(4):
		var matched:=false
		for phrase in CLOSINGS:
			if value==phrase: return true
			if value.begins_with(phrase+" "):
				value=value.substr(phrase.length()+1)
				matched=true
				break
		if not matched: return false
	return false

# Only an unambiguous withdrawal of the preceding question. Generic thanks,
# "never mind" and changed topics alone are not authorization to discard it.
static func withdraw_previous(raw: String) -> bool:
	return normalized(raw) in ["не отвечай на предыдущий вопрос","на предыдущий вопрос отвечать не нужно","отменяю предыдущий вопрос","предыдущий вопрос уже не актуален","предыдущий вопрос неактуален","ignore my previous question","no need to answer my previous question","withdraw my previous question"] and not raw.contains("?")

static func active_conversation(history: Array,now: int) -> bool:
	for row in history:
		if not row is Dictionary: continue
		var age:=now-int(row.get("minute",now))
		if age>20: break
		if age<0: continue
		if row.get("source")=="PLAYER" and (closing(str(row.get("text",""))) or withdraw_previous(str(row.get("text","")))): return false
		if row.get("source")=="DIRECT" and (row.has("reply") or row.has("text")): return true
	return false
