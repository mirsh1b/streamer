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
	elif not reply is Dictionary or not reply.get("ru") is String or not reply.get("en") is String or reply["ru"].strip_edges().is_empty() or reply["en"].strip_edges().is_empty(): return {}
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

# The inbox owner has opened this private thread. Resolve only exact mirrored
# copies; validate the thread and its separate recent-feed index after JSON
# reload. Conflicting copies cannot manufacture a receipt or a name fact.
static func mark_receipts(c: Dictionary,reader: String,peer: String,incoming_rows: Array,outgoing_rows: Array,feed: Array,now: int) -> int:
	var received: Dictionary={}
	var conflicts: Dictionary={}
	for raw in incoming_rows:
		if not raw is Dictionary or raw.get("id")!=peer or raw.get("source")!="DIRECT": continue
		var key := _origin_key(raw)
		if key.is_empty(): continue
		if received.has(key) and received[key]!=raw: conflicts[key]=true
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
		var was_unread := false
		for row in copies:
			if row.get("delivery")!="READ": was_unread=true
			row["delivery"]="READ"
		if was_unread: changed+=1
		remember_read(c,reader,peer,received[key],copies[0],now)
	return changed
