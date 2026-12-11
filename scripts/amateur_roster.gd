extends RefCounted
# The player uses the same physical identities as the living world. Invitations
# are voluntary, durable and rate limited; aliases never create a second member.
const Data = preload("res://scripts/career_contract_data.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Special = preload("res://scripts/special_npc.gd")
const Format = preload("res://scripts/amateur_format.gd")
const Cooldown := 7

static func draft(c: Dictionary) -> Dictionary:
	var s := Data.state(c)
	if not s.get("amateur_draft") is Dictionary: s["amateur_draft"] = {}
	var d: Dictionary = s["amateur_draft"]
	if not d.get("members") is Array: d["members"] = []
	if not d.get("requests") is Dictionary: d["requests"] = {}
	if not d.get("name") is String: d["name"] = ""
	return d

static func membership_reason(c: Dictionary,id: String) -> String:
	if id.is_empty() or id=="you" or Accounts.owner_id(id)!=id: return "IDENTITY"
	var p := Accounts.owner(c,id)
	if p.is_empty() or p.has("retired_day") or bool(p.get("retired",false)): return "RETIRED"
	var life: Dictionary = p.get("career_life",{})
	if not str(life.get("club","")).is_empty(): return "PRO CLUB"
	if not str(life.get("mix","")).is_empty(): return "OTHER TEAM"
	if Special.is_identity(id) or str(p.get("npc_category",""))=="ATHLETE": return "OTHER CAREER"
	return ""

static func reason(c: Dictionary,id: String) -> String:
	var base := membership_reason(c,id)
	if not base.is_empty(): return base
	var social := Rules.social(c)
	if not id in social["friends"] or Rules.is_blocked(c,id) or id in social["muted"]: return "CONTACT"
	if Moderation.banned(c,id): return "SUSPENDED"
	var b := Dialogue.bond(social,id)
	if int(b["trust"])<35 or int(b["tension"])>=55: return "RELATIONSHIP"
	return ""

static func active(c: Dictionary) -> bool:
	var s := Data.state(c)
	return not s["amateur"].is_empty() and not bool(s["amateur"].get("archived",false)) and s["contract"].is_empty()

static func members(c: Dictionary) -> Array:
	return Data.state(c)["amateur"]["roster"] if active(c) else draft(c)["members"]

static func can_recruit(c: Dictionary) -> bool:
	var s := Data.state(c)
	return s["contract"].is_empty() and s["trial"].is_empty() and Format.human_index(s.get("amateur_circuit",{}).get("event",{}))<0 and int(Accounts.primary(c,"matches",0))>=10

static func invite(c: Dictionary,id: String) -> String:
	if not can_recruit(c): return "LOCKED"
	var d := draft(c)
	var roster := members(c)
	if id in roster: return "MEMBER"
	if roster.size()>=4: return "FULL"
	var why := reason(c,id)
	if not why.is_empty(): return why
	var day := int(c["day"])
	var previous: Dictionary = d["requests"].get(id,{})
	if day<int(previous.get("day",-Cooldown))+Cooldown: return "COOLDOWN"
	var social := Rules.social(c)
	var b := Dialogue.bond(social,id)
	var shared := int(social["shared_matches"].get(id,{}).get("played",0))
	var p := Accounts.owner(c,id)
	var gap := absi(int(Accounts.primary(c,"elo",650))-int(p.get("elo",650)))
	var chance := clampf(0.30+float(b["trust"])*0.007+mini(20,shared)*0.012-float(b["tension"])*0.007-maxf(0.0,float(gap-350))/2400.0,0.08,0.95)
	var accepted := float(posmod((id+"/amateur/"+str(day)).hash(),10000))/10000.0<chance
	var result := "ACCEPTED" if accepted else "DECLINED"
	d["requests"][id] = {"day":day,"status":result}
	if accepted: roster.append(id)
	var msg := Dialogue.emit(c,social,id,"ACCEPT" if accepted else "BUSY","AMATEUR")
	if not msg.is_empty(): msg["reply"] = {"ru":"Готов вступить в состав. Давай попробуем играть турниры вместе." if accepted else "Пока не готов вступать в команду. Давай вернёмся к этому позже.","en":"I'm in. Let's try playing tournaments together." if accepted else "I'm not ready to commit to a team yet. Let's talk later."}
	return result

static func remove(c: Dictionary,id: String) -> bool:
	if not can_recruit(c): return false
	if active(c) and not str(Data.state(c)["amateur"].get("origin_mix","")).is_empty(): return false
	var roster := members(c)
	if not id in roster: return false
	roster.erase(id)
	return true

static func found(c: Dictionary,title: String) -> bool:
	var s := Data.state(c)
	var name := title.strip_edges()
	var d := draft(c)
	var roster: Array = d["members"]
	if not can_recruit(c) or active(c) or name.length()<2 or name.length()>24 or roster.size()!=4: return false
	var unique := {}
	for raw in roster:
		var id := str(raw)
		if unique.has(id) or not membership_reason(c,id).is_empty() or d["requests"].get(id,{}).get("status","")!="ACCEPTED": return false
		unique[id] = true
	if not s["amateur"].is_empty():
		if not s.get("amateur_archive") is Array: s["amateur_archive"] = []
		s["amateur_archive"].push_front(s["amateur"].duplicate(true))
		s["amateur_archive"].resize(mini(20,s["amateur_archive"].size()))
	s["amateur"] = {"name":name,"roster":roster.duplicate(),"matches":0,"wins":0,"titles":0,"cup_round":0,"next_day":int(c["day"]),"created":int(c["day"]),"recruitment_v1":true,"departures":[]}
	d["members"] = []
	d["name"] = ""
	return true

static func reconcile(c: Dictionary) -> void:
	var s := Data.state(c)
	var a: Dictionary = s["amateur"]
	if not a.is_empty() and not bool(a.get("archived",false)) and not s["contract"].is_empty():
		if not a.has("promoted_to"): restore_mix(c,a)
		a["archived"] = true
	if s.has("amateur_draft"):
		var d := draft(c)
		for id in d["members"].duplicate():
			if not membership_reason(c,str(id)).is_empty(): d["members"].erase(id)
	if not active(c) or not bool(a.get("recruitment_v1",false)): return
	for id in a["roster"].duplicate():
		var why := membership_reason(c,str(id))
		if why.is_empty(): continue
		a["roster"].erase(id)
		if not a.get("departures") is Array: a["departures"] = []
		a["departures"].push_front({"id":id,"day":int(c["day"]),"reason":why})
		if a["departures"].size()>20: a["departures"].pop_back()

static func match_reason(c: Dictionary) -> String:
	if not active(c): return "NO TEAM"
	var a: Dictionary = Data.state(c)["amateur"]
	if a["roster"].size()!=4: return "INCOMPLETE"
	if bool(a.get("recruitment_v1",false)):
		for id in a["roster"]:
			if not membership_reason(c,str(id)).is_empty(): return "ROSTER CHANGED"
	return ""

# Existing NPC squads keep their identity and results when one member leaves.
static func join_reason(c: Dictionary,key: String) -> String:
	if not can_recruit(c) or active(c): return "LOCKED"
	var mix: Dictionary=c.get("living_world",{}).get("mixes",{}).get(key,{})
	if mix.is_empty() or mix.get("roster",[]).size()!=4: return "NO VACANCY"
	for entry in Data.state(c).get("amateur_circuit",{}).get("event",{}).get("teams",[]):
		if str(entry.get("key",""))==key: return "CUP LOCK"
	var total:=0.0
	var known:=false
	var social:=Rules.social(c)
	for raw in mix["roster"]:
		var id:=str(raw)
		var p:=Accounts.owner(c,id)
		if p.is_empty() or p.has("retired_day") or bool(p.get("retired",false)) or Moderation.banned(c,id) or Rules.is_blocked(c,id): return "ROSTER CHANGED"
		var life: Dictionary=p.get("career_life",{})
		if not str(life.get("club","")).is_empty() or str(life.get("mix",""))!=key: return "ROSTER CHANGED"
		total+=float(p.get("elo",650))
		if id in social["friends"] and int(Dialogue.bond(social,id)["trust"])>=35: known=true
	if absf(float(Accounts.primary(c,"elo",650))-total/4.0)> (450.0 if known else 250.0): return "RATING GAP"
	var last: Dictionary=draft(c).get("applications",{}).get(key,{})
	if int(c["day"])<int(last.get("day",-Cooldown))+Cooldown: return "COOLDOWN"
	return ""

static func apply_to_mix(c: Dictionary,key: String) -> String:
	var why:=join_reason(c,key)
	if not why.is_empty(): return why
	var life: Dictionary=c["living_world"]
	var mix: Dictionary=life["mixes"][key]
	var d:=draft(c)
	if not d.get("applications") is Dictionary: d["applications"]={}
	var social:=Rules.social(c)
	var support:=0
	var total:=0.0
	for raw in mix["roster"]:
		var id:=str(raw)
		var p:=Accounts.owner(c,id)
		total+=float(p.get("elo",650))
		if id in social["friends"] and int(Dialogue.bond(social,id)["trust"])>=35: support+=1
	var chance:=clampf(0.35+0.12*support+(float(Accounts.primary(c,"elo",650))-total/4.0)/1500.0,0.12,0.90)
	var day:=int(c["day"])
	var accepted:=float(posmod((key+"/application/"+str(day)).hash(),10000))/10000.0<chance
	d["applications"][key]={"day":day,"status":"ACCEPTED" if accepted else "DECLINED"}
	if not accepted: return "DECLINED"
	var s:=Data.state(c)
	if not s["amateur"].is_empty():
		if not s.get("amateur_archive") is Array: s["amateur_archive"]=[]
		s["amateur_archive"].push_front(s["amateur"].duplicate(true))
		s["amateur_archive"].resize(mini(20,s["amateur_archive"].size()))
	var roster: Array=mix["roster"].duplicate()
	s["amateur"]={"name":mix["name"],"roster":roster,"matches":0,"wins":0,"titles":0,"prior_maps":int(mix.get("maps",0)),"prior_wins":int(mix.get("wins",0)),"prior_titles":int(mix.get("titles",0)),"created":int(mix.get("created",day)),"joined":day,"origin_mix":key,"captain":str(roster[0]),"cup_round":0,"next_day":day,"recruitment_v1":true,"departures":[],"team_life":mix.get("team_life",{}).duplicate(true)}
	for id in roster: Accounts.owner(c,str(id))["career_life"]["mix"]=""
	life["mixes"].erase(key)
	d["members"]=[]
	d["name"]=""
	return "ACCEPTED"

# On a solo transfer or voluntary exit the four teammates remain a real squad.
static func restore_mix(c: Dictionary,a: Dictionary) -> void:
	var life: Dictionary=c.get("living_world",{})
	if not life.get("mixes") is Dictionary: return
	var ids: Array=[]
	for raw in a.get("roster",[]):
		if membership_reason(c,str(raw)).is_empty(): ids.append(str(raw))
	if ids.size()!=4: return
	var key:=str(a.get("origin_mix",""))
	if key.is_empty() or life["mixes"].has(key):
		var serial:=int(life.get("next_mix",1))
		while life["mixes"].has("mix_%04d"%serial): serial+=1
		key="mix_%04d"%serial
		life["next_mix"]=serial+1
	life["mixes"][key]={"name":a["name"],"roster":ids,"created":a.get("created",c["day"]),"maps":int(a.get("prior_maps",0))+int(a.get("matches",0)),"wins":int(a.get("prior_wins",0))+int(a.get("wins",0)),"titles":int(a.get("prior_titles",0))+int(a.get("titles",0)),"vacant_since":int(c["day"])}
	for id in ids: Accounts.owner(c,id)["career_life"]["mix"]=key
	var logs: Dictionary=c.get("team_life",{}).get("teams",{})
	var old_key:=str(a.get("origin_mix","player/%d/%s"%[int(a.get("created",1)),str(a["name"])]))
	if old_key!=key and logs.has(old_key): logs[key]=logs[old_key].duplicate(true)

static func leave(c: Dictionary) -> bool:
	if not active(c) or not can_recruit(c): return false
	var a: Dictionary=Data.state(c)["amateur"]
	restore_mix(c,a)
	a["archived"]=true
	return true
