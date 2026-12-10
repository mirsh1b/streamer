extends RefCounted

# Bounded, persisted group discussions. A message is a response to an actual
# written prompt, never a request to join a party or an invented match result.
const Chat = preload("res://scripts/npc_chat_personality.gd")
const Situations = preload("res://scripts/npc_dialogue_situations.gd")
const Policy = preload("res://scripts/social_message_policy.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Living = preload("res://scripts/link_living_groups.gd")
const Pacing = preload("res://scripts/link_chat_pacing.gd")
const TOPICS := ["HELLO","TRAIN","GOALS","ROLE","AWP","AIM","UTILITY","MOVEMENT","MAP","DEMO","IGL","ECONOMY","CLUTCH","TILT","REST","TEAM","COMMUNICATION","ENTRY","SUPPORT","LURK","EQUIPMENT"]
const DISCUSSION_TOPICS := ["TRAIN","ROLE","AWP","AIM","UTILITY","MOVEMENT","MAP","DEMO","IGL","ECONOMY","CLUTCH","TILT","REST","TEAM","COMMUNICATION","ENTRY","SUPPORT","LURK","EQUIPMENT"]
const MAX_PENDING := 24
const TTL := 720

# Legacy channels used no message sequence. Allocate old rows below the
# existing sequence range; preserve ordering, read markers and quote targets.
static func migrate(s: Dictionary) -> void:
	if bool(s.get("discussion_schema_v1",false)): return
	var missing := 0
	var highest := int(s.get("message_seq",0))
	var keys: Array=s["history"].keys()
	keys.sort()
	for key in keys:
		for msg in s["history"][key]:
			var seq := int(msg.get("seq",0))
			if seq<=0: missing+=1
			else: highest=maxi(highest,seq)
	if missing>0:
		var next := 0
		for key in keys:
			for msg in s["history"][key]:
				var seq := int(msg.get("seq",0))
				if seq<=0:
					next+=1
					msg["seq"]=next
				else: msg["seq"]=seq+missing
				if int(msg.get("reply_to",{}).get("seq",0))>0: msg["reply_to"]["seq"]=int(msg["reply_to"]["seq"])+missing
		for key in s["read"]:
			if int(s["read"][key])>0: s["read"][key]=int(s["read"][key])+missing
		for group in s["groups"].values():
			if group.has("joined_seq"): group["joined_seq"]=int(group["joined_seq"])+missing
	s["message_seq"]=highest+missing
	s["discussion_schema_v1"]=true

static func schedule(s: Dictionary,key: String,entry: Dictionary) -> void:
	var group: Dictionary=s["groups"].get(key,{})
	if group.get("members",[]).is_empty(): return
	var topic := Chat.topic(str(entry.get("text","")))
	if topic not in TOPICS: return
	var pending: Dictionary=s["pending_replies"]
	# One unresolved prompt per room; flooding cannot create extra responses.
	var stamp := int(entry["at"])
	if pending.has(key) and stamp<int(pending[key].get("expires",0)): return
	if pending.size()>=MAX_PENDING and not pending.has(key): return
	var seq := int(entry["seq"])
	var target := ""
	var quote: Dictionary=entry.get("reply_to",{})
	if not quote.is_empty():
		for row in s["history"].get(key,[]):
			if int(row.get("seq",0))==int(quote.get("seq",-1)) and row.get("id","") in group["members"]:
				target=str(row["id"])
				break
	pending[key]={"source":seq,"topic":topic,"target":target,"due":stamp+15+posmod((key+str(seq)+"/due").hash(),46),"expires":stamp+TTL,"turn":0,"authors":[]}

static func _unique(answer: Dictionary, history: Array) -> bool:
	var checked := 0
	for i in range(history.size()-1,-1,-1):
		var old: Dictionary=history[i]
		if old.get("kind","")!="NPC": continue
		if Policy.recently_replied([{"source":"DIRECT","reply":old}],answer): return false
		checked+=1
		if checked>=12: break
	return true

static func choose(c: Dictionary,key: String,group: Dictionary,job: Dictionary,source: Dictionary,history: Array,stamp: int,status_for: Callable) -> Dictionary:
	if not status_for.is_valid(): return {}
	var social: Dictionary=Accounts.value(c,"main","faceit_social",{})
	var candidates: Array=[]
	var target := str(job.get("target",""))
	for raw in group.get("members",[]):
		var id := str(raw)
		if id in job.get("authors",[]) or id in social.get("blocked",[]) or id in social.get("muted",[]): continue
		if int(job.get("turn",0))==0 and not target.is_empty() and id!=target: continue
		var p := Accounts.owner(c,id)
		if not Living.eligible(p) or not Pacing.allowed(c,key,id,stamp): continue
		var bond: Dictionary=social.get("bonds",{}).get(id,{})
		if int(bond.get("tension",0))>=55 or int(bond.get("trust",40))<25: continue
		var status := str(status_for.call(id))
		if status not in ["ONLINE","PARTY","QUEUED FOR FACEIT"]: continue
		var traits := Chat.traits(id)
		var score := float(traits["sociability"])+float(bond.get("trust",40))*0.5+float(posmod((key+id+str(source["seq"])).hash(),25))
		candidates.append({"id":id,"name":str(p.get("name",id)),"traits":traits,"status":status,"score":score,"bond":bond})
	candidates.sort_custom(func(a,b): return float(a["score"])>float(b["score"]) if a["score"]!=b["score"] else str(a["id"])<str(b["id"]))
	for candidate in candidates:
		var id := str(candidate["id"])
		var traits: Dictionary=candidate["traits"]
		var topic := str(job["topic"])
		for attempt in range(16):
			var seed := (key+id+str(source["seq"])+str(attempt)).hash()
			var answer := Situations.compose(topic,str(candidate["status"]),"",str(traits["style"]),seed,float(candidate["bond"].get("trust",40)),id in social.get("friends",[]))
			if not _unique(answer,history): continue
			var quoted := source
			if int(job.get("turn",0))>0:
				for old in history:
					if int(old.get("seq",0))==int(job.get("last_reply",0)): quoted=old; break
				# The second speaker contributes another angle on the same
				# question, without pretending to have agreed or made a plan.
				if quoted==source: return {}
			answer.merge({"id":id,"name":candidate["name"],"at":stamp,"kind":"NPC","event":"DISCUSSION","topic":topic,"discussion_source":int(source["seq"]),"reply_to":{"seq":int(quoted["seq"]),"name":str(quoted.get("name","")),"ru":str(quoted.get("text",quoted.get("ru",""))).left(160),"en":str(quoted.get("text",quoted.get("en",""))).left(160)}})
			return answer
	return {}

static func continue_thread(job: Dictionary,reply: Dictionary,stamp: int) -> bool:
	if int(job.get("turn",0))!=0 or str(job.get("topic","")) not in DISCUSSION_TOPICS or not str(job.get("target","")).is_empty(): return false
	if posmod((str(job["source"])+str(reply["id"])+"/second-voice").hash(),100)>=25: return false
	job["authors"].append(reply["id"])
	job["turn"]=1
	job["last_reply"]=int(reply["seq"])
	job["due"]=stamp+Pacing.ROOM_GAP
	return int(job["due"])<int(job["expires"])
