extends RefCounted
# Whole-five recruitment is an alternative path, not a bypass of contracts.
const A = preload("res://scripts/faceit_accounts.gd")
const Roles = preload("res://scripts/role_system.gd")
const ClubRoles = preload("res://scripts/club_role_plan.gd")
const Injuries = preload("res://scripts/player_injuries.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Mail = preload("res://scripts/player_mail.gd")
const Pro = preload("res://scripts/pro_career.gd")
const LinkConnections = preload("res://scripts/link_faceit_connections.gd")
const MIN_MAPS := 8
const MIN_WINS := 5
const MIN_TITLES := 1

static func state(c: Dictionary) -> Dictionary:
	if not c.get("team_promotion") is Dictionary: c["team_promotion"]={}
	var s: Dictionary=c["team_promotion"]
	if not s.get("offer") is Dictionary: s["offer"]={}
	if not s.get("history") is Array: s["history"]=[]
	return s

static func same(a: Array,b: Array) -> bool:
	return a.size()==b.size() and a.all(func(id):return id in b) and b.all(func(id):return id in a)

# Only completed maps of this exact five qualify. Technical wins are not evidence.
static func evidence(c: Dictionary,key: String,ids: Array) -> Dictionary:
	var out: Dictionary={"maps":0,"wins":0,"titles":0}
	if ids.size()!=5: return out
	var circuit: Dictionary=c.get("pro_career",{}).get("amateur_circuit",{})
	var seen: Dictionary={}
	for event in circuit.get("archive",[]):
		var start:=int(event.get("start",0))
		if start<=0 or seen.has(start): continue
		seen[start]=true
		var teams: Array=event.get("teams",[])
		var index: int=-1
		for i in range(teams.size()):
			if teams[i].get("key","")==key and same(teams[i].get("roster",[]),ids): index=i; break
		if index<0: continue
		for series in event.get("results",[]):
			if series.get("kind","")!="PLAYED" or index not in [series.get("a",-1),series.get("b",-1)]: continue
			var side: int=0 if int(series["a"])==index else 1
			var final_wins:=0
			var played_maps: Dictionary={}
			for game in series.get("maps",[]):
				var map_name:=str(game.get("map",""))
				if map_name.is_empty() or played_maps.has(map_name): continue
				played_maps[map_name]=true
				var actual: Array=[]
				for row in game.get("scoreboard",[]):
					if int(row.get("team",-1))==side: actual.append(str(row.get("id","")))
				if not same(actual,ids): continue
				out["maps"]+=1
				if int(game.get("winner",-1))==index:
					out["wins"]+=1
					final_wins+=1
			if int(series.get("round",0))==1 and int(event.get("champion",-1))==index and final_wins>= (2 if int(series.get("best_of",1))==3 else 1): out["titles"]+=1
	return out

static func group(c: Dictionary,key: String,day: int) -> Dictionary:
	var pro: Dictionary=c.get("pro_career",{})
	var human:=key=="player"
	var a: Dictionary=pro.get("amateur",{}) if human else c.get("living_world",{}).get("mixes",{}).get(key,{})
	if a.is_empty() or bool(a.get("archived",false)): return {}
	if human and (not pro.get("contract",{}).is_empty() or not pro.get("trial",{}).is_empty()): return {}
	var ids: Array=(["you"]+a.get("roster",[])) if human else a.get("roster",[]).duplicate()
	if ids.size()!=5: return {}
	var event: Dictionary=pro.get("amateur_circuit",{}).get("event",{})
	for t in event.get("teams",[]):
		if t.get("key","")==key: return {}
	var proof:=evidence(c,key,ids)
	if int(proof["maps"])<MIN_MAPS or int(proof["wins"])<MIN_WINS or int(proof["titles"])<MIN_TITLES or float(proof["wins"])/maxi(1,int(proof["maps"]))<0.55: return {}
	if human and not load("res://scripts/pro_career.gd").eligible(c,0): return {}
	var market=load("res://scripts/club_market.gd")
	var players: Array=[]
	var used: Dictionary={}
	for raw in ids:
		var id:=str(raw)
		if used.has(id): return {}
		used[id]=true
		if id=="you":
			if not human or Injuries.blocked(c,day) or Moderation.banned(c,id,day): return {}
			continue
		var p:=A.owner(c,id)
		if not market.pro_age_eligible(p,day) or not LinkConnections.npc_pro_linkable(p) or Injuries.blocked(p,day) or Moderation.banned(c,id,day) or market._ac_excluded(p): return {}
		var life: Dictionary=p.get("career_life",{})
		if not str(life.get("club","")).is_empty() or str(life.get("mix",""))!=("" if human else key): return {}
		if int(p.get("elo",0))<1400 or float(p.get("skill",0))<45.0: return {}
		players.append(p)
	var roles: Array=Array(Roles.ROLES).duplicate()
	var human_role:=str(c.get("preferred_role","ENTRY")) if human else ""
	if human:
		if not human_role in roles: return {}
		roles.erase(human_role)
	var assignment:=assign(players,roles,a.get("role_plan_v1",{}))
	if assignment.is_empty(): return {}
	return {"key":key,"name":str(a.get("name",key)),"ids":ids,"roles":assignment["roles"],"human_role":human_role,"evidence":proof}

static func assign(players: Array,roles: Array,previous: Dictionary={}) -> Dictionary:
	if roles.is_empty(): return {"roles":{},"score":0.0}
	var best: Dictionary={}
	var role:=str(roles[0])
	for i in range(players.size()):
		var p: Dictionary=players[i]
		var skill:=Roles.skill(p,role)
		if skill<45.0: continue
		var rest:=players.duplicate()
		rest.remove_at(i)
		var candidate:=assign(rest,roles.slice(1),previous)
		if candidate.is_empty(): continue
		candidate["roles"][role]=str(p["id"])
		candidate["score"]=float(candidate["score"])+skill+ClubRoles.specialization_bonus(p,role)+(250.0 if str(previous.get(str(p["id"]),""))==role else 0.0)
		if best.is_empty() or float(candidate["score"])>float(best["score"]): best=candidate
	return best

# A club can recruit a package only at actual expirations. Existing active
# contracts are untouched and the human's role retains an NPC replacement.
static func club_plan(c: Dictionary,g: Dictionary,tag: String,decision: int) -> Dictionary:
	var market=load("res://scripts/club_market.gd")
	var b: Dictionary=market.club(c,tag)
	if b.is_empty() or int(b["tier"])!=0: return {}
	var slots: Dictionary={}
	var replacements: Array=[]
	var wage:=0
	for role in g["roles"]:
		var p:=A.owner(c,str(g["roles"][role]))
		if not market.pro_age_eligible(p,decision): return {}
		var best: Dictionary={}
		for d in b["roster"]:
			if d["role"]!=role or int(d["end"])>decision: continue
			if best.is_empty() or int(d["end"])<int(best["end"]): best=d
		if best.is_empty(): return {}
		var old:=A.owner(c,str(best["id"]))
		if not old.is_empty() and Roles.skill(p,str(role))+8.0<Roles.skill(old,str(role)): return {}
		slots[role]=str(best["id"])
		var next: Dictionary=market._new_deal(p,0,str(role),decision,0,maxi(0,int(b["cash"])))
		replacements.append(next)
		wage+=int(next["daily"])
	var backup:=str(g["human_role"]).is_empty()
	for d in b["roster"]:
		if str(d["id"]) in slots.values(): continue
		wage+=int(d["daily"])
		if str(d["role"])==str(g["human_role"]): backup=true
	if not backup: return {}
	var human: Dictionary={}
	if not str(g["human_role"]).is_empty():
		human=load("res://scripts/pro_career.gd")._offer(c,tag)
		wage+=int(human["daily"])
	if int(b["cash"])<14*(wage+int(market.OPERATIONS[0]))+4*int(human.get("win_bonus",0)): return {}
	return {"tag":tag,"team":g.duplicate(true),"slots":slots,"replacements":replacements,"human":human,"day":decision,"status":"PENDING"}

static func choose(c: Dictionary,g: Dictionary,decision: int) -> Dictionary:
	if g.is_empty(): return {}
	var market=load("res://scripts/club_market.gd")
	var tags: Array=market.state(c)["clubs"].keys()
	tags.sort()
	for tag in tags:
		var proposal:=club_plan(c,g,str(tag),decision)
		if not proposal.is_empty(): return proposal
	return {}

static func offer_human(c: Dictionary,day: int) -> void:
	var s:=state(c)
	if s["offer"].get("status","") in ["PENDING","ACCEPTED"]: return
	var proposal:=choose(c,group(c,"player",day),day+7)
	if proposal.is_empty(): return
	s["offer"]=proposal
	Mail.send(c,"team-promotion/%s/%d"%[proposal["tag"],day],"INFO",str(proposal["tag"]),"TEAM OFFER","All five: review in Amateur Circuit",str(proposal["tag"]),day+7,day)

static func accept(c: Dictionary,accepted: bool) -> bool:
	var o: Dictionary=state(c)["offer"]
	if o.get("status","")!="PENDING" or int(c["day"])>=int(o.get("day",0)): return false
	if accepted:
		if not Pro.profile_link_ready(c): return false
		var fresh:=group(c,"player",int(c["day"]))
		if fresh.is_empty() or not same(fresh["ids"],o["team"]["ids"]) or fresh["roles"]!=o["team"]["roles"]: return false
	o["status"]="ACCEPTED" if accepted else "DECLINED"
	return true

static func commit_group(c: Dictionary,proposal: Dictionary,day: int) -> bool:
	var previous: Dictionary=proposal.get("team",{})
	if previous.is_empty() or int(proposal.get("day",0))!=day: return false
	# Guard the final roster mutation too; acceptance can be followed by a save edit.
	if str(previous.get("key",""))=="player" and not Pro.profile_link_ready(c): return false
	var fresh:=group(c,str(previous["key"]),day)
	if fresh.is_empty() or not same(fresh["ids"],previous["ids"]) or fresh["roles"]!=previous["roles"]: return false
	var tag:=str(proposal["tag"])
	var current:=club_plan(c,fresh,tag,day)
	if current.is_empty() or current["slots"]!=proposal["slots"]: return false
	# The quoted contract is the offer. Do not silently lower salaries on signing.
	var market=load("res://scripts/club_market.gd")
	var b: Dictionary=market.club(c,tag)
	var old_roster: Array=b["roster"].duplicate(true)
	var new_roster: Array=[]
	for d in old_roster:
		if not str(d["id"]) in current["slots"].values(): new_roster.append(d)
	for d in proposal["replacements"]:
		var next: Dictionary=d.duplicate(true)
		if not market.pro_age_eligible(A.owner(c,str(next.get("id",""))),day): return false
		next["signed_day"]=day
		next["end"]=day+int(market.CONTRACT_DAYS[0])
		new_roster.append(next)
	if new_roster.size()<5: return false
	var wages:=int(proposal["human"].get("daily",0))
	for d in new_roster: wages+=int(d["daily"])
	if int(b["cash"])<14*(wages+int(market.OPERATIONS[0]))+4*int(proposal["human"].get("win_bonus",0)): return false
	b["roster"]=new_roster
	if fresh["key"]=="player":
		var pro=load("res://scripts/pro_career.gd")
		var s: Dictionary=pro.state(c)
		var old_offers: Array=s["offers"].duplicate(true)
		var deal: Dictionary=proposal["human"].duplicate(true)
		deal["expires"]=day+1
		deal["source"]="TEAM_PROMOTION"
		s["offers"]=s["offers"].filter(func(d):return str(d.get("tag",""))!=tag)
		s["offers"].append(deal)
		s["amateur"]["promoted_to"]=tag
		if not pro.sign(c,tag):
			s["amateur"].erase("promoted_to")
			b["roster"]=old_roster
			s["offers"]=old_offers
			return false
		s["amateur"]["promoted_to"]=tag
		pro.note(c,"The whole amateur five signed with %s."%tag)
	var ms: Dictionary=market.state(c)
	for role in current["slots"]:
		market._event(ms,day,"RELEASE",str(current["slots"][role]),tag,"FREE")
	for d in proposal["replacements"]: market._event(ms,day,"TEAM_SIGN",str(d["id"]),str(fresh["name"]),tag)
	market._sync_life(c,ms,day)
	if fresh["key"]!="player": c["living_world"]["mixes"].erase(fresh["key"])
	var history: Array=state(c)["history"]
	history.push_front({"day":day,"tag":tag,"name":fresh["name"],"ids":fresh["ids"].duplicate(),"evidence":fresh["evidence"].duplicate()})
	if history.size()>60: history.pop_back()
	return true

static func market_review(c: Dictionary,day: int) -> void:
	var o: Dictionary=state(c)["offer"]
	if o.get("status","") in ["PENDING","ACCEPTED"] and day>=int(o.get("day",0)):
		var offer_team: Variant=o.get("team",{})
		var player_offer := offer_team is Dictionary and str(offer_team.get("key",""))=="player"
		if o.get("status","")=="ACCEPTED" and player_offer and not Pro.profile_link_ready(c):
			# Do not destroy an accepted promotion if the player temporarily lost
			# their connection. It remains accepted and retries after relinking.
			o["link_required"]=true
		else:
			o.erase("link_required")
			o["status"]="SIGNED" if o["status"]=="ACCEPTED" and commit_group(c,o,day) else "CANCELLED"
	var keys: Array=c.get("living_world",{}).get("mixes",{}).keys()
	keys.sort()
	for key in keys:
		var proposal:=choose(c,group(c,str(key),day),day)
		if not proposal.is_empty() and commit_group(c,proposal,day): break
