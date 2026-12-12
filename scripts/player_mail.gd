extends RefCounted
const Accounts = preload("res://scripts/faceit_accounts.gd")

# Persistent mail is a presentation of real career events, never an independent offer generator.
const LIMIT := 180

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("player_mail",{}) if c.get("player_mail",{}) is Dictionary else {}
	if not s.get("messages") is Array: s["messages"]=[]
	if not s.get("seen") is Dictionary: s["seen"]={}
	if not s.get("serial") is int and not s.get("serial") is float: s["serial"]=0
	# Normalize old saves once: valid unique IDs, serial above every existing
	# letter, and safe terms. Never discard a valid letter or reset read flags.
	if int(s.get("schema_version",0))!=2:
		var serial := maxi(0,int(s["serial"]))
		for m in s["messages"]:
			if m is Dictionary: serial=maxi(serial,int(m.get("id",0)))
		var ids := {}
		var valid: Array=[]
		for m in s["messages"]:
			if not m is Dictionary: continue
			var id := int(m.get("id",0))
			if id<=0 or ids.has(id):
				serial+=1
				id=serial
			m["id"]=id
			ids[id]=true
			if not m.get("terms") is Dictionary: m["terms"]={}
			if not m.has("day"): m["day"]=int(c.get("day",1))
			if not m.has("subject"): m["subject"]="CAREER_UPDATE"
			if not m.has("kind"): m["kind"]="INFO"
			valid.append(m)
		s["messages"]=valid
		s["serial"]=serial
		s["schema_version"]=2
	c["player_mail"]=s
	return s

# Keep actionable offers even when routine notices fill the mailbox.
# Expired/closed letters and archived notices are safe to remove first.
static func requires_open(m: Dictionary) -> bool:
	return str(m.get("subject",""))=="DM_ELITE_DROP" and not bool(m.get("read",false))

static func _trim(c: Dictionary,s: Dictionary) -> void:
	while s["messages"].size()>LIMIT:
		var remove_index := -1
		# Prefer already read/archived notices before any unread routine mail.
		for pass_index in range(2):
			for i in range(s["messages"].size()-1,-1,-1):
				var letter = s["messages"][i]
				if not letter is Dictionary:
					remove_index=i
					break
				if requires_open(letter) or not opportunity(c,letter).is_empty(): continue
				if pass_index==0 and not bool(letter.get("read",false)) and not bool(letter.get("archived",false)): continue
				remove_index=i
				break
			if remove_index>=0: break
		if remove_index<0:
			# Never silently discard a real offer; the career model bounds
			# the number of simultaneous offers independently of the inbox.
			break
		s["messages"].remove_at(remove_index)

static func send(c: Dictionary,key: String,kind: String,sender: String,subject: String,detail: String = "",tag: String = "",expires: int = 0,day: int = -1,terms: Dictionary = {}) -> void:
	var s := state(c)
	if s["seen"].has(key): return
	s["seen"][key]=int(c.get("day",1))
	s["serial"]=int(s["serial"])+1
	var m := {"id":int(s["serial"]),"kind":kind,"sender":sender,"subject":subject,"detail":detail,"tag":tag,"expires":expires,"day":int(c.get("day",1)) if day<0 else day,"read":false,"terms":terms.duplicate(true),"archived":false,"status":""}
	s["messages"].push_front(m)
	_trim(c,s)
	# Keep deduplication longer than an offer can be valid, without growing saves forever.
	if s["seen"].size()>LIMIT*4:
		var cutoff := int(c.get("day",1))-120
		for k in s["seen"].keys():
			if int(s["seen"][k])<cutoff: s["seen"].erase(k)
		while s["seen"].size()>LIMIT*4: s["seen"].erase(s["seen"].keys()[0])

static func opportunity_key(kind: String,tag: String,expires: int) -> String:
	return "%s:%s:%d" % [kind,tag,expires]

static func sync(c: Dictionary) -> void:
	var s := state(c)
	var p: Dictionary = c.get("pro_career",{}) if c.get("pro_career",{}) is Dictionary else {}
	var day := int(c.get("day",1))
	if not bool(s.get("introduced",false)):
		s["introduced"]=true
		send(c,"welcome","INFO","From FACEIT to Legend","WELCOME_MAIL")
		# Existing saves keep their current invitations; past log entries are imported once.
		var old: Array = p.get("events",[]).duplicate()
		old.reverse()
		for event in old:
			var line := str(event)
			if not line.contains("invitation from") and not line.contains("contract offer from"):
				var parts := line.split("  ·  ",true,1)
				var event_day := int(parts[0].trim_prefix("DAY ")) if parts.size()==2 else day
				send(c,"legacy:"+line,"CAREER","Career office","CAREER_UPDATE",line,"",0,maxi(1,event_day))
	for spec in [["TRIAL","invitations","TRIAL_INVITE"],["OFFER","offers","CONTRACT_OFFER"]]:
		var kind: String = spec[0]
		for entry in p.get(spec[1],[]):
			if not entry is Dictionary: continue
			var tag := str(entry.get("tag",""))
			var expires := int(entry.get("expires",0))
			if tag.is_empty() or expires<=day: continue
			var key := opportunity_key(kind,tag,expires)
			# Older builds could evict an active letter but retain its seen key.
			# Restore the missing letter once, without duplicating valid ones.
			var found := false
			for m in s["messages"]:
				if m is Dictionary and str(m.get("kind",""))==kind and str(m.get("tag",""))==tag and int(m.get("expires",0))==expires and str(m.get("status","")).is_empty():
					found = true
					break
			if found:
				# The bounded seen index may already have evicted this key.
				# The existing actionable letter is authoritative.
				s["seen"][key] = day
			else:
				s["seen"].erase(key)
				send(c,key,kind,tag,str(spec[2]),"",tag,expires,-1,entry)
			if expires-day==1:
				send(c,"reminder:"+key,"INFO",tag,"EXPIRY_REMINDER","",tag,expires)
	# Restore only outstanding real relationship events from older saves;
	# never create a new opportunity simply to populate an empty inbox.
	var raw_social = Accounts.primary(c,"faceit_social",{})
	var social: Dictionary = raw_social if raw_social is Dictionary else {}
	var requests: Dictionary = social.get("friend_requests",{}) if social.get("friend_requests",{}) is Dictionary else {}
	for target in requests:
		var request = requests[target]
		if not request is Dictionary or request.get("status","")!="INCOMING": continue
		var network_key := str(request.get("network_key",""))
		var expires := int(request.get("due",0))
		if network_key.is_empty() or expires<=day: continue
		var guest := Accounts.owner(c,str(target))
		_restore_network(c,network_key,"INTRO",str(guest.get("name",target)),"NETWORK_INTRO",str(target),expires,request)
	var network: Dictionary = c.get("career_network",{}) if c.get("career_network",{}) is Dictionary else {}
	var mix: Dictionary = network.get("mix",{}) if network.get("mix",{}) is Dictionary else {}
	var mix_key := str(mix.get("key",""))
	var mix_expires := int(mix.get("expires",0))
	if mix.get("status","")=="PENDING" and not mix_key.is_empty() and mix_expires>day:
		var host := Accounts.owner(c,str(mix.get("sponsor","")))
		_restore_network(c,mix_key,"MIX",str(host.get("name",mix.get("sponsor","FACEIT"))),"NETWORK_MIX",mix_key,mix_expires,mix)
	# Reconcile status with authoritative career state, including choices made in Transfers.
	for m in s["messages"]:
		if not m is Dictionary or str(m.get("kind","")) not in ["TRIAL","OFFER","INTRO","MIX"] or not str(m.get("status","")).is_empty(): continue
		var active := opportunity(c,m)
		if not active.is_empty():
			if m.get("terms",{})!=active: m["terms"]=active.duplicate(true)
			m["archived"]=false
			continue
		var resolved := network_status(c,m)
		if not resolved.is_empty(): m["status"]=resolved
		elif int(m.get("expires",0))<=day: m["status"]="EXPIRED"
		else: m["status"]="CLOSED"

static func _restore_network(c: Dictionary,key: String,kind: String,sender: String,subject: String,tag: String,expires: int,terms: Dictionary) -> void:
	var s := state(c)
	for m in s["messages"]:
		if not m is Dictionary or m.get("kind","")!=kind or m.get("tag","")!=tag or int(m.get("expires",0))!=expires: continue
		if kind=="INTRO" and str(m.get("terms",{}).get("network_key",""))!=key: continue
		if str(m.get("status","")).is_empty():
			s["seen"][key]=int(c.get("day",1))
			return
	s["seen"].erase(key)
	send(c,key,kind,sender,subject,"",tag,expires,-1,terms)

# Career actions resolve the exact letter, regardless of which UI initiated
# them. Never mark a different offer from the same club as accepted.
static func resolve(c: Dictionary,kind: String,tag: String,expires: int,result: String) -> void:
	for m in state(c)["messages"]:
		if m is Dictionary and m.get("kind","")==kind and m.get("tag","")==tag and int(m.get("expires",0))==expires and str(m.get("status","")).is_empty():
			m["status"]=result

static func _network_entry(c: Dictionary,m: Dictionary) -> Dictionary:
	var terms: Dictionary = m.get("terms",{}) if m.get("terms",{}) is Dictionary else {}
	if m.get("kind","")=="INTRO":
		var raw_social = Accounts.primary(c,"faceit_social",{})
		var social: Dictionary = raw_social if raw_social is Dictionary else {}
		var requests: Dictionary = social.get("friend_requests",{}) if social.get("friend_requests",{}) is Dictionary else {}
		var request: Dictionary = requests.get(str(m.get("tag","")),{}) if requests.get(str(m.get("tag","")),{}) is Dictionary else {}
		if not terms.get("network_key","").is_empty() and request.get("network_key","") == terms["network_key"]:
			return request
	if m.get("kind","")=="MIX":
		var network: Dictionary = c.get("career_network",{}) if c.get("career_network",{}) is Dictionary else {}
		var invite: Dictionary = network.get("mix",{}) if network.get("mix",{}) is Dictionary else {}
		if not str(m.get("tag","")).is_empty() and invite.get("key","")==m["tag"]:
			return invite
	return {}

static func network_status(c: Dictionary,m: Dictionary) -> String:
	var entry := _network_entry(c,m)
	var status := str(entry.get("status",""))
	if status in ["ACCEPTED","DECLINED","EXPIRED"]:
		return status
	return ""

static func opportunity(c: Dictionary,m: Dictionary) -> Dictionary:
	if not str(m.get("status","")).is_empty(): return {}
	if str(m.get("kind","")) in ["INTRO","MIX"]:
		var entry := _network_entry(c,m)
		var pending := "INCOMING" if m["kind"]=="INTRO" else "PENDING"
		if entry.get("status","")==pending and int(m.get("expires",0))>int(c.get("day",1)):
			return entry
		return {}
	if str(m.get("kind","")) not in ["TRIAL","OFFER"]: return {}
	var p: Dictionary = c.get("pro_career",{}) if c.get("pro_career",{}) is Dictionary else {}
	var key := "invitations" if m["kind"]=="TRIAL" else "offers"
	for entry in p.get(key,[]):
		if entry is Dictionary and str(entry.get("tag",""))==str(m.get("tag","")) and int(entry.get("expires",0))==int(m.get("expires",-1)) and int(entry["expires"])>int(c.get("day",1)):
			return entry
	return {}

static func find(c: Dictionary,id: int) -> Dictionary:
	for m in state(c)["messages"]:
		if m is Dictionary and int(m.get("id",0))==id: return m
	return {}

static func unread(c: Dictionary) -> int:
	var count := 0
	for m in state(c)["messages"]:
		if m is Dictionary and not bool(m.get("read",false)) and not bool(m.get("archived",false)): count+=1
	return count

static func mark_read(c: Dictionary,m: Dictionary) -> bool:
	if m.is_empty() or bool(m.get("read",false)): return false
	m["read"]=true
	m["read_minute"]=(int(c.get("day",1))-1)*1440+clampi(int(c.get("calendar",{}).get("minute",0)),0,1439)
	return true

static func bulk_unread(c: Dictionary) -> int:
	var count:=0
	for m in state(c)["messages"]:
		if m is Dictionary and not bool(m.get("archived",false)) and not bool(m.get("read",false)) and not requires_open(m): count+=1
	return count

static func read_all(c: Dictionary) -> void:
	for m in state(c)["messages"]:
		if m is Dictionary and not bool(m.get("archived",false)) and not requires_open(m): mark_read(c,m)

static func note(c: Dictionary,message: String) -> void:
	if message.begins_with("Direct contract offer from") or message.begins_with("Trial invitation from") or message.begins_with("Amateur cup map"): return
	if not bool(state(c).get("introduced",false)): sync(c)
	var legacy_key := "legacy:DAY %d  ·  %s"%[int(c.get("day",1)),message]
	if state(c)["seen"].has(legacy_key): return
	send(c,"note:%d:%s"%[int(c.get("day",1)),message],"CAREER","Career office","CAREER_UPDATE",message)

static func dynamic_note(c: Dictionary,kind: String,detail: String) -> void:
	if kind not in ["TRANSFER APPROVED","TRANSFER REJECTED","TRANSFER REQUEST APPROVED","TRANSFER REQUEST REJECTED","BREAKTHROUGH","GOAL COMPLETED","GOAL MISSED","TRANSFER REQUEST EXPIRED","CAREER CRISIS"]: return
	send(c,"dynamic:%d:%s:%s"%[int(c.get("day",1)),kind,detail],"CAREER","Career office",kind,detail)
