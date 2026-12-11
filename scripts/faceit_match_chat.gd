extends RefCounted

# Match-owned fictional conversation. No calls to the combat RNG or career
# settlement, no network, no ownership disclosure, no fabricated friend action.
const Voice = preload("res://scripts/faceit_match_chat_voice.gd")
const Personality = preload("res://scripts/npc_chat_personality.gd")
const KEY := "_faceit_chat_v1"
const VERSION := 1
const MAX_MESSAGES := 10
const ACK_WORDS := ["gl","hf","glhf","gl hf","hi","hello","hey","thanks","thank you","ty","nt","nice","sorry","ку","привет","спасибо","спс","сорян","извини","хорош","найс","удачи"]

static func _rng(state: Dictionary,round_no: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d/%d/faceit-chat-v1"%[int(state["seed"]),round_no]).hash()
	return rng

static func _clean(raw: String,limit: int) -> String:
	var out := ""
	for i in range(mini(raw.length(),limit)):
		var ch := raw.unicode_at(i)
		if ch<32 or ch in [127,0x2028,0x2029,0x202d,0x202e,0x2066,0x2067,0x2068,0x2069]: continue
		out+=raw.substr(i,1)
	return out.strip_edges()

static func begin(result: Dictionary,lobby: Dictionary,seed_value: int) -> Dictionary:
	# Old LIVE matches must not acquire invented historic messages on replay.
	if not bool(lobby.get("ranked_grief_v1",false)) or not str(lobby.get("pro_tier","")).is_empty() or bool(lobby.get("pro_trial",false)): return {}
	var frozen: Variant=lobby.get(KEY)
	var board: Array=result.get("scoreboard",[])
	if not frozen is Dictionary or frozen.size()!=10 or board.size()!=10: return {}
	var roster: Array=[]
	var human := -1
	for i in range(10):
		var p: Dictionary=board[i]
		var id := str(p.get("id",""))
		var stamp: Variant=frozen.get(id)
		if not stamp is Dictionary or not stamp.has("pro") or not stamp.has("public_pro"): return {}
		if id=="you": human=i
		roster.append({"id":id,"name":_clean(str(p.get("name","")),32),"side":int(p.get("team",-1)),"elo":int(stamp.get("elo",0)),"pro":bool(stamp["pro"]),"public_pro":bool(stamp["public_pro"])})
		if roster.back()["name"].is_empty() or int(roster.back()["side"]) not in [0,1]: return {}
	var state := {"seed":seed_value,"roster":roster,"human":human,"rows":[],"traits":{},"party_groups":lobby.get("party_groups",[]),"party_ids":lobby.get("party_ids",[])}
	var rng := _rng(state,0)
	state["limit"]=rng.randi_range(8,MAX_MESSAGES)
	result["match_chat_version"]=VERSION
	result["match_chat_limit"]=state["limit"]
	result["match_chat"]=state["rows"]
	_warmup(state,rng)
	return state

static func _traits(state: Dictionary,actor: int) -> Dictionary:
	var cache: Dictionary=state["traits"]
	if not cache.has(actor):
		cache[actor]=Personality.traits(str(state["roster"][actor]["id"]))
	return cache[actor]

static func _same_party(state: Dictionary,a: int,b: int) -> bool:
	var first: String=state["roster"][a]["id"]
	var second: String=state["roster"][b]["id"]
	for group in state["party_groups"]:
		if group is Array and first in group and second in group: return true
	return (first=="you" and second in state["party_ids"]) or (second=="you" and first in state["party_ids"])

static func _available(state: Dictionary,actor: int,round_no: int) -> bool:
	if actor==int(state["human"]): return false
	var count := 0
	var id: String=state["roster"][actor]["id"]
	for raw in state["rows"]:
		if raw["speaker_id"]!=id: continue
		count+=1
		if round_no-int(raw["round"])<4: return false
	return count<3

static func _recent_topic(state: Dictionary,topic: String,round_no: int) -> bool:
	for raw in state["rows"]:
		if raw["kind"]==topic and round_no-int(raw["round"])<5: return true
	return false

static func _speaker(state: Dictionary,target: int,channel: String,topic: String,round_no: int,rng: RandomNumberGenerator) -> int:
	var roster: Array=state["roster"]
	var candidates: Array[int]=[]
	var weights: Array[float]=[]
	var total := 0.0
	for i in range(10):
		if i==target or not _available(state,i,round_no): continue
		if channel=="TEAM" and roster[i]["side"]!=roster[target]["side"]: continue
		if topic=="FAN" and (bool(roster[i]["pro"]) or _same_party(state,i,target)): continue
		var traits := _traits(state,i)
		var style := str(traits["style"])
		var weight := 0.20+float(traits["sociability"])*0.012
		if style=="RESERVED": weight*=0.45
		if topic in ["LOSS","CLOSE"] and style=="IMPULSIVE": weight*=1.6
		if topic in ["FLASH","TRADE","SAVE"] and style in ["ANALYTICAL","LOYAL"]: weight*=1.5
		if topic=="FAN":
			weight*=0.5+float(traits["ambition"])*0.012
			if int(roster[target]["elo"])-int(roster[i]["elo"])>800: weight*=1.5
		if topic in ["CLUTCH","ACE","MULTI"] and roster[i]["side"]==roster[target]["side"]: weight*=1.5
		candidates.append(i)
		weights.append(weight)
		total+=weight
	if candidates.is_empty(): return -1
	var roll := rng.randf()*total
	for i in range(candidates.size()):
		roll-=weights[i]
		if roll<=0.0: return candidates[i]
	return candidates.back()

static func _append(state: Dictionary,actor: int,target: int,channel: String,kind: String,round_no: int,words: Dictionary,reply_to: int=0) -> bool:
	var rows: Array=state["rows"]
	if rows.size()>=int(state["limit"]): return false
	for row in rows:
		if row["ru"]==words["ru"] or row["en"]==words["en"]: return false
	var p: Dictionary=state["roster"][actor]
	var other: String="" if target<0 else str(state["roster"][target]["id"])
	rows.append({"serial":rows.size()+1,"round":round_no,"speaker_id":p["id"],"name":p["name"],"side":p["side"],"channel":channel,"kind":kind,"target_id":other,"reply_to":reply_to,"ru":words["ru"],"en":words["en"]})
	return true

static func _say(state: Dictionary,target: int,channel: String,topic: String,round_no: int,rng: RandomNumberGenerator,reply_to: int=0) -> bool:
	if target<0 or target>=10 or _recent_topic(state,topic,round_no): return false
	var actor := _speaker(state,target,channel,topic,round_no,rng)
	if actor<0: return false
	var style := str(_traits(state,actor)["style"])
	var name: String=state["roster"][target]["name"]
	var words := Voice.render(topic,style,name,rng,channel)
	return _append(state,actor,target,channel,topic,round_no,words,reply_to)

static func _warmup(state: Dictionary,rng: RandomNumberGenerator) -> void:
	var targets: Array[int]=[]
	for i in range(10):
		if bool(state["roster"][i]["public_pro"]): targets.append(i)
	if not targets.is_empty() and rng.randf()<0.68:
		var target := targets[rng.randi_range(0,targets.size()-1)]
		if _say(state,target,"ALL","FAN",0,rng): return
	if rng.randf()<0.36:
		_say(state,rng.randi_range(0,9),"ALL","HELLO",0,rng)

# A named recipient may reply to an actual earlier message. The reply never
# fabricates a friend request or assumes an unseen opponent team conversation.
static func _reply_to_npc(state: Dictionary,last: Dictionary,number: int,rng: RandomNumberGenerator) -> bool:
	if last.get("kind") not in ["FAN","HELLO","CLUTCH","ACE","MULTI","FLASH","TRADE","DEFUSE","GG"]: return false
	if number-int(last.get("round",0))>3 or _recent_topic(state,"ACK",number): return false
	var roster: Array=state["roster"]
	var actor := -1
	var target := -1
	for i in range(roster.size()):
		if roster[i]["id"]==last.get("target_id"): actor=i
		if roster[i]["id"]==last.get("speaker_id"): target=i
	if actor<0 or target<0 or not _available(state,actor,number): return false
	var channel := str(last["channel"])
	if channel=="TEAM" and roster[actor]["side"]!=roster[target]["side"]: return false
	var traits := _traits(state,actor)
	var chance := 0.18+float(traits["sociability"])*0.004
	if last["kind"]=="FAN": chance*=0.80
	if rng.randf()>=chance: return false
	var words := Voice.render("ACK",str(traits["style"]),str(roster[target]["name"]),rng,channel)
	return _append(state,actor,target,channel,"ACK",number,words,int(last["serial"]))

static func _add_candidate(candidates: Array,topic: String,target: int,channel: String) -> void:
	if target>=0 and target<10: candidates.append([topic,target,channel])

static func _side_target(side: int,rng: RandomNumberGenerator) -> int:
	return side*5+rng.randi_range(0,4)

static func _acknowledgeable(text: String) -> bool:
	var normalized := text.to_lower().strip_edges().trim_suffix("!").trim_suffix(".").trim_suffix(")")
	return normalized in ACK_WORDS

static func player_message(state: Dictionary,result: Dictionary,raw: String,channel: String) -> bool:
	if state.is_empty() or int(state["human"])<0 or channel not in ["ALL","TEAM"]: return false
	var text := _clean(raw,120)
	if text.is_empty(): return false
	var round_no: int=result.get("rounds",[]).size()
	for row in state["rows"]:
		if row["kind"]=="PLAYER" and int(row["round"])==round_no: return false
	return _append(state,int(state["human"]),-1,channel,"PLAYER",round_no,{"ru":text,"en":text})

# An entry is already settled: the native and GDScript combat paths produce
# the same event ledger. The chat observes it, never inserts combat events.
static func advance(state: Dictionary,result: Dictionary,entry: Dictionary,final: bool) -> void:
	if state.is_empty(): return
	var rows: Array=state["rows"]
	var cap := int(state["limit"])
	if rows.size()>=cap: return
	var number := int(entry.get("number",0))
	if number<1: return
	# Keep one slot free for the human's own message until the final round.
	if not final and int(state["human"])>=0 and rows.size()>=cap-1: return
	for raw in rows:
		if raw["kind"]!="PLAYER" and number-int(raw["round"])<(1 if final else 2): return
	var rng := _rng(state,number)
	if final:
		_say(state,rng.randi_range(0,9),"ALL","GG",number,rng)
		return
	if not rows.is_empty():
		var last: Dictionary=rows.back()
		if last["kind"]=="PLAYER" and number-int(last["round"])<=2 and _acknowledgeable(str(last["ru"])) and rng.randf()<0.75:
			if _say(state,int(state["human"]),str(last["channel"]),"ACK",number,rng,int(last["serial"])): return
		if _reply_to_npc(state,last,number,rng): return
	var candidates: Array=[]
	var delta: Array=entry.get("player_rounds",[])
	for i in range(mini(10,delta.size())):
		if not delta[i] is Dictionary: continue
		var kills := int(delta[i].get("kills",0))
		if kills>=5: _add_candidate(candidates,"ACE",i,"ALL")
	for e in entry.get("events",[]):
		var actor := int(e.get("actor",-1))
		if e.get("type")=="clutch": _add_candidate(candidates,"CLUTCH",actor,"ALL")
	for i in range(mini(10,delta.size())):
		if delta[i] is Dictionary and int(delta[i].get("kills",0)) in [3,4]: _add_candidate(candidates,"MULTI",i,"ALL" if rng.randf()<0.4 else "TEAM")
	var winner := 0 if entry.get("winner")=="YOU" else 1
	var loser := 1-winner
	if str(entry.get("note","")).contains("ECO UPSET"): _add_candidate(candidates,"ECO",_side_target(winner,rng),"TEAM")
	for e in entry.get("events",[]):
		var actor := int(e.get("actor",-1))
		match str(e.get("type","")):
			"defuse": _add_candidate(candidates,"DEFUSE",actor,"ALL" if rng.randf()<0.3 else "TEAM")
			"flash": _add_candidate(candidates,"FLASH",actor,"TEAM")
			"kill":
				if bool(e.get("trade",false)): _add_candidate(candidates,"TRADE",actor,"TEAM")
			"save": _add_candidate(candidates,"SAVE",actor,"TEAM")
	var rounds: Array=result.get("rounds",[])
	if rounds.size()>=3 and rounds[-2].get("winner")==entry.get("winner") and rounds[-3].get("winner")==entry.get("winner"):
		_add_candidate(candidates,"STREAK",_side_target(winner,rng),"TEAM")
	if number>=8 and absi(int(entry.get("our_score",0))-int(entry.get("enemy_score",0)))<=1:
		_add_candidate(candidates,"CLOSE",rng.randi_range(0,9),"ALL")
	_add_candidate(candidates,"LOSS",_side_target(loser,rng),"TEAM")
	if rng.randf()>(0.72 if candidates.size()>1 else 0.40): return
	# Prefer a concrete noteworthy moment over generic reactions. A cooldown
	# on topics prevents repeating the same motif every eligible round.
	for candidate in candidates:
		if _say(state,int(candidate[1]),str(candidate[2]),str(candidate[0]),number,rng): return

# The spectator is never a team member. Private tactical chat does not
# become public merely because the match has finished.
static func visible(result: Dictionary,spectator: bool=false) -> Array:
	var side := -1
	if not spectator:
		for p in result.get("scoreboard",[]):
			if p.get("id")=="you": side=int(p.get("team",-1))
	var out: Array=[]
	var rows: Variant=result.get("match_chat",[])
	if not rows is Array: return out
	for raw in rows.slice(0,MAX_MESSAGES):
		if not raw is Dictionary: continue
		if raw.get("channel")=="ALL" or (side>=0 and raw.get("channel")=="TEAM" and int(raw.get("side",-2))==side):
			out.append(raw)
	return out
