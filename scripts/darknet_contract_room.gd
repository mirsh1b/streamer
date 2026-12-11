extends RefCounted

# Contract-local communication in the fictional game. No public LINK account,
# real nickname, loan slot or credentials enter this projection.
const CHAT := "private_contract_messages"
const LIMIT := 200

static func participant(row: Dictionary,executor: String,viewer: String) -> bool:
	var client := str(row.get("client",""))
	return not client.is_empty() and not executor.is_empty() and client!=executor and (viewer==client or viewer==executor)

static func key(row: Dictionary,executor: String) -> String:
	var id := str(row.get("id",""))
	var client := str(row.get("client",""))
	var accepted := int(row.get("accepted",0))
	if id.is_empty() or client.is_empty() or executor.is_empty() or accepted<=0: return ""
	return JSON.stringify([id,client,executor,accepted]).sha256_text()

static func active(c: Dictionary,token: String,viewer: String) -> Dictionary:
	if token.is_empty(): return {}
	var s: Variant=c.get("darknet_service",{})
	if not s is Dictionary: return {}
	var own: Variant=s.get("active",{})
	var found: Dictionary={}
	if own is Dictionary and participant(own,"you",viewer) and key(own,"you")==token:
		found={"row":own,"executor":"you"}
	var npc: Variant=s.get("npc_active",{})
	if npc is Dictionary:
		for id in npc:
			var row: Variant=npc[id]
			if not row is Dictionary or row.get("executor")!=id or not participant(row,str(id),viewer): continue
			if key(row,str(id))!=token: continue
			if not found.is_empty(): return {}
			found={"row":row,"executor":str(id)}
	return found

static func messages(row: Dictionary,executor: String,viewer: String,language: String="ru") -> Array:
	if not participant(row,executor,viewer): return []
	var history: Variant=row.get(CHAT,[])
	if not history is Array: return []
	var result: Array=[]
	for index in range(history.size()):
		var raw: Variant=history[index]
		if not raw is Dictionary: continue
		var author := str(raw.get("author",""))
		var body: Variant=raw.get("text")
		if not participant(row,executor,author) or not body is String: continue
		var day: Variant=raw.get("day")
		var minute: Variant=raw.get("minute")
		if not (day is int or day is float) or not (minute is int or minute is float): continue
		if int(day)<1 or int(minute)<0 or int(minute)>=1440: continue
		var localized: Variant=raw.get("reply",{})
		var content:=str(localized.get(language,body)) if localized is Dictionary else str(body)
		var entry:={"mine":author==viewer,"day":int(day),"minute":int(minute),"text":content.left(300),"read":bool(raw.get("read",false)),"read_minute":raw.get("read_minute"),"index":index}
		var reference: Variant=raw.get("reply_to_index",-1)
		if (reference is int or reference is float) and is_finite(float(reference)) and floor(float(reference))==float(reference) and int(reference)>=0 and int(reference)<index:
			var original: Variant=history[int(reference)]
			if original is Dictionary and original.get("author")!=author and participant(row,executor,str(original.get("author",""))) and original.get("text") is String:
				entry["quoted_text"]=str(original["text"]).left(120)
		result.append(entry)
	return result

# Same API for either participant. A read receipt is written only on an
# actual viewer action or a scheduled NPC processing event.
static func send(c: Dictionary,token: String,viewer: String,raw: String) -> bool:
	var body := raw.strip_edges()
	if body.is_empty() or body.length()>300: return false
	for i in range(body.length()):
		if body.unicode_at(i)<32 or body.unicode_at(i) in [127,0x2028,0x2029,0x202d,0x202e,0x2066,0x2067,0x2068,0x2069]: return false
	var entry := active(c,token,viewer)
	if entry.is_empty(): return false
	var row: Dictionary=entry["row"]
	var history: Variant=row.get(CHAT,[])
	if not history is Array or history.size()>=LIMIT: return false
	var day := int(c.get("day",1))
	var minute := clampi(int(c.get("calendar",{}).get("minute",0)),0,1439)
	# Suppress duplicate clicks in the same game minute, not later messages.
	if not history.is_empty():
		var last: Variant=history.back()
		if last is Dictionary and last.get("author")==viewer and last.get("text")==body and int(last.get("day",0))==day and int(last.get("minute",-1))==minute: return false
	history.append({"author":viewer,"text":body,"day":day,"minute":minute})
	row[CHAT]=history
	return true

static func _event(out: Array,day: Variant,code: String,detail: Dictionary={}) -> void:
	if not (day is int or day is float) or int(day)<=0: return
	out.append({"day":int(day),"code":code,"detail":detail,"sequence":out.size()})

# Only documented events. Deadlines are plans, not proof of completion.
# No private match IDs, dates of unrecorded actions or guessed probabilities.
static func timeline(row: Dictionary) -> Array:
	var events: Array=[]
	_event(events,row.get("created"),"POSTED")
	_event(events,row.get("accepted"),"ACCEPTED")
	var req: Variant=row.get("extension_request",{})
	if req is Dictionary:
		_event(events,req.get("day"),"EXTENSION_REQUEST")
		if req.get("status") in ["ACCEPTED","DECLINED"]:
			_event(events,req.get("resolved"),"EXTENSION_"+str(req["status"]))
	var recent: Variant=row.get("recent_results",row.get("recent",[]))
	if recent is Array:
		# Stored newest first; reverse to retain same-day match order.
		var ordered: Array=recent.duplicate()
		ordered.reverse()
		for raw in ordered:
			if not raw is Dictionary: continue
			var delta: Variant=raw.get("delta")
			var elo: Variant=raw.get("elo")
			if not (delta is int or delta is float) or not (elo is int or elo is float): continue
			_event(events,raw.get("day"),"MAP",{"delta":int(delta),"elo":int(elo)})
	_event(events,row.get("ready_day"),"READY")
	_event(events,row.get("closed"),"CLOSED",{"status":str(row.get("status",""))})
	events.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a["day"])<int(b["day"]) if a["day"]!=b["day"] else int(a["sequence"])<int(b["sequence"]))
	return events

static func history(c: Dictionary,viewer: String,peer: String="") -> Array:
	var s: Variant=c.get("darknet_service",{})
	var result: Array=[]
	if not s is Dictionary: return result
	var seen: Dictionary={}
	for source in ["history","npc_history"]:
		var records: Variant=s.get(source,[])
		if not records is Array: continue
		for row in records:
			if not row is Dictionary: continue
			var executor := "you" if source=="history" else str(row.get("executor",""))
			if not participant(row,executor,viewer): continue
			var other := executor if row.get("client")==viewer else str(row.get("client",""))
			if not peer.is_empty() and peer!=other: continue
			var token := key(row,executor)
			if not token.is_empty():
				if seen.has(token): continue
				seen[token]=true
			result.append({"row":row,"executor":executor,"peer":other})
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a["row"].get("closed",0))>int(b["row"].get("closed",0)))
	return result


static func unread(row: Dictionary,executor: String,viewer: String) -> int:
	var count:=0
	for entry in messages(row,executor,viewer):
		if not entry["mine"] and not entry["read"]: count+=1
	return count

static func mark_read(row: Dictionary,executor: String,viewer: String,indices: Array=[],now: int=-1) -> bool:
	if not participant(row,executor,viewer): return false
	var history: Variant=row.get(CHAT,[])
	if not history is Array: return false
	var changed:=false
	for index in range(history.size()):
		if not indices.is_empty() and not index in indices: continue
		var entry: Variant=history[index]
		if not entry is Dictionary: continue
		var author:=str(entry.get("author",""))
		if author==viewer or not participant(row,executor,author) or bool(entry.get("read",false)): continue
		var day:=int(entry.get("day",0))
		var minute:=int(entry.get("minute",-1))
		if day<1 or minute<0 or minute>=1440: continue
		if now>=0 and (day-1)*1440+minute>now: continue
		entry["read"]=true
		if now>=0: entry["read_minute"]=now
		changed=true
	return changed

static func _stamp(c: Dictionary) -> int:
	return (int(c.get("day",1))-1)*1440+clampi(int(c.get("calendar",{}).get("minute",0)),0,1439)

static func _contains(value: String,words: Array) -> bool:
	for word in words:
		if value.contains(str(word)): return true
	return false

# Localized replies describe the actual contract, never grant new terms or
# disclose an account, identity or unrecorded result.
static func _answer(row: Dictionary,executor: String,recipient: String,text: String) -> Dictionary:
	var question:=text.to_lower()
	var maps:=int(row.get("completed_maps",0))
	var due:=int(row.get("deadline",0))
	var request: Dictionary=row.get("extension_request",{})
	if _contains(question,["продлен","продлён","extension","extend","отсроч"]):
		if request.get("status")=="PENDING":
			return {"ru":"Запрос на продление уже ожидает решения в договоре.","en":"An extension request is already awaiting a decision in the contract."}
		return {"ru":"Новый срок нужно согласовать через карточку договора. Переписка условия не меняет.","en":"A new deadline must be agreed through the contract card. Chat does not change the terms."}
	if _contains(question,["срок","когда","deadline","when","дедлайн"]):
		return {"ru":"Действующий срок — день %d. Других сроков не обещаю."%due,"en":"The current deadline is day %d. I cannot promise another date."%due}
	if _contains(question,["оплат","деньг","цен","refund","payment","price","возврат"]):
		var escrow:=int(row.get("escrow",0))
		return {"ru":"В договоре зарезервировано $%d. Итоговый расчёт по правилам площадки."%escrow,"en":"The contract holds $%d in escrow. Final settlement follows the marketplace rules."%escrow}
	if _contains(question,["прогресс","матч","elo","эло","progress","maps","status","статус","как ид"]):
		var delta:=int(row.get("net_match_delta",0))
		return {"ru":"В журнале %d матчей, изменение ELO %+d. Цель %d."%[maps,delta,int(row.get("target",0))],"en":"The log has %d maps, Elo change %+d. Target %d."%[maps,delta,int(row.get("target",0))]}
	if recipient==executor:
		return {"ru":"Сообщение получил. По заказу ориентируюсь на условия договора.","en":"Message received. I am following the contract terms."}
	return {"ru":"Сообщение получил. Буду смотреть за ходом заказа.","en":"Message received. I will follow the order progress."}

# Only active contracts with actual unread participant messages are processed.
# Do not replay old messages on a new contract, consume global RNG or answer
# on behalf of the human. One response per channel per game hour.
static func _tick_row(c: Dictionary,row: Dictionary,executor: String,available: Callable) -> bool:
	var history: Variant=row.get(CHAT,[])
	var token:=key(row,executor)
	if not history is Array or history.is_empty() or token.is_empty(): return false
	var now:=_stamp(c)
	# At most one visit evaluation per contract per half hour, even on a
	# high-frequency planner tick. No backlog replay on load.
	var bucket:=floori(float(now)/30.0)
	if bucket<=int(row.get("private_chat_visit_bucket",-1)): return false
	row["private_chat_visit_bucket"]=bucket
	var attention=load("res://scripts/npc_chat_attention.gd")
	var dialogue=load("res://scripts/social_dialogue.gd")
	var changed:=false
	var last: Dictionary=row.get("private_chat_recipient_reply",{})
	for recipient in [str(row.get("client","")),executor]:
		if recipient=="you" or not participant(row,executor,recipient): continue
		var candidates: Array=[]
		var due_reply:=-1
		for index in range(history.size()-1,-1,-1):
			var raw: Variant=history[index]
			if not raw is Dictionary: continue
			var sender:=str(raw.get("author",""))
			if sender==recipient or not participant(row,executor,sender): continue
			var sent:=(int(raw.get("day",1))-1)*1440+int(raw.get("minute",0))
			if sent>now or now-sent>4320: continue
			if not bool(raw.get("read",false)): candidates.append(index)
			elif not bool(raw.get("automatic",false)) and raw.has("npc_reply_due") and not bool(raw.get("npc_replied",false)) and now>=int(raw["npc_reply_due"]) and due_reply<0:
				due_reply=index
		if candidates.is_empty() and due_reply<0: continue
		var raw_status: Variant=available.call(recipient)
		# Keep the existing callable contract compatible with old callers.
		var status:=("ONLINE" if raw_status else "UNAVAILABLE") if raw_status is bool else str(raw_status)
		var traits: Dictionary=dialogue.traits(recipient)
		if not attention.visit(recipient,token,status,now,traits,{},true): continue
		var budget:=int(attention.budget(status,traits))
		var read_indices: Array=[]
		for index in candidates:
			var raw: Dictionary=history[index]
			var sent:=(int(raw.get("day",1))-1)*1440+int(raw.get("minute",0))
			if not attention.mature(recipient,token,sent,now,index,status): continue
			read_indices.append(index)
			if not bool(raw.get("automatic",false)) and not attention.closing(str(raw.get("text",""))) and attention.asks(str(raw.get("text",""))):
				raw["npc_reply_due"]=now+int(attention.reply_delay(recipient,token,index,traits))
			if read_indices.size()>=budget: break
		if not read_indices.is_empty():
			changed=mark_read(row,executor,recipient,read_indices,now) or changed
		# A reply is a separate later action, never an immediate read receipt.
		# A brief mobile check does not write a contract response.
		if due_reply<0 or not status in attention.FREE or now-int(last.get(recipient,row.get("private_chat_last_reply",-10000)))<60: continue
		if history.size()>=LIMIT: continue
		var question: Dictionary=history[due_reply]
		var answer:=_answer(row,executor,recipient,str(question.get("text","")))
		if answer.is_empty(): continue
		history.append({"author":recipient,"text":answer["ru"],"reply":answer,"day":int(c.get("day",1)),"minute":posmod(now,1440),"automatic":true,"reply_to_index":due_reply})
		question["npc_replied"]=true
		last[recipient]=now
		row["private_chat_recipient_reply"]=last
		changed=true
	return changed

static func tick(c: Dictionary,available: Callable) -> bool:
	if not available.is_valid(): return false
	var s: Variant=c.get("darknet_service",{})
	if not s is Dictionary: return false
	var changed:=false
	var own: Variant=s.get("active",{})
	if own is Dictionary and not own.is_empty(): changed=_tick_row(c,own,"you",available) or changed
	var npc: Variant=s.get("npc_active",{})
	if npc is Dictionary:
		for id in npc:
			var row: Variant=npc[id]
			if row is Dictionary and row.get("executor")==id: changed=_tick_row(c,row,str(id),available) or changed
	return changed


# The active row can be copied into an archive while the old UI is still
# visible. Never write a receipt to an orphaned dictionary.
static func current_record(c: Dictionary,row: Dictionary,executor: String,viewer: String) -> bool:
	if not participant(row,executor,viewer): return false
	var token:=key(row,executor)
	if not token.is_empty():
		var live:=active(c,token,viewer)
		if not live.is_empty() and is_same(live.get("row"),row): return true
	for item in history(c,viewer):
		if item.get("executor")==executor and is_same(item.get("row"),row): return true
	return false
