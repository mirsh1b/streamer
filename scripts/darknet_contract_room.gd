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

static func messages(row: Dictionary,executor: String,viewer: String) -> Array:
	if not participant(row,executor,viewer): return []
	var history: Variant=row.get(CHAT,[])
	if not history is Array: return []
	var result: Array=[]
	for raw in history:
		if not raw is Dictionary: continue
		var author := str(raw.get("author",""))
		var body: Variant=raw.get("text")
		if not participant(row,executor,author) or not body is String: continue
		var day: Variant=raw.get("day")
		var minute: Variant=raw.get("minute")
		if not (day is int or day is float) or not (minute is int or minute is float): continue
		if int(day)<1 or int(minute)<0 or int(minute)>=1440: continue
		result.append({"mine":author==viewer,"day":int(day),"minute":int(minute),"text":str(body).left(300)})
	return result

# Same API for either participant. Never infer that a message was read or
# fabricate a reply. Active record is copied into the existing close archive.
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
