extends RefCounted

# Groups are founded by real fictional NPC party members, not by opening UI.
# No new match or relationship mutation is performed here.
const Parties = preload("res://scripts/npc_parties.gd")
const Special = preload("res://scripts/special_npc.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Voice = preload("res://scripts/link_chat_voice.gd")
const Pacing = preload("res://scripts/link_chat_pacing.gd")
const MAX_NPC_GROUPS := 64
const MAX_MEMBER_GROUPS := 3
const INVITE_DAYS := 7
const INACTIVE_DAYS := 90
const FOUND_CHANCE := 5
const PLAN_START := 18*60
const PLAN_END := 22*60

static func npc_group(row: Dictionary) -> bool:
	return str(row.get("owner","you"))!="you"

static func eligible(p: Dictionary,requires_faceit: bool=true) -> bool:
	var id := str(p.get("id",""))
	return id.begins_with("npc_") and not id.begins_with("npc_alt_") and not Special.is_identity(id) and not p.has("public_handle") and not p.has("reference_stats") and not bool(p.get("streamer_pack",false)) and not p.has("retired_day") and not bool(p.get("retired",false)) and (not requires_faceit or not bool(p.get("faceit_no_account",false)))

static func valid_inviter(c: Dictionary,id: String) -> bool:
	var s: Dictionary=Accounts.value(c,"main","faceit_social",{})
	if not id in s.get("friends",[]) or id in s.get("blocked",[]) or id in s.get("muted",[]): return false
	var b: Dictionary=s.get("bonds",{}).get(id,{})
	return int(b.get("trust",40))>=55 and int(b.get("tension",0))<35 and not c.get("npc_generations",{}).get("retired",{}).has(id)

static func pending(c: Dictionary,row: Dictionary) -> bool:
	return npc_group(row) and not bool(row.get("player_member",false)) and int(c.get("day",1))<int(row.get("invite_until",0)) and valid_inviter(c,str(row.get("inviter","")))

static func visible(c: Dictionary,row: Dictionary) -> bool:
	return not npc_group(row) or bool(row.get("player_member",false)) or pending(c,row)

static func plan_status(row: Dictionary,day: int,minute: int) -> String:
	var plan: Dictionary=row.get("plan",{})
	if plan.is_empty(): return "NONE"
	if plan.get("status","")=="PLAYED": return "PLAYED"
	if day>int(plan["day"]) or (day==int(plan["day"]) and minute>=PLAN_END): return "MISSED"
	return "PENDING"

static func _can_found(ids: Array,people: Dictionary,groups: Dictionary,day: int) -> bool:
	if ids.size()<2 or ids.size()>3: return false
	for id in ids:
		var a: Dictionary=people[id]
		var count := 0
		for group in groups.values():
			if npc_group(group) and id in group["members"]: count+=1
		if count>=MAX_MEMBER_GROUPS: return false
		for other in ids:
			if id==other: continue
			var b: Dictionary=people[other]
			var rel := Parties.bond(a,b)
			if int(rel["games"])<3 or not Parties.can_group(a,b,day,rel) or not Parties.compatible(a,b,rel): return false
	return true

static func _invite(c: Dictionary,s: Dictionary,row: Dictionary,ids: Array,day: int) -> void:
	if not bool(c.get("link_channels",{}).get("registered",false)) or Accounts.active_id(c)!="main" or bool(row.get("player_member",false)) or day<int(row.get("invite_again",0)) or day<int(s.get("next_group_invite",0)): return
	var count := 0
	for group in s["groups"].values():
		if pending(c,group): count+=1
	if count>=3: return
	for id in ids:
		if not valid_inviter(c,str(id)): continue
		row["inviter"]=id
		row["invite_until"]=day+INVITE_DAYS
		row["invite_again"]=day+30
		s["next_group_invite"]=day+7
		return

# Executed only for actual settled matches; the scoreboard validates both
# membership and team side. Historic/prehistory matches cannot found rooms.
static func observe(c: Dictionary,s: Dictionary,match_id: String,result: Dictionary,people: Dictionary,day: int,minute: int) -> void:
	if day<1 or match_id.is_empty(): return
	var parties: Array=result.get("lobby",{}).get("party_groups",[])
	if parties.is_empty(): return
	var groups: Dictionary=s["groups"]
	if int(s.get("last_group_prune",0))<day:
		s["last_group_prune"]=day
		for key in groups.keys():
			var row: Dictionary=groups[key]
			if npc_group(row) and not bool(row.get("player_member",false)) and not pending(c,row) and day-int(row.get("last_played",day))>INACTIVE_DAYS:
				groups.erase(key)
				s["history"].erase(key)
				s["last_npc"].erase(key)
				s.get("read",{}).erase(key)
	var found_count := 0
	for row in groups.values():
		if npc_group(row): found_count+=1
	var sides := {}
	var score_rows := {}
	for row in result.get("scoreboard",[]):
		if row is Dictionary:
			sides[str(row.get("id",""))]=int(row.get("team",-1))
			score_rows[str(row.get("id",""))]=row
	for party in parties:
		if not party is Array or party.size()<2 or party.size()>4: continue
		var ids: Array=[]
		var includes_player: bool="you" in party
		var valid := true
		var side: int=sides.get(str(party[0]),-1)
		for raw in party:
			var id := str(raw)
			if side not in [0,1] or sides.get(id,-2)!=side:
				valid=false
				break
			if id=="you": continue
			if id in ids or not people.has(id) or not eligible(people[id]):
				valid=false
				break
			ids.append(id)
		if not valid or ids.size()<2 or ids.size()>3: continue
		ids.sort()
		var key := "group:npc:"+str(ids).sha256_text().left(24)
		if not groups.has(key):
			if found_count>=MAX_NPC_GROUPS or posmod((match_id+key+"/found").hash(),100)>=FOUND_CHANCE or not _can_found(ids,people,groups,day): continue
			var candidates: Array=[]
			for id in ids: candidates.append(score_rows[id])
			var host := str(Voice.select_author(candidates,match_id+"/host")["id"])
			groups[key]={"name":str(people[host]["name"])+" · stack","owner":host,"members":ids,"player_member":false,"created":day,"last_played":day,"invite_until":0,"invite_again":0,"plan":{},"played_sessions":0}
			found_count+=1
		var group: Dictionary=groups[key]
		if str(group.get("last_match",""))==match_id: continue
		group["last_match"]=match_id
		group["last_played"]=day
		if includes_player: _invite(c,s,group,ids,day)
		var plan: Dictionary=group.get("plan",{})
		var status := plan_status(group,day,minute)
		if status=="PENDING" and day==int(plan["day"]) and minute>=PLAN_START and minute<PLAN_END:
			plan["status"]="PLAYED"
			plan["match_id"]=match_id
			group["played_sessions"]=int(group.get("played_sessions",0))+1
		elif status in ["NONE","MISSED","PLAYED"] and day>=int(plan.get("day",0))+2 and posmod((match_id+key+"/plan").hash(),100)<35 and _can_found(ids,people,{},day):
			# A proposed evening window is a preference, not a reservation.
			# Matchmaking still applies availability, Elo, reputation and consent.
			group["plan"]={"day":day+1,"status":"PENDING","created_match":match_id}
