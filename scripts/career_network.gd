extends RefCounted

# A recommendation is an introduction to an existing person, not a new NPC,
# a free contract or a bypass of the ordinary FACEIT queue.
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Parties = preload("res://scripts/npc_parties.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")
const Mail = preload("res://scripts/player_mail.gd")
const Schema = preload("res://scripts/save_schema.gd")
const SPONSOR_COOLDOWN := 30
const CLUB_COOLDOWN := 60

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("career_network",{}) if c.get("career_network",{}) is Dictionary else {}
	Schema.fill(s,{"last_day":0,"next_day":1,"sponsor_until":{},"club_until":{},"target_until":{},"mix":{},"introduced":0,"mix_invites":0,"mix_joined":0,"trial_referrals":0})
	c["career_network"] = s
	return s

static func valid_person(c: Dictionary,s: Dictionary,id: String) -> bool:
	if id.is_empty() or id=="you" or Accounts.owner_id(id)!=id or id in s.get("blocked",[]) or id in s.get("muted",[]) or Moderation.banned(c,id):
		return false
	var p := Accounts.owner(c,id)
	return not p.is_empty() and not p.has("retired_day") and not bool(p.get("retired",false)) and not c.get("npc_generations",{}).get("retired",{}).has(id)

static func sponsor_ready(c: Dictionary,s: Dictionary,id: String) -> bool:
	if not valid_person(c,s,id):
		return false
	var h := Dialogue.friendship(c,s,id)
	var b := Dialogue.bond(s,id)
	return bool(h["active"]) and int(h["level"])>=3 and int(b["trust"])>=65 and int(b["tension"])<25

static func contacts(c: Dictionary,s: Dictionary,sponsor: String) -> Array:
	var result: Array = []
	if not sponsor_ready(c,s,sponsor):
		return result
	var p := Accounts.owner(c,sponsor)
	var life: Dictionary = p.get("career_life",{})
	var candidates: Array = life.get("relations",{}).keys()
	for id in life.get("social_bonds",{}).keys():
		if not candidates.has(id):
			candidates.append(id)
	var tag := str(life.get("club",""))
	if not tag.is_empty():
		for entry in c.get("club_market",{}).get("clubs",{}).get(tag,{}).get("roster",[]):
			if entry is Dictionary and not candidates.has(str(entry.get("id",""))):
				candidates.append(str(entry["id"]))
	for raw in candidates:
		var id := str(raw)
		if id==sponsor or not valid_person(c,s,id):
			continue
		var other := Accounts.owner(c,id)
		if Parties.friends(p,other) and Parties.friends(other,p) and Parties.compatible(p,other) and Parties.compatible(other,p):
			result.append(id)
	result.sort()
	return result

static func referral_ready(report: Dictionary,exposure: int,skill: float,tier: int,professionalism: float) -> bool:
	if tier<0 or tier>2:
		return false
	# At most four scouting points of leeway, never waive experience,
	# basic skill, recent performances or professionalism.
	return (tier==0 or bool(report.get("hard_gates",false))) and exposure>=(8 if tier==0 else 10) and skill>=float([45,60,75][tier]) and int(report.get("samples",0))>=5 and float(report.get("score",0.0))>=float(report.get("minimum",100.0))-4.0 and float(report.get("factors",{}).get("FORM",0.0))>=61.75 and professionalism>=45.0

static func _remember(c: Dictionary,sponsor: String,kind: String,rng: RandomNumberGenerator) -> void:
	var s := state(c)
	var day := int(c.get("day",1))
	s["next_day"] = day+rng.randi_range(10,18)
	s["sponsor_until"][sponsor] = day+SPONSOR_COOLDOWN
	s[kind] = int(s[kind])+1
	for key in ["sponsor_until","target_until","club_until"]:
		for id in s[key].keys():
			if int(s[key][id])<=day:
				s[key].erase(id)

static func introduce(c: Dictionary,s: Dictionary,sponsor: String,target: String) -> bool:
	var n := state(c)
	var day := int(c.get("day",1))
	if Accounts.active_id(c)!="main" or not target in contacts(c,s,sponsor) or target in s["friends"] or s["friends"].size()>=Rules.FRIEND_LIMIT or day<int(n["target_until"].get(target,0)) or day<int(s["friend_cooldown"].get(target,0)):
		return false
	var existing: Dictionary = s["friend_requests"].get(target,{})
	if existing.get("status","") in ["PENDING","INCOMING"]:
		return false
	var pending := 0
	for request in s["friend_requests"].values():
		if request is Dictionary and request.get("status","")=="INCOMING":
			pending+=1
	if pending>=3:
		return false
	var host := Accounts.owner(c,sponsor)
	var guest := Accounts.owner(c,target)
	var key := "intro:%s:%s:%d"%[sponsor,target,day]
	var request := {"status":"INCOMING","direction":"IN","sent":day,"sent_minute":Dialogue.minute(c),"due":day+7,"reason":"Recommended by "+str(host["name"]),"network_key":key,"recommended_by":sponsor,"recommended_name":str(host["name"])}
	s["friend_requests"][target] = request
	n["target_until"][target] = day+60
	Mail.send(c,key,"INTRO",str(guest["name"]),"NETWORK_INTRO","",target,day+7,-1,request)
	return true

static func create_mix(c: Dictionary,s: Dictionary,sponsor: String,target: String) -> bool:
	var n := state(c)
	var day := int(c.get("day",1))
	var previous: Dictionary = n["mix"]
	if Accounts.active_id(c)!="main" or (previous.get("status","")=="PENDING" and int(previous.get("expires",0))>day) or not target in contacts(c,s,sponsor):
		return false
	var host := Accounts.owner(c,sponsor)
	var guest := Accounts.owner(c,target)
	# A referral cannot turn an entire elite stack into a low-Elo boosting lobby.
	if absi(int(guest.get("elo",650))-int(c.get("elo",650)))>Rules.party_gap(c):
		return false
	if absi(int(host.get("elo",650))-int(c.get("elo",650)))>Rules.party_gap(c) and not Rules.mixed_friend_day(c,s,sponsor):
		return false
	if absf(float(host.get("elo",650))-float(guest.get("elo",650)))>1200.0:
		return false
	var key := "mix:%s:%s:%d"%[sponsor,target,day]
	var invite := {"key":key,"status":"PENDING","sponsor":sponsor,"members":[sponsor,target],"names":[str(host["name"]),str(guest["name"])],"expires":day+3}
	n["mix"] = invite
	Mail.send(c,key,"MIX",str(host["name"]),"NETWORK_MIX","",key,day+3,-1,invite)
	return true

static func mix_reason(c: Dictionary,invite: Dictionary) -> String:
	if Accounts.active_id(c)!="main" or not Accounts.signed_in(c):
		return "MAIN ACCOUNT REQUIRED"
	var current: Dictionary = state(c)["mix"]
	if current.get("key","")!=invite.get("key","?") or current.get("status","")!="PENDING" or int(c.get("day",1))>=int(current.get("expires",0)):
		return "INVITATION EXPIRED"
	var members: Array = current.get("members",[]) if current.get("members",[]) is Array else []
	if members.size()!=2 or members[0]==members[1] or str(members[0])!=str(current.get("sponsor","")):
		return "INVITATION UNAVAILABLE"
	var s := Rules.social(c)
	if not str(members[1]) in contacts(c,s,str(members[0])) or Moderation.banned(c,"you"):
		return "INVITATION UNAVAILABLE"
	var live := Rules.live_owners(c)
	var locked:=Queue.LFG.locked(c)
	for raw in members:
		var id := str(raw)
		if locked.has(Accounts.owner_id(id)) or not Rules.availability_reason(c,id).is_empty() or live.has(id) or not Rules.available(c,id,int(c["day"]),int(c.get("calendar",{}).get("minute",Rules.queue_hour(c)*60))):
			return "PLAYER UNAVAILABLE"
	# Validate using temporary guest permissions; preview never grants access.
	var old: Dictionary = s["requeue_until"].duplicate(true)
	for raw in members:
		var id := str(raw)
		if not id in s["friends"]:
			s["requeue_until"][id] = Dialogue.minute(c)+180
	var reason := Rules.queue_party_reason(c,members)
	s["requeue_until"] = old
	return reason

static func accept_mix(c: Dictionary,invite: Dictionary) -> Array:
	if not mix_reason(c,invite).is_empty():
		return []
	var n := state(c)
	var current: Dictionary = n["mix"]
	var s := Rules.social(c)
	var members: Array = current["members"].duplicate()
	for raw in members:
		var id := str(raw)
		if not id in s["friends"]:
			s["requeue_until"][id] = Dialogue.minute(c)+180
		Queue.leave(c,id,Dialogue.minute(c))
	current["status"] = "ACCEPTED"
	n["mix_joined"] = int(n["mix_joined"])+1
	return members

static func decline_mix(c: Dictionary,invite: Dictionary) -> bool:
	var current: Dictionary = state(c)["mix"]
	if current.get("key","")!=invite.get("key","?") or current.get("status","")!="PENDING" or int(c.get("day",1))>=int(current.get("expires",0)):
		return false
	current["status"] = "DECLINED"
	return true

# Run only on a real career-day transition, not when opening profiles/mail.
# Exactly one stable roll per eligible day and at most one event per window.
static func tick(c: Dictionary,trial_callback: Callable = Callable()) -> void:
	var n := state(c)
	var day := int(c.get("day",1))
	if day<=int(n["last_day"]):
		return
	n["last_day"] = day
	if n["mix"].get("status","")=="PENDING" and day>=int(n["mix"].get("expires",0)):
		n["mix"]["status"] = "EXPIRED"
	if day<int(n["next_day"]) or Accounts.active_id(c)!="main" or not Accounts.signed_in(c) or Moderation.banned(c,"you"):
		return
	var s := Rules.social(c)
	var sponsors: Array = []
	for raw in s["friends"]:
		var id := str(raw)
		if day>=int(n["sponsor_until"].get(id,0)) and sponsor_ready(c,s,id):
			sponsors.append(id)
	if sponsors.is_empty():
		return
	sponsors.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/%d/career-network-v1"%[str(c.get("player_name","")),day]).hash()
	var sponsor := str(sponsors[rng.randi_range(0,sponsors.size()-1)])
	var h := Dialogue.friendship(c,s,sponsor)
	var trust := int(Dialogue.bond(s,sponsor)["trust"])
	var chance := (0.045 if int(h["level"])==3 else 0.09)*(0.65+float(trust)/200.0)
	if rng.randf()>=chance:
		return
	var person := Accounts.owner(c,sponsor)
	var tag := str(person.get("career_life",{}).get("club",""))
	if not tag.is_empty() and day>=int(n["club_until"].get(tag,0)) and trial_callback.is_valid() and rng.randf()<0.25:
		if bool(trial_callback.call(sponsor)):
			n["club_until"][tag] = day+CLUB_COOLDOWN
			_remember(c,sponsor,"trial_referrals",rng)
			return
	var pool := contacts(c,s,sponsor)
	if pool.is_empty():
		return
	var start := rng.randi_range(0,pool.size()-1)
	var prefer_mix := rng.randf()<0.5
	for i in range(pool.size()):
		var target := str(pool[(start+i)%pool.size()])
		if prefer_mix and create_mix(c,s,sponsor,target):
			_remember(c,sponsor,"mix_invites",rng)
			return
		if introduce(c,s,sponsor,target):
			_remember(c,sponsor,"introduced",rng)
			return
		if not prefer_mix and create_mix(c,s,sponsor,target):
			_remember(c,sponsor,"mix_invites",rng)
			return
