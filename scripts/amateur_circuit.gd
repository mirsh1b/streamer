extends RefCounted
# Persistent four-team weekend cup. Every played score comes from MatchSimulator.
const Data = preload("res://scripts/career_contract_data.gd")
const R = preload("res://scripts/amateur_roster.gd")
const A = preload("res://scripts/faceit_accounts.gd")
const Injuries = preload("res://scripts/player_injuries.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Roles = preload("res://scripts/role_system.gd")
const Chemistry = preload("res://scripts/team_chemistry.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")
const Memories = preload("res://scripts/career_memories.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const MAPS := ["MIRAGE","INFERNO","ANCIENT","NUKE","ANUBIS"]
const PRIZE := 150
const TIME := 1080

static func state(c: Dictionary) -> Dictionary:
	var s := Data.state(c)
	if not s.get("amateur_circuit") is Dictionary: s["amateur_circuit"]={}
	var circuit: Dictionary=s["amateur_circuit"]
	if not circuit.get("event") is Dictionary: circuit["event"]={}
	if not circuit.get("archive") is Array: circuit["archive"]=[]
	if not circuit.has("next_registration"): circuit["next_registration"]=1
	return circuit

static func current(c: Dictionary) -> Dictionary:
	return c.get("pro_career",{}).get("amateur_circuit",{}).get("event",{})

static func same(a: Array,b: Array) -> bool:
	return a.size()==b.size() and a.all(func(id): return id in b)

static func average(team: Array) -> float:
	var value := 0.0
	for p in team: value+=float(p.get("elo",650))
	return value/maxi(1,team.size())

static func lineup(c: Dictionary,entry: Dictionary,day: int,check_busy: bool=true) -> Array:
	var key := str(entry.get("key",""))
	var own := key=="player"
	var ids: Array=entry.get("roster",[])
	if ids.size()!=5: return []
	var a: Dictionary=c.get("pro_career",{}).get("amateur",{})
	if own:
		if not R.active(c) or not same(ids,["you"]+a.get("roster",[])): return []
	else:
		var mix: Dictionary=c.get("living_world",{}).get("mixes",{}).get(key,{})
		if mix.is_empty() or not same(ids,mix.get("roster",[])): return []
	var world = load("res://scripts/faceit_world.gd")
	var live: Array=world.live_ids(c) if check_busy else []
	var used := {}
	var result: Array=[]
	for raw in ids:
		var id := str(raw)
		if used.has(id) or A.owner_id(id)!=id: return []
		used[id]=true
		if id=="you":
			if not own or Injuries.blocked(c,day): return []
			var player: Dictionary=world.player_profile(c)
			player["elo"]=int(A.primary(c,"elo",650))
			player["account_id"]="main"
			result.append(player)
			continue
		var p:=A.owner(c,id)
		if p.is_empty() or p.has("retired_day") or bool(p.get("retired",false)) or Injuries.blocked(p,day) or Moderation.banned(c,id): return []
		var life: Dictionary=p.get("career_life",{})
		if not str(life.get("club","")).is_empty() or str(life.get("mix",""))!=("" if own else key): return []
		if check_busy and (id in live or Activity.dm_busy(c,id,day,TIME) or Activity.aim_busy(p,day,TIME)): return []
		result.append(p)
	return result

static func candidates(c: Dictionary) -> Array:
	if not R.active(c) or not R.match_reason(c).is_empty(): return []
	var a: Dictionary=Data.state(c)["amateur"]
	var own: Array=lineup(c,{"key":"player","roster":["you"]+a["roster"]},int(c["day"]),false)
	if own.size()!=5: return []
	var elo:=average(own)
	var matches: Array=[]
	for key in c.get("living_world",{}).get("mixes",{}):
		var mix: Dictionary=c["living_world"]["mixes"][key]
		var entry: Dictionary={"key":str(key),"name":str(mix.get("name",key)),"roster":mix.get("roster",[]).duplicate()}
		var players:=lineup(c,entry,int(c["day"]),false)
		if players.size()!=5: continue
		entry["gap"]=absf(average(players)-elo)
		matches.append(entry)
	matches.sort_custom(func(x,y): return float(x["gap"])<float(y["gap"]) if x["gap"]!=y["gap"] else str(x["key"])<str(y["key"]))
	var result: Array=[]
	var used: Array=["you"]+a["roster"]
	for entry in matches:
		if entry["roster"].any(func(id): return id in used): continue
		used.append_array(entry["roster"])
		result.append(entry)
		if result.size()==3: break
	return result

static func next_saturday(day: int) -> int:
	# Career epoch: Monday. The existing NPC mix league runs on Sunday.
	return day+1+posmod(5-posmod(day,7),7)

static func register(c: Dictionary) -> bool:
	var s:=state(c)
	if not s["event"].is_empty() or int(c["day"])<int(s["next_registration"]) or not R.active(c): return false
	if not Data.state(c)["trial"].is_empty(): return false
	var opponents:=candidates(c)
	if opponents.size()!=3: return false
	var a: Dictionary=Data.state(c)["amateur"]
	var own := {"key":"player","name":a["name"],"roster":["you"]+a["roster"]}
	var day:=next_saturday(int(c["day"]))
	var event: Dictionary={"name":"Open Circuit Cup","start":day,"day":day,"round":0,"teams":[own]+opponents,"results":[],"finalists":[],"reserved":{},"champion":-1}
	s["event"]=event
	a["recruitment_v1"]=true
	reserve(event,[0,1,2,3])
	return true

static func reserve(e: Dictionary,teams: Array) -> void:
	var ids := {}
	for index in teams:
		if int(index)<0: continue
		var team: Dictionary=e["teams"][int(index)]
		for id in team["roster"]:
			if id!="you": ids[id]="" if team["key"]=="player" else str(team["key"])
	e["reserved"]=ids

static func player_reserve(c: Dictionary,day: int) -> int:
	var e:=current(c)
	if e.is_empty() or int(e["day"])!=day or not R.active(c): return 0
	return int(int(e["round"])==0 or 0 in e["finalists"])

static func _settle(c: Dictionary,e: Dictionary,ia: int,ib: int,ours: Array,theirs: Array,result: Dictionary,day: int,seed: int) -> void:
	var won:=bool(result["won"])
	var rounds: int=result["rounds"].size()
	var map_name:=str(result["map"])
	var s:=Data.state(c)
	for row in result["scoreboard"]:
		var id:=str(row["id"])
		var victory: bool=won==(int(row["team"])==0)
		if id=="you":
			var a: Dictionary=s["amateur"]
			a["matches"]=int(a["matches"])+1
			a["wins"]=int(a["wins"])+int(victory)
			s["tournament_maps"]=int(s["tournament_maps"])+1
			s["reputation"]=minf(100.0,float(s["reputation"])+1.0)
			Memories.match_result(c,result,"AMATEUR")
			Attr.practice(c,map_name,str(row["role"]),float(row["rating"]),false,"AMATEUR",rounds)
			Roles.experience(Roles.player_data(c),str(row["role"]),0.35)
			Form.update(c,"MATCH",day,float(row["rating"]),victory,rounds)
		else:
			var p:=A.owner(c,id)
			var life: Dictionary=p["career_life"]
			life["amateur_maps"]=int(life.get("amateur_maps",0))+1
			life["amateur_rating_sum"]=float(life.get("amateur_rating_sum",0.0))+float(row["rating"])
			var record: Dictionary=row.duplicate()
			record["map"]=map_name
			Chronicle.match_result(p,record,day,"AMATEUR")
			Form.update(p,"MATCH",day,float(row["rating"]),victory,rounds,true)
			Attr.practice(p,map_name,str(row["role"]),float(row["rating"]),true,"AMATEUR",rounds)
			Roles.experience(p,str(row["role"]),0.35)
	for index in [ia,ib]:
		if index==0: continue
		var mix: Dictionary=c["living_world"]["mixes"][e["teams"][index]["key"]]
		mix["maps"]=int(mix["maps"])+1
		mix["wins"]=int(mix["wins"])+int(won==(index==ia))
	Chemistry.record(c,result,day)
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed
	load("res://scripts/living_world.gd").social_match(ours.filter(func(p):return p["id"]!="you"),theirs.filter(func(p):return p["id"]!="you"),won,rng,c,day)

static func _match(c: Dictionary,e: Dictionary,ia: int,ib: int,allow_player: bool) -> int:
	var day:=int(e["day"])
	var ours: Array=lineup(c,e["teams"][ia],day) if ia>=0 and (ia!=0 or allow_player) else []
	var theirs: Array=lineup(c,e["teams"][ib],day) if ib>=0 and (ib!=0 or allow_player) else []
	var row: Dictionary={"day":day,"a":ia,"b":ib,"round":e["round"],"winner":-1,"kind":"FORFEIT","score":"","map":""}
	if ours.size()==5 and theirs.size()==5:
		var seed:=posmod(("%d/%d/%d/%d"%[int(e["start"]),int(e["round"]),ia,ib]).hash(),2147483647)
		var map_name: String=MAPS[posmod(seed,MAPS.size())]
		var lobby: Dictionary={"ours":ours,"theirs":theirs,"our_avg":average(ours),"enemy_avg":average(theirs),"chemistry_official":true}
		var result: Dictionary=load("res://scripts/match_simulator.gd").new().simulate_match(c,map_name,seed,lobby)
		_settle(c,e,ia,ib,ours,theirs,result,day,seed)
		row["kind"]="PLAYED"
		row["score"]="%d:%d"%[int(result["our_score"]),int(result["enemy_score"])]
		row["map"]=map_name
		row["winner"]=ia if bool(result["won"]) else ib
		row["participants"]=result["scoreboard"].map(func(p):return str(p["id"]))
	elif ours.size()==5: row["winner"]=ia
	elif theirs.size()==5: row["winner"]=ib
	e["results"].append(row)
	return int(row["winner"])

static func finish(c: Dictionary,e: Dictionary,champion: int) -> void:
	var s:=state(c)
	e["champion"]=champion
	e["reserved"]={}
	var participants := {}
	if champion>=0:
		for row in e["results"]:
			if row["kind"]=="PLAYED" and champion in [int(row["a"]),int(row["b"])]:
				for id in row.get("participants",[]): participants[id]=true
		var team: Dictionary=e["teams"][champion]
		for id in team["roster"]:
			if not participants.has(id): continue
			if id=="you":
				var pro:=Data.state(c)
				var before:=Memories.income(c)
				pro["amateur"]["titles"]=int(pro["amateur"]["titles"])+1
				pro["balance"]=int(pro["balance"])+PRIZE
				var museum:=Memories.museum(c)
				museum["amateur_income"]=int(museum.get("amateur_income",0))+PRIZE
				Memories.unlock(c,"FIRST_TROPHY",int(c["day"]),str(team["name"])+" · Open Circuit Cup")
				Memories.income_changed(c,before)
			else:
				var p:=A.owner(c,str(id))
				if not p.is_empty(): Chronicle.prize(p,int(c["day"]),"amateur/%d/%s"%[int(e["start"]),team["key"]],PRIZE)
		if champion!=0 and c.get("living_world",{}).get("mixes",{}).has(team["key"]):
			var mix: Dictionary=c["living_world"]["mixes"][team["key"]]
			mix["titles"]=int(mix.get("titles",0))+1
	s["archive"].push_front(e.duplicate(true))
	if s["archive"].size()>20: s["archive"].pop_back()
	s["event"]={}
	s["next_registration"]=int(c["day"])+1

# Called from the authoritative calendar at 18:00, even without the player.
# An event cannot be re-run by opening the UI, saving or loading.
static func advance(c: Dictionary,allow_player: bool) -> int:
	var e:=current(c)
	if e.is_empty() or int(e["day"])!=int(c["day"]): return 0
	var before:=int(Data.state(c)["amateur"].get("matches",0))
	if int(e["round"])==0:
		var first:=_match(c,e,0,1,allow_player)
		var second:=_match(c,e,2,3,false)
		e["finalists"]=[first,second]
		e["round"]=1
		e["day"]=int(e["day"])+7
		reserve(e,e["finalists"])
	else:
		var winner:=_match(c,e,int(e["finalists"][0]),int(e["finalists"][1]),allow_player)
		finish(c,e,winner)
	return maxi(0,int(Data.state(c)["amateur"].get("matches",0))-before)
