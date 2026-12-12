extends RefCounted

# A private LINK receipt is evidence only for the reader, never for the world.
# Work on the actual two stamped message copies, not current roster nicknames,
# account ownership, friendship, skills, or the presence of a queued message.
const Identity = preload("res://scripts/identity_link.gd")
const Knowledge = preload("res://scripts/identity_knowledge.gd")

static func _integer(value: Variant) -> int:
	if not (value is int or value is float): return -1
	if not is_finite(float(value)) or float(value)<0.0 or float(value)>9007199254740991.0 or floor(float(value))!=float(value): return -1
	return int(value)

# Local serials belong to different inboxes. The origin UID and serial
# identify the same message in both; the originating inbox must agree too.
static func paired(reader: String, peer: String, incoming: Dictionary, outgoing: Dictionary, now: int) -> Dictionary:
	var reader_uid := Identity.uid_for(reader)
	var peer_uid := Identity.uid_for(peer)
	if reader_uid.is_empty() or peer_uid.is_empty() or reader==peer or now<0: return {}
	if incoming.get("id")!=peer or outgoing.get("id")!=reader or incoming.get("source")!="DIRECT" or outgoing.get("source")!="PLAYER": return {}
	for key in ["author_link_uid","recipient_link_uid","author_name","recipient_name","origin_uid","text","reply","topic"]:
		if incoming.get(key)!=outgoing.get(key): return {}
	if incoming.get("author_link_uid")!=peer_uid or incoming.get("recipient_link_uid")!=reader_uid: return {}
	if not Identity.valid_name(incoming.get("author_name")) or not Identity.valid_name(incoming.get("recipient_name")): return {}
	var origin: Variant=incoming.get("origin_uid")
	var serial := _integer(incoming.get("origin_serial"))
	var incoming_serial := _integer(incoming.get("serial"))
	var outgoing_serial := _integer(outgoing.get("serial"))
	if origin not in [reader_uid,peer_uid] or serial<1 or serial!=_integer(outgoing.get("origin_serial")) or incoming_serial<1 or outgoing_serial<1: return {}
	if (origin==reader_uid and incoming_serial!=serial) or (origin==peer_uid and outgoing_serial!=serial): return {}
	var at := _integer(incoming.get("minute"))
	if at<0 or at>now or at!=_integer(outgoing.get("minute")): return {}
	var text: Variant=incoming.get("text")
	var reply: Variant=incoming.get("reply")
	if text is String and not text.strip_edges().is_empty():
		if reply!=null: return {}
	# The release is Russian-only. A missing legacy translation is not a
	# damaged receipt; both copies have already been compared above.
	elif not reply is Dictionary or not reply.get("ru") is String or reply["ru"].strip_edges().is_empty(): return {}
	var event := "link-dm:%s:%d"%[origin,serial]
	if not Knowledge.valid_text(event): return {}
	return {"event":event,"name":incoming["author_name"],"minute":at}

# Called only by the actual receipt/answer paths, after marking the sender's
# copy READ. Record one direct name observation per distinct name, not every
# message. Earlier names remain historical observations, not current aliases.
static func remember_read(c: Dictionary,reader: String,peer: String,incoming: Dictionary,outgoing: Dictionary,now: int) -> bool:
	if outgoing.get("delivery")!="READ": return false
	var fact := paired(reader,peer,incoming,outgoing,now)
	if fact.is_empty(): return false
	var evidence := Knowledge.evidence(c,reader,peer,"link_name")
	if evidence.has(fact["event"]):
		var old: Variant=evidence[fact["event"]]
		return old is Dictionary and old.get("value")==fact["name"] and old.get("source")=="direct"
	for old in evidence.values():
		if old is Dictionary and old.get("value")==fact["name"] and old.get("source")=="direct": return true
	return Knowledge.observe(c,reader,peer,"link_name",fact["name"],"direct",fact["event"],floori(float(now)/1440.0)+1)

static func _origin_key(row: Dictionary) -> String:
	var uid: Variant=row.get("origin_uid")
	var serial := _integer(row.get("origin_serial"))
	if not uid is String or uid.is_empty() or serial<1: return ""
	return "%s:%d"%[uid,serial]

# Compare immutable message identity, not mutable UI/read metadata. JSON
# reload may detach the two indexes and represent integers as floats.
static func _same_message(a: Dictionary,b: Dictionary) -> bool:
	for field in ["serial","origin_serial","minute"]:
		var value := _integer(a.get(field))
		if value<0 or value!=_integer(b.get(field)): return false
	for field in ["id","source","author_link_uid","recipient_link_uid","author_name","recipient_name","origin_uid","text","reply","topic"]:
		if a.get(field)!=b.get(field): return false
	return true

# The inbox owner has opened this private thread. Resolve only exact mirrored
# copies; validate the thread and its separate recent-feed index after JSON
# reload. Conflicting copies cannot manufacture a receipt or a name fact.
static func mark_receipts(c: Dictionary,reader: String,peer: String,incoming_rows: Array,outgoing_rows: Array,feed: Array,now: int,on_current_read: Callable=Callable()) -> int:
	var received: Dictionary={}
	var conflicts: Dictionary={}
	var serial_keys: Dictionary={}
	for raw in incoming_rows:
		if not raw is Dictionary or raw.get("id")!=peer or raw.get("source")!="DIRECT": continue
		var key := _origin_key(raw)
		if key.is_empty(): continue
		var serial := _integer(raw.get("serial"))
		if serial<1: continue
		if serial_keys.has(serial) and serial_keys[serial]!=key:
			conflicts[key]=true
			conflicts[serial_keys[serial]]=true
		else: serial_keys[serial]=key
		if received.has(key) and not _same_message(received[key],raw): conflicts[key]=true
		else: received[key]=raw
	var sent: Dictionary={}
	for ledger in [outgoing_rows,feed]:
		for raw in ledger:
			if not raw is Dictionary or raw.get("id")!=reader or raw.get("source")!="PLAYER": continue
			var key := _origin_key(raw)
			if not received.has(key) or conflicts.has(key): continue
			if paired(reader,peer,received[key],raw,now).is_empty():
				conflicts[key]=true
				continue
			if not sent.has(key): sent[key]=[]
			var copies: Array=sent[key]
			if not copies.is_empty() and _integer(copies[0].get("serial"))!=_integer(raw.get("serial")):
				conflicts[key]=true
				continue
			copies.append(raw)
	var changed := 0
	for key in sent:
		if conflicts.has(key): continue
		var copies: Array=sent[key]
		# Preserve an already established receipt timestamp across detached
		# indexes. Legacy READ without a timestamp stays unknown rather
		# than inventing the date of the original read on a later visit.
		var first_read := -1
		var previously_read := false
		var invalid := false
		var message_minute := _integer(copies[0].get("minute"))
		for row in copies:
			if row.is_read_only() or row.get("delivery") not in ["READ","UNREAD"]:
				invalid=true
				break
			if row.get("delivery")!="READ": continue
			previously_read=true
			if not row.has("read_minute"): continue
			var stamp := _integer(row.get("read_minute"))
			if stamp<message_minute or stamp>now or (first_read>=0 and first_read!=stamp):
				invalid=true
				break
			first_read=stamp
		if invalid: continue
		if not previously_read: first_read=now
		var repaired := false
		for row in copies:
			if row.get("delivery")!="READ":
				row["delivery"]="READ"
				repaired=true
			if first_read>=0:
				if _integer(row.get("read_minute"))!=first_read:
					row["read_minute"]=first_read
					repaired=true
			elif row.has("read_minute"):
				row.erase("read_minute")
				repaired=true
		if repaired: changed+=1
		remember_read(c,reader,peer,received[key],copies[0],first_read if first_read>=0 else now)
		# Side effects may only consume authenticated, current-day receipt events.
		# Old or undated READ rows cannot become new profile grants on reload.
		if first_read==now and on_current_read.is_valid():
			on_current_read.call(received[key],copies[0])
	return changed

# Read-only contact history, derived from the two actual mirrored ledgers.
# The same origin may appear in a thread and its recent feed after a save.
# Normalize numeric IDs and ignore conflicting copies instead of choosing one.
static func _indexed_messages(thread: Variant,feed: Variant,peer: String,now: int) -> Dictionary:
	var out: Dictionary={}
	var conflicts: Dictionary={}
	var serial_keys: Dictionary={}
	if not thread is Array or not feed is Array: return out
	for ledger in [thread,feed]:
		for raw in ledger:
			if not raw is Dictionary or raw.get("id")!=peer or raw.get("source") not in ["PLAYER","DIRECT"]: continue
			var key := _origin_key(raw)
			if key.is_empty(): continue
			var serial := _integer(raw.get("serial"))
			if serial<1: continue
			# One local serial cannot identify two different messages. Reject
			# both origins, even if each has a convincing remote mirror.
			if serial_keys.has(serial) and serial_keys[serial]!=key:
				conflicts[key]=true
				conflicts[serial_keys[serial]]=true
				out.erase(serial_keys[serial])
			else: serial_keys[serial]=key
			if conflicts.has(key):
				out.erase(key)
				continue
			var sent := _integer(raw.get("minute"))
			var invalid := sent<0 or sent>now
			if raw.get("source")=="PLAYER":
				if raw.get("delivery") not in ["READ","UNREAD"]: invalid=true
				if raw.has("read_minute"):
					var stamp := _integer(raw.get("read_minute"))
					if raw.get("delivery")!="READ" or stamp<sent or stamp>now: invalid=true
			if invalid:
				out.erase(key)
				conflicts[key]=true
				continue
			if out.has(key):
				var old: Dictionary=out[key]
				var same: bool = _same_message(old,raw) and old.get("delivery")==raw.get("delivery")
				if old.has("read_minute") and raw.has("read_minute") and _integer(old["read_minute"])!=_integer(raw["read_minute"]): same=false
				if not same:
					out.erase(key)
					conflicts[key]=true
				elif raw.has("read_minute") and not old.has("read_minute"):
					out[key]=raw
			else:
				out[key]=raw
	return out

# A receipt is not a friendship, and no contact list or hidden owner data
# is consulted. Counts cover retained, authenticated messages only.
static func exchange_summary(owner: String,peer: String,own: Dictionary,other: Dictionary,now: int) -> Dictionary:
	var result := {"sent_read":0,"received_read":0,"last_message_minute":-1,"reciprocal":false,"last_positive_sent":-1,"last_positive_received":-1}
	if owner==peer or own.get("owner_uid")!=Identity.uid_for(owner) or other.get("owner_uid")!=Identity.uid_for(peer): return result
	if Identity.uid_for(owner).is_empty() or Identity.uid_for(peer).is_empty(): return result
	var own_threads: Variant=own.get("dm_threads")
	var other_threads: Variant=other.get("dm_threads")
	if not own_threads is Dictionary or not other_threads is Dictionary: return result
	var a := _indexed_messages(own_threads.get(peer,[]),own.get("dialogue_feed",[]),peer,now)
	var b := _indexed_messages(other_threads.get(owner,[]),other.get("dialogue_feed",[]),owner,now)
	for key in a:
		if not b.has(key): continue
		var row: Dictionary=a[key]
		var mirror: Dictionary=b[key]
		var outgoing: bool=row.get("source")=="PLAYER"
		var sent: Dictionary=row if outgoing else mirror
		if sent.get("delivery")!="READ": continue
		var fact := paired(peer,owner,mirror,row,now) if outgoing else paired(owner,peer,row,mirror,now)
		if fact.is_empty(): continue
		var field := "sent_read" if outgoing else "received_read"
		result[field]=int(result[field])+1
		result["last_message_minute"]=maxi(int(result["last_message_minute"]),int(fact["minute"]))
		# Only actual, paired, read, ordinary exchanges can develop personal
		# trust. Competitive requests, insults and apologies are not rewards.
		if not row.has("action") and not mirror.has("action") and not bool(row.get("recall",false)) and not bool(mirror.get("recall",false)) and bool(row.get("discussion_answer",true)) and bool(mirror.get("discussion_answer",true)) and not str(row.get("topic","")) in ["INSULT","APOLOGY","PLAY","FRIEND"]:
			var positive_field := "last_positive_sent" if outgoing else "last_positive_received"
			result[positive_field]=maxi(int(result[positive_field]),int(fact["minute"]))
	result["reciprocal"]=int(result["sent_read"])>0 and int(result["received_read"])>0
	return result
