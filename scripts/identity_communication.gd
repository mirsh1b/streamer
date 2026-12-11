extends RefCounted

# Private, account-scoped samples of actual delivered text. No hidden traits,
# author identification, message fabrication or sanctions. Keep only features.
const Suspicion=preload("res://scripts/identity_account_suspicion.gd")
const Session=preload("res://scripts/identity_match_session.gd")
const FIELD:="identity_communication_v1"
const STAMP:="_identity_comm_pair"
const MAX_SUBJECTS:=16
const MAX_SAMPLES:=24
const EXCLUDED:=["PLAY","FRIEND","INSULT","APOLOGY"]
static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}
static func _int(v: Variant) -> int:
	if not (v is int or v is float) or not is_finite(float(v)) or float(v)<0.0 or float(v)>9007199254740991.0 or floor(float(v))!=float(v): return -1
	return int(v)

# The caller supplies the actual selected FACEIT profiles, not LINK aliases
# or a public-profile guess. Only identity keys travel with the DM.
static func pair(c: Dictionary, human: Dictionary, contact: Dictionary) -> Dictionary:
	var a:=Session.capture(c,human)
	var b:=Session.capture(c,contact)
	if a.get("operator_id")!="you" or b.is_empty() or b.get("operator_id")=="you" or a.get("account_uid")==b.get("account_uid"): return {}
	var p: Dictionary={"human":a.get("account_uid"),"contact":b.get("account_uid"),"recipient":b.get("operator_id")}
	return p if valid_pair(p) else {}

static func valid_pair(p: Variant) -> bool:
	return p is Dictionary and p.size()==3 and Suspicion._valid(p.get("human")) and Suspicion._valid(p.get("contact")) and Suspicion._valid(p.get("recipient")) and p["human"]!=p["contact"] and p["recipient"].begins_with("npc_") and not p["recipient"].begins_with("npc_alt_")

static func _features(raw: Variant) -> Dictionary:
	if not raw is String or raw.length()>300: return {}
	var value: String=raw.strip_edges().replace("\n"," ").replace("\t"," ")
	var words:=0
	var letters:=0
	var latin:=0
	var cyrillic:=0
	var punctuation:=0
	var in_word:=false
	for i in range(value.length()):
		var ch:=value.unicode_at(i)
		var is_latin: bool=(ch>=65 and ch<=90) or (ch>=97 and ch<=122)
		var is_cyrillic: bool=ch>=1024 and ch<=1279
		if is_latin or is_cyrillic:
			letters+=1
			if is_latin: latin+=1
			else: cyrillic+=1
			if not in_word: words+=1
			in_word=true
		else:
			in_word=false
			if value[i] in [".",",","!","?",";",":"]: punctuation+=1
	if words<6 or letters<20 or maxi(latin,cyrillic)*5<letters*4: return {}
	var language: String="ru" if cyrillic>latin else "en"
	return {language:[float(words),float(letters)/float(words),float(punctuation)/float(words)]}

static func _vector(v: Variant) -> bool:
	if not v is Array or v.size()!=3: return false
	for x in v:
		if not (x is int or x is float) or not is_finite(float(x)) or float(x)<0.0 or float(x)>300.0: return false
	return float(v[0])>=6.0 and float(v[1])>=1.0

static func _sample(raw: Variant) -> bool:
	if not raw is Dictionary or not Suspicion._valid(raw.get("event")) or not Suspicion._day(raw.get("day")) or not Suspicion._valid(raw.get("topic")): return false
	var f: Variant=raw.get("features")
	if not f is Dictionary or f.is_empty() or f.size()>2: return false
	for lang in f:
		if not lang in ["ru","en"] or not _vector(f[lang]): return false
	return true

# Compare with three distinct earlier days in the same topic and language.
# Both languages of a generated bilingual reply must agree when comparable.
# A noisy or small sample is unknown, not supporting evidence.
static func _compare(rows: Array, current: Dictionary) -> int:
	var verdicts: Array=[]
	for lang in current["features"]:
		var prior: Array=[]
		var seen_days: Dictionary={}
		for i in range(rows.size()-1,-1,-1):
			var old: Dictionary=rows[i]
			if int(old["day"])>=int(current["day"]) or old["topic"]!=current["topic"] or not old["features"].has(lang) or seen_days.has(old["day"]): continue
			seen_days[old["day"]]=true
			prior.append(old["features"][lang])
			if prior.size()==3: break
		if prior.size()!=3: continue
		var distances:=0
		var normal:=0
		var reliable:=true
		var now: Array=current["features"][lang]
		for dimension in range(3):
			var values: Array=[float(prior[0][dimension]),float(prior[1][dimension]),float(prior[2][dimension])]
			values.sort()
			var middle: float=values[1]
			var spread: float=values[2]-values[0]
			var delta:=absf(float(now[dimension])-middle)
			var stable: float=maxf(3.0,middle*0.4) if dimension==0 else (1.0 if dimension==1 else 0.18)
			var changed: float=maxf(5.0,middle*0.7) if dimension==0 else (1.5 if dimension==1 else 0.30)
			var usual: float=maxf(2.0,middle*0.2) if dimension==0 else (0.6 if dimension==1 else 0.10)
			if spread>stable: reliable=false
			if delta>=changed: distances+=1
			elif delta<=usual: normal+=1
		if reliable:
			verdicts.append(1 if distances>=2 else (0 if normal==3 else -1))
	if verdicts.is_empty(): return -1
	if verdicts.all(func(x): return x==1): return 1
	if verdicts.all(func(x): return x==0): return 0
	return -1

static func _remember(c: Dictionary,observer: String,uid: String,event: String,day: int,topic: String,features: Dictionary) -> bool:
	if c.is_read_only() or not Suspicion._valid(observer) or not Suspicion._valid(uid) or topic in EXCLUDED: return false
	var item: Dictionary={"event":event,"day":day,"topic":topic,"features":features}
	if not _sample(item): return false
	var root: Variant=c.get(FIELD,{})
	if not root is Dictionary or root.is_read_only(): return false
	var local: Variant=root.get(observer,{})
	if not local is Dictionary or local.is_read_only(): return false
	var old: Variant=local.get(uid,[])
	if not old is Array: return false
	var rows: Array=[]
	for raw in old:
		if not _sample(raw): return false
		if raw["event"]==event: return false
		if int(raw["day"])>day: return false
		if day-int(raw["day"])<=Suspicion.WINDOW:
			# One sample per topic/day per account. No chat-spam evidence.
			if int(raw["day"])==day and raw["topic"]==topic: return false
			rows.append(raw)
	rows.sort_custom(func(a,b): return int(a["day"])<int(b["day"]) if a["day"]!=b["day"] else str(a["event"])<str(b["event"]))
	var verdict:=_compare(rows,item)
	rows.append(item)
	local[uid]=rows.slice(-MAX_SAMPLES)
	while local.size()>MAX_SUBJECTS:
		var oldest: String=""
		var at:=2147483647
		for key in local:
			if not key is String or key==uid: continue
			var last:=0
			if local[key] is Array:
				for raw in local[key]:
					if _sample(raw): last=maxi(last,int(raw["day"]))
			if oldest.is_empty() or last<at or (last==at and key<oldest):
				oldest=key
				at=last
		if oldest.is_empty(): break
		local.erase(oldest)
	root[observer]=local
	c[FIELD]=root
	if verdict>=0: Suspicion.observe(c,observer,uid,event,day,"COMMUNICATION",verdict==1)
	return true

# Only actual reciprocal, read ordinary messages with an authenticated
# account pair. Delayed responses must match the original frozen pair.
static func exchange(c: Dictionary,outgoing: Dictionary,incoming: Dictionary,current: Dictionary,player_read: bool,read_at: int=-1,recipient_observes: bool=true) -> bool:
	var frozen: Variant=outgoing.get(STAMP)
	if not valid_pair(frozen) or not valid_pair(current) or frozen!=current or not valid_pair(incoming.get(STAMP)) or incoming[STAMP]!=frozen: return false
	if not Suspicion._valid(outgoing.get("source")) or not Suspicion._valid(outgoing.get("delivery")) or not Suspicion._valid(incoming.get("source")) or not incoming.get("discussion_answer") is bool: return false
	if outgoing["source"]!="PLAYER" or outgoing["delivery"]!="READ" or incoming["source"]!="DIRECT" or not incoming["discussion_answer"]: return false
	if outgoing.has("action") or incoming.has("action") or bool(outgoing.get("recall",false)) or bool(incoming.get("recall",false)): return false
	if not Suspicion._valid(outgoing.get("id")) or not Suspicion._valid(incoming.get("id")) or incoming["id"]!=outgoing["id"]: return false
	var contact_id: String=outgoing["id"]
	var operator: String=Session._alias_operator(contact_id) if contact_id.begins_with("npc_alt_") else contact_id
	if operator!=frozen["recipient"]: return false
	var topic: Variant=outgoing.get("topic")
	if not Suspicion._valid(topic) or topic in EXCLUDED or not Suspicion._valid(incoming.get("topic")) or incoming["topic"]!=topic: return false
	var serial:=_int(outgoing.get("serial"))
	var response:=_int(incoming.get("serial"))
	var sent:=_int(outgoing.get("minute"))
	var at:=_int(incoming.get("minute"))
	if serial<1 or response<=serial or _int(incoming.get("reply_to_serial"))!=serial or sent<0 or at<sent or at-sent>2880: return false
	if player_read and read_at>=0 and (read_at<at or read_at-at>Suspicion.WINDOW*1440): return false
	var day:=floori(float(at)/1440.0)+1
	var read_day:=floori(float(read_at)/1440.0)+1 if read_at>=0 else day
	var event: String="dm:"+JSON.stringify([frozen["human"],frozen["contact"],serial,response,sent,at]).sha256_text()
	var reply: Variant=incoming.get("reply")
	if not reply is Dictionary: return false
	var human_features:=_features(outgoing.get("text"))
	var npc_features:=_features(reply.get("ru"))
	npc_features.merge(_features(reply.get("en")))
	var changed:=false
	if recipient_observes and not human_features.is_empty():
		changed=_remember(c,frozen["recipient"],frozen["human"],event,day,topic,human_features)
	if player_read and not npc_features.is_empty():
		changed=_remember(c,"you",frozen["contact"],event,read_day,topic,npc_features) or changed
	return changed

# Called when the actual conversation is opened, not when a delayed message
# is merely queued. Stamp on the response was assigned at real delivery.
# Read the selected inventory without normalizing or switching accounts.
static func active_uid(c: Dictionary) -> String:
	var accounts:=_dict(c.get("faceit_accounts"))
	var signed: Variant=accounts.get("signed_in",true)
	if not signed is bool or not signed: return ""
	var slot: Variant=accounts.get("active")
	if not Suspicion._valid(slot): return ""
	var record:=_dict(_dict(accounts.get("own")).get(slot))
	if record.is_empty(): return ""
	var uid: Variant=record.get("account_uid","faceit_you_"+str(slot))
	return uid if Suspicion._valid(uid) else ""

# Thread/feed mirrors may differ in read-receipt metadata. Compare only
# actual message identity, delivery and content; conflicting copies are not
# usable evidence, even if one of them was the visible UI row.
static func _message_identity(row: Dictionary) -> Dictionary:
	return {
		"id":row.get("id"),"source":row.get("source"),"serial":_int(row.get("serial")),
		"minute":_int(row.get("minute")),"reply_to_serial":_int(row.get("reply_to_serial")),
		"topic":row.get("topic"),"delivery":row.get("delivery"),"text":row.get("text"),
		"reply":row.get("reply"),"discussion_answer":row.get("discussion_answer",false),
		"recall":row.get("recall",false),"action":row.has("action"),STAMP:row.get(STAMP)
	}

# The production caller supplies the exact visible incoming serials and both
# raw thread/feed mirrors. Null means the supplied rows were already selected
# by an explicit reader (fixture/other trusted caller), not a public profile.
static func read_thread(c: Dictionary,rows: Array,visible_serials: Variant=null,now: int=-1) -> void:
	var reader_uid:=active_uid(c)
	if reader_uid.is_empty() or now<0 or (visible_serials!=null and not visible_serials is Array): return
	var messages: Dictionary={}
	var conflicts: Dictionary={}
	for raw in rows:
		if not raw is Dictionary: continue
		var serial:=_int(raw.get("serial"))
		if serial<1: continue
		if messages.has(serial):
			if _message_identity(messages[serial])!=_message_identity(raw): conflicts[serial]=true
		else: messages[serial]=raw
	var ids:=messages.keys()
	ids.sort()
	for serial in ids:
		if conflicts.has(serial) or (visible_serials!=null and not serial in visible_serials): continue
		var raw: Dictionary=messages[serial]
		if not Suspicion._valid(raw.get("source")) or raw["source"]!="DIRECT": continue
		var p: Variant=raw.get(STAMP)
		if not valid_pair(p) or p["human"]!=reader_uid: continue
		var question:=_int(raw.get("reply_to_serial"))
		if conflicts.has(question) or not messages.has(question): continue
		exchange(c,messages[question],raw,p,true,now,false)
