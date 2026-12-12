extends RefCounted

# Public LFG is a small, persistent layer over the existing owner queue.
# It never creates ranked intent, adds queue entries, or overrides a schedule.
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Parties = preload("res://scripts/npc_parties.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Personality = preload("res://scripts/npc_chat_personality.gd")
const MAX_GROUPS := 12
const POST_COOLDOWN := 120
const ROLES := ["RIFLER","AWP","SUPPORT","IGL","ENTRY"]

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary=c.get("underground_lfg",{}) if c.get("underground_lfg",{}) is Dictionary else {}
	if not s.get("groups",null) is Dictionary: s["groups"]={}
	if not s.get("cooldown",null) is Dictionary: s["cooldown"]={}
	if not s.has("tick"): s["tick"]=-1
	c["underground_lfg"]=s
	return s

static func gap(elo: int) -> int:
	return Parties.rating_gap(elo)

static func compatible_elo(a: int,b: int) -> bool:
	return Parties.rating_compatible(a,b)

static func locked(c: Dictionary) -> Dictionary:
	var out: Dictionary={}
	for row in c.get("underground_lfg",{}).get("groups",{}).values():
		if not row is Dictionary or str(row.get("phase",""))=="PLAYING": continue
		for id in row.get("members",[]): out[str(id)]=row
	return out

static func _roll(key: String) -> float:
	return float(posmod(key.hash(),10000))/10000.0

static func _available(c: Dictionary,p: Dictionary,day: int,aliases: Dictionary) -> bool:
	var id:=str(p.get("id",""))
	if id.is_empty() or bool(p.get("faceit_no_account",false)) or bool(p.get("account_buyer",false)) or p.has("retired_day"): return false
	if Moderation.banned(c,id,day) or Parties.reputation(p)<25.0: return false
	var contracts: Dictionary=c.get("darknet_service",{})
	if id==str(contracts.get("active",{}).get("helper","")) or contracts.get("npc_active",{}).has(id) or contracts.get("npc_helpers",{}).has(id): return false
	if aliases.has(id):
		var active:=Accounts.background_profile(c,p,day,aliases)
		if str(active.get("id",""))!=id: return false
	return true

static func _drop(s: Dictionary,key: String,now: int) -> void:
	var row: Dictionary=s["groups"].get(key,{})
	for id in row.get("members",[]): s["cooldown"][str(id)]=maxi(now+30,int(s["cooldown"].get(str(id),0)))
	s["groups"].erase(key)

# Fast same-tick cleanup only. A timeout is a real departure, not a match.
static func prune(c: Dictionary,entries: Dictionary,now: int) -> void:
	var s:=state(c)
	for key in s["groups"].keys():
		var row: Dictionary=s["groups"][key]
		var members: Array=row.get("members",[])
		var phase:=str(row.get("phase",""))
		if members.size() not in [1,2] or now>=int(row.get("until",0)):
			_drop(s,str(key),now)
			continue
		if phase in ["OPEN","QUEUED"] and not members.all(func(id): return entries.has(id)):
			_drop(s,str(key),now)

static func refresh(c: Dictionary,entries: Dictionary,day: int,minute: int,tick: int) -> void:
	var now:=(day-1)*1440+minute
	prune(c,entries,now)
	var s:=state(c)
	if int(s["tick"])==tick: return
	s["tick"]=tick
	for id in s["cooldown"].keys():
		if int(s["cooldown"][id])<=now: s["cooldown"].erase(id)
	var by_id: Dictionary={}
	var aliases:=Accounts.aliases_by_owner(c)
	for p in c.get("faceit_players",[]):
		var id:=str(p.get("id",""))
		if entries.has(id) and _available(c,p,day,aliases): by_id[id]=p
	# Existing advertisements are authoritative. Only real queue arrivals
	# can answer; reopening LINK cannot create or reroll a proposal.
	for key in s["groups"].keys():
		var row: Dictionary=s["groups"][key]
		var members: Array=row["members"]
		var phase:=str(row["phase"])
		if phase=="PLAYING": continue
		if phase=="BREAK":
			if members.all(func(id): return by_id.has(id)):
				var a: Dictionary=by_id[members[0]]
				var b: Dictionary=by_id[members[1]]
				if compatible_elo(int(a["elo"]),int(b["elo"])) and Parties.compatible(a,b):
					row["phase"]="QUEUED"
					row["until"]=mini(int(entries[members[0]]["until"]),int(entries[members[1]]["until"]))
				else: _drop(s,str(key),now)
			continue
		if not members.all(func(id): return by_id.has(id)):
			_drop(s,str(key),now)
			continue
		if phase=="QUEUED":
			if not compatible_elo(int(by_id[members[0]]["elo"]),int(by_id[members[1]]["elo"])):
				_drop(s,str(key),now)
			continue
		if phase!="OPEN" or now<=int(row["posted"]): continue
		var leader: Dictionary=by_id[members[0]]
		var taken:=locked(c)
		var best: String=""
		var best_score: float=-INF
		for raw in by_id:
			var id:=str(raw)
			if taken.has(id) or s["cooldown"].has(id): continue
			var p: Dictionary=by_id[id]
			if not compatible_elo(int(leader["elo"]),int(p["elo"])) or not Parties.compatible(leader,p) or not Parties.compatible(p,leader): continue
			if not Parties.reputation_willing(leader,p,day,tick) or not Parties.reputation_willing(p,leader,day,tick): continue
			var role_fit:=str(p.get("preferred_role","RIFLER"))==str(row["role"])
			var bond:=Parties.bond(leader,p)
			var fatigue:=maxf(float(leader.get("condition",{}).get("fatigue",0.0)),float(p.get("condition",{}).get("fatigue",0.0)))
			var distance:=absi(int(leader["elo"])-int(p["elo"]))
			var personality: Dictionary=Personality.traits(id)
			var sociability: float=(float(personality["sociability"])-50.0)*0.003
			var chance:=clampf(0.22+sociability+(0.10 if role_fit else 0.0)+(float(bond["trust"])-40.0)*0.004+(Parties.reputation(p)-50.0)*0.002-float(distance)*0.00035-maxf(0.0,fatigue-45.0)*0.004,0.04,0.62)
			if _roll("%s/%s/%d/lfg-answer"%[key,id,tick])>=chance: continue
			var score:=float(bond["trust"])-float(bond["tension"])-float(distance)*0.10+(15.0 if role_fit else 0.0)+Parties.reputation(p)*0.25
			if score>best_score or (score==best_score and id<best):
				best=id
				best_score=score
		if not best.is_empty():
			members.append(best)
			row["phase"]="QUEUED"
			row["until"]=mini(int(entries[members[0]]["until"]),int(entries[best]["until"]))
			s["cooldown"][best]=now+POST_COOLDOWN
	# Small, rank-neutral supply cap: no reserved elite slots and no fake
	# low-Elo accounts. Each advert needs one full queue tick for replies.
	var capacity:=mini(MAX_GROUPS,floori(float(by_id.size())/8.0))
	if s["groups"].size()>=capacity: return
	var used:=locked(c)
	var ids:=by_id.keys()
	# Same initial order and comparator (including equal-hash ties).
	# Calculate each deterministic roll once, not twice per comparison.
	var order_rolls: Dictionary={}
	for id in ids: order_rolls[id]=_roll("%s/%d/lfg-order"%[id,tick])
	ids.sort_custom(func(a,b): return order_rolls[a]<order_rolls[b])
	for raw in ids:
		if s["groups"].size()>=capacity: break
		var id:=str(raw)
		if used.has(id) or s["cooldown"].has(id) or now+15>=int(entries[id]["until"]): continue
		var p: Dictionary=by_id[id]
		var kind:=Activity.category(p)
		var traits:=Personality.traits(id)
		var chance: float=(0.035 if kind in ["T1","T2","T3"] else 0.12)*lerpf(0.65,1.35,float(traits["sociability"])/100.0)
		if _roll("%s/%d/lfg-post"%[id,tick])>=chance: continue
		# Do not lock an isolated player behind an advert with no possible reply.
		var nearby:=0
		for other in by_id:
			if other!=id and not used.has(other) and not s["cooldown"].has(other) and compatible_elo(int(p["elo"]),int(by_id[other]["elo"])):
				nearby+=1
				if nearby>=2: break
		if nearby<2: continue
		var roles:=ROLES.duplicate()
		roles.erase(str(p.get("preferred_role","RIFLER")))
		var desired: String=roles[posmod(("%s/%d/lfg-role"%[id,tick]).hash(),roles.size())]
		s["groups"][id]={"members":[id],"phase":"OPEN","role":desired,"posted":now,"until":mini(now+45,int(entries[id]["until"])),"matches":0}
		s["cooldown"][id]=now+POST_COOLDOWN
		used[id]=true

static func public_rows(c: Dictionary) -> Array:
	var entries: Dictionary=c.get("shared_faceit_queue",{}).get("entries",{})
	var now:=(int(c.get("day",1))-1)*1440+int(c.get("calendar",{}).get("minute",0))
	var out: Array=[]
	for row in c.get("underground_lfg",{}).get("groups",{}).values():
		if not row is Dictionary or str(row.get("phase","")) not in ["OPEN","QUEUED"] or now>=int(row.get("until",0)): continue
		var members: Array=row.get("members",[])
		if not members.is_empty() and members.all(func(id): return entries.has(id) and now<int(entries[id].get("until",0))): out.append(row.duplicate(true))
	return out

static func members(c: Dictionary,id: String) -> Array:
	for row in public_rows(c):
		if id in row["members"]: return row["members"]
	return []

# Materialize only complete, currently eligible primary-account groups.
# A missing member or selected alias never becomes an independent pick.
static func ready_groups(c: Dictionary,pool: Array) -> Array:
	var by_id: Dictionary={}
	var indexed := false
	var out: Array=[]
	for row in c.get("underground_lfg",{}).get("groups",{}).values():
		if str(row.get("phase",""))!="QUEUED": continue
		var ids: Array=row["members"]
		if ids.size()!=2: continue
		# Most pools have no complete LFG reservation. Index only on demand,
		# preserving the original last-row rule and group iteration order.
		if not indexed:
			for p in pool: by_id[str(p["id"])]=p
			indexed=true
		if ids.all(func(id): return by_id.has(id)):
			var a: Dictionary=by_id[ids[0]]
			var b: Dictionary=by_id[ids[1]]
			if compatible_elo(int(a.get("elo",650)),int(b.get("elo",650))):
				out.append([a,b])
	return out

static func transfer(c: Dictionary,id: String,now: int) -> void:
	var s:=state(c)
	for key in s["groups"].keys():
		if id in s["groups"][key]["members"]:
			_drop(s,str(key),now)
			return

# Last-line offer guard shared by manual and autonomous rooms. Group marks
# alone are insufficient: both actual IDs must be on the same recorded side.
static func invalid_members(c: Dictionary,lobby: Dictionary) -> Array:
	var invalid: Array=[]
	var ours:=Parties.ids(lobby.get("ours",[]))
	var theirs:=Parties.ids(lobby.get("theirs",[]))
	var selected: Dictionary={}
	var ratings: Dictionary={}
	for p in lobby.get("ours",[])+lobby.get("theirs",[]):
		var id:=str(p.get("id",""))
		selected[Accounts.owner_id(id)]=true
		ratings[id]=int(p.get("elo",650))
	for row in c.get("underground_lfg",{}).get("groups",{}).values():
		var ids: Array=row.get("members",[])
		if not ids.any(func(id): return selected.has(id)): continue
		if str(row.get("phase",""))=="PLAYING": continue
		var same_side:=ids.all(func(id): return id in ours) or ids.all(func(id): return id in theirs)
		var marked: bool=lobby.get("party_groups",[]).any(func(group): return ids.all(func(id): return id in group))
		var rating_ok: bool=ids.size()==2 and ratings.has(ids[0]) and ratings.has(ids[1]) and compatible_elo(int(ratings[ids[0]]),int(ratings[ids[1]]))
		if row.get("phase","")!="QUEUED" or ids.size()!=2 or not same_side or not marked or not rating_ok:
			for id in ours+theirs:
				if Accounts.owner_id(str(id)) in ids: invalid.append(id)
	return invalid

static func claim(c: Dictionary,lobby: Dictionary) -> void:
	var s:=state(c)
	for row in s["groups"].values():
		if str(row["phase"])!="QUEUED": continue
		for group in lobby.get("party_groups",[]):
			if row["members"].all(func(id): return id in group):
				row["phase"]="PLAYING"
				row["until"]=int(c.get("day",1)-1)*1440+int(c.get("calendar",{}).get("minute",0))+360
				break

static func finish(c: Dictionary,lobby: Dictionary,won: bool,by_id: Dictionary) -> void:
	var s:=state(c)
	var now:=(int(c.get("day",1))-1)*1440+int(c.get("calendar",{}).get("minute",0))
	var ours:=Parties.ids(lobby.get("ours",[]))
	for key in s["groups"].keys():
		var row: Dictionary=s["groups"][key]
		if str(row["phase"])!="PLAYING": continue
		var ids: Array=row["members"]
		if not lobby.get("party_groups",[]).any(func(group): return ids.all(func(id): return id in group)): continue
		row["matches"]=int(row.get("matches",0))+1
		var a: Dictionary=by_id.get(ids[0],{})
		var b: Dictionary=by_id.get(ids[1],{})
		var victory: bool = won == (ids[0] in ours)
		var fatigue:=maxf(float(a.get("condition",{}).get("fatigue",0.0)),float(b.get("condition",{}).get("fatigue",0.0)))
		var chance:=clampf((0.55 if victory else 0.25)-maxf(0.0,fatigue-40.0)*0.008-float(row["matches"]-1)*0.15,0.0,0.70)
		if not a.is_empty() and not b.is_empty() and int(row["matches"])<3 and compatible_elo(int(a.get("elo",650)),int(b.get("elo",650))) and Parties.compatible(a,b) and _roll("%s/%d/%d/lfg-rematch"%[key,now,row["matches"]])<chance:
			row["phase"]="BREAK"
			row["until"]=now+90
		else: _drop(s,str(key),now)
