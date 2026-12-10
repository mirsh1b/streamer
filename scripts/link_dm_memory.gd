extends RefCounted

# Account-local summaries of actual answered topics. Never infer a memory from
# a profile, a queued message, or a proposed party action.
const Chat = preload("res://scripts/npc_chat_personality.gd")
const MAX_CONTACTS := 96
const MAX_TOPICS := 6
const TTL := 90*1440
const OMIT := ["OTHER","HELLO","PLAY","FRIEND","INSULT","APOLOGY","PRAISE"]

static func wants_recall(raw: String) -> bool:
	var text := raw.to_lower().strip_edges()
	for pattern in ["напомни","что ты говорил","что ты советовал","что ты раньше говорил","remind me","what did you say","what did you recommend"]:
		if text.contains(pattern): return true
	return false

static func remember(s: Dictionary,id: String,topic: String,answer: Dictionary,stamp: int) -> void:
	if topic in OMIT or not Chat.Situations.TOPICS.has(topic) or answer.is_empty() or bool(answer.get("recall",false)): return
	if not s.get("link_topic_memory") is Dictionary: s["link_topic_memory"]={}
	var all: Dictionary=s["link_topic_memory"]
	if not all.has(id) and all.size()>=MAX_CONTACTS:
		var oldest := ""
		var at := stamp+1
		for key in all:
			if int(all[key].get("at",0))<at: oldest=str(key); at=int(all[key].get("at",0))
		if not oldest.is_empty(): all.erase(oldest)
	var contact: Dictionary=all.get(id,{"at":stamp,"topics":{}})
	var topics: Dictionary=contact["topics"]
	for key in topics.keys():
		if stamp-int(topics[key].get("at",0))>TTL: topics.erase(key)
	if not topics.has(topic) and topics.size()>=MAX_TOPICS:
		var oldest := ""
		var at := stamp+1
		for key in topics:
			if int(topics[key].get("at",0))<at: oldest=str(key); at=int(topics[key].get("at",0))
		if not oldest.is_empty(): topics.erase(oldest)
	topics[topic]={"ru":str(answer.get("ru","")).left(240),"en":str(answer.get("en","")).left(240),"at":stamp}
	contact["at"]=stamp
	all[id]=contact

static func recall(s: Dictionary,id: String,topic: String,history: Array,stamp: int) -> Dictionary:
	var saved: Dictionary=s.get("link_topic_memory",{}).get(id,{}).get("topics",{}).get(topic,{})
	if saved.is_empty() or stamp-int(saved.get("at",0))>TTL:
		saved={}
		# Existing saves have no summary until their first new response.
		for row in history:
			if row.get("source","")!="DIRECT" or row.get("topic","")!=topic or row.has("action") or not row.has("reply") or bool(row["reply"].get("recall",false)): continue
			if stamp-int(row.get("minute",0))>TTL: break
			saved=row["reply"]
			break
	if topic in OMIT or saved.is_empty() or str(saved.get("ru","")).is_empty() or str(saved.get("en","")).is_empty():
		return {"ru":"Не могу вспомнить конкретный ответ на эту тему. Спроси ещё раз, обсудим.","en":"I can't recall a specific answer on that topic. Ask again and we can discuss it.","recall":true}
	return {"ru":"В прошлый раз я ответил: «%s»"%str(saved["ru"]).left(240),"en":"Last time I said: “%s”"%str(saved["en"]).left(240),"recall":true}
