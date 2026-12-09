extends RefCounted

# A single owner-level registry shared by manual, planned and LIVE ranked
# matchmaking. No per-frame NPC timers or separate queue for the human.
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Schema = preload("res://scripts/save_schema.gd")
const STEP := 15
const STATUS := "QUEUED FOR FACEIT"
const DECLINE_COOLDOWN := 20

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("shared_faceit_queue",{}) if c.get("shared_faceit_queue",{}) is Dictionary else {}
	Schema.fill(s,{"entries":{},"cooldown":{},"tick":-1,"serial":0,"joined":0,"withdrawn":0,"offers":0,"declined":0,"matched":0})
	c["shared_faceit_queue"] = s
	return s

static func stamp(day: int, minute: int) -> int:
	return (day-1)*1440+minute

static func count(c: Dictionary) -> int:
	var s: Dictionary = c.get("shared_faceit_queue",{})
	return s.get("entries",{}).size()

static func queued(c: Dictionary, id: String) -> bool:
	var entries: Dictionary = c.get("shared_faceit_queue",{}).get("entries",{})
	return entries.has(Accounts.owner_id(id))

static func waiting(c: Dictionary, id: String, now: int) -> int:
	var entries: Dictionary = c.get("shared_faceit_queue",{}).get("entries",{})
	var row: Dictionary = entries.get(Accounts.owner_id(id),{})
	return maxi(0,now-int(row.get("since",now)))

static func leave(c: Dictionary, id: String, now: int, cooldown: int = 0) -> void:
	var s := state(c)
	var owner := Accounts.owner_id(id)
	if s["entries"].has(owner):
		s["entries"].erase(owner)
		s["withdrawn"] = int(s["withdrawn"])+1
	if cooldown>0:
		s["cooldown"][owner] = now+cooldown

static func refresh(c: Dictionary, day: int, minute: int, busy_ids: Array = [], excluded: Array = []) -> void:
	var s := state(c)
	var now := stamp(day,minute)
	var tick := floori(float(now)/STEP)
	var entries: Dictionary = s["entries"]
	var cooldown: Dictionary = s["cooldown"]
	var busy := {}
	for raw in busy_ids+excluded:
		busy[Accounts.owner_id(str(raw))] = true
	# Immediate exclusion even between arrival ticks.
	for id in busy:
		entries.erase(id)
	# Expired or malformed entries cannot survive reload / time jumps.
	for id in entries.keys():
		var row = entries[id]
		if not row is Dictionary or now<int(row.get("since",now+1)) or now>=int(row.get("until",0)):
			leave(c,str(id),now,STEP)
	if int(s["tick"])==tick:
		return
	if int(s["tick"])>tick:
		entries.clear()
		cooldown.clear()
	s["tick"] = tick
	for id in cooldown.keys():
		if int(cooldown[id])<=now: cooldown.erase(id)
	var seen := {}
	for person in c.get("faceit_players",[]):
		var id := str(person.get("id",""))
		if id.is_empty() or busy.has(id): continue
		seen[id] = true
		var existing := entries.has(id)
		if Moderation.banned(c,id,day) or not Activity.can_play(c,person,day,minute):
			if existing: leave(c,id,now)
			continue
		if existing or cooldown.has(id): continue
		if not Activity.wants_ranked(person,day,minute): continue
		var patience := 18+posmod(("%s/%d/patience" % [id,tick]).hash(),43)
		entries[id] = {"since":now,"until":now+patience}
		s["joined"] = int(s["joined"])+1
	for id in entries.keys():
		if not seen.has(id): entries.erase(id)

# Each invitation is resolved once. The nonce is stored, so reopening a UI
# cannot reroll the same offer. Human-party members already agreed to queue.
static func invite(c: Dictionary, lobby: Dictionary, day: int, minute: int, require_queue: bool = true) -> Array:
	var s := state(c)
	var now := stamp(day,minute)
	var entries: Dictionary = s["entries"]
	var party: Array = lobby.get("party_ids",[])
	var rejected: Array = []
	s["serial"] = int(s["serial"])+1
	s["offers"] = int(s["offers"])+1
	for person in lobby.get("ours",[])+lobby.get("theirs",[]):
		var id := str(person.get("id",""))
		if id=="you" or id in party: continue
		var owner := Accounts.owner_id(id)
		var row: Dictionary = entries.get(owner,{})
		if require_queue and (row.is_empty() or now>=int(row.get("until",0))):
			rejected.append(id)
			continue
		# Rare declined invitations, slightly more likely near the end of patience.
		var age := waiting(c,id,now)
		var fatigue := float(person.get("condition",{}).get("fatigue",0.0))
		var chance := 5+mini(12,floori(float(age)/5.0))+mini(5,maxi(0,floori((fatigue-40.0)/4.0)))
		if posmod(("%s/%d/%d/accept" % [owner,now,int(s["serial"])]).hash(),1000)<chance:
			rejected.append(id)
	for id in rejected:
		leave(c,str(id),now,DECLINE_COOLDOWN)
	s["declined"] = int(s["declined"])+rejected.size()
	return rejected

static func consume(c: Dictionary, lobby: Dictionary) -> void:
	var s := state(c)
	for person in lobby.get("ours",[])+lobby.get("theirs",[]):
		var id := Accounts.owner_id(str(person.get("id","")))
		if s["entries"].has(id):
			s["entries"].erase(id)
			s["matched"] = int(s["matched"])+1
