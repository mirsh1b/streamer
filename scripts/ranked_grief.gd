extends RefCounted
# Fictional ranked behaviour. Only generic NPCs can initiate targeted sabotage.
# No combat RNG calls, no matchmaking manipulation and no Elo intervention.
const AntiCheat=preload("res://scripts/faceit_anticheat.gd")
const Special=preload("res://scripts/special_npc.gd")
const BASE_CHANCE:=0.025

static func protected_player(p: Dictionary) -> bool:
	var id:=str(p.get("id",""))
	if id.begins_with("npc_alt_"):
		var parts:=id.split("_")
		if parts.size()>=4 and AntiCheat.protected_identity({"id":"npc_"+parts[2]}): return true
	return bool(p.get("grief_protected",false)) or id=="you" or id.is_empty() or Special.is_identity(id) or AntiCheat.protected_identity(p) or str(p.get("npc_category",""))=="ATHLETE" or not str(p.get("club","")).is_empty() or not str(p.get("career_life",{}).get("club","")).is_empty()

static func eligible(p: Dictionary) -> bool:
	# Fail closed on old snapshots without the authoritative eligibility bit.
	return p.has("grief_protected") and not protected_player(p) and str(p.get("id","")).begins_with("npc_") and not bool(p.get("darknet_deboost",false))

static func chance(elapsed: int) -> float:
	if elapsed<Special.PEAK_DAY: return 0.035
	if elapsed<Special.FALL_DAY: return 0.06
	if elapsed<Special.CRASH_DAY:
		return lerpf(0.18,0.30,float(elapsed-Special.FALL_DAY)/float(Special.CRASH_DAY-Special.FALL_DAY))
	return 0.08

static func _together(lobby: Dictionary,a: String,b: String) -> bool:
	for party in lobby.get("party_groups",[]):
		if party is Array and a in party and b in party: return true
	var human_party: Array=lobby.get("party_ids",[])
	return (a=="you" and b in human_party) or (b=="you" and a in human_party)

static func _actors(profiles: Array,lobby: Dictionary,target: int) -> Array:
	var result: Array=[]
	var first:=int(target>=5)*5
	for i in range(first,first+5):
		if i!=target and eligible(profiles[i]) and not _together(lobby,str(profiles[i]["id"]),str(profiles[target]["id"])):
			result.append(i)
	return result

static func plan(profiles: Array,lobby: Dictionary,day: int,seed_value: int) -> Dictionary:
	if not bool(lobby.get("ranked_grief_v1",false)) or not str(lobby.get("pro_tier","")).is_empty() or bool(lobby.get("pro_trial",false)) or profiles.size()!=10: return {}
	var rng:=RandomNumberGenerator.new()
	rng.seed=("%d/%d/ranked-grief-v1"%[seed_value,day]).hash()
	var target:=-1
	var actors: Array=[]
	for i in range(10):
		if not Special.is_identity(str(profiles[i].get("id",""))): continue
		var elapsed:=int(profiles[i].get("development",{}).get("arthas_arc_elapsed",0))
		var possible:=_actors(profiles,lobby,i)
		if not possible.is_empty() and rng.randf()<chance(elapsed):
			target=i
			actors=possible
		break
	if target<0 and rng.randf()<BASE_CHANCE:
		var choices: Array=[]
		for i in range(10):
			if not eligible(profiles[i]): continue
			if not _actors(profiles,lobby,i).is_empty(): choices.append(i)
		if not choices.is_empty():
			target=int(choices[rng.randi_range(0,choices.size()-1)])
			actors=_actors(profiles,lobby,target)
	if target<0 or actors.is_empty(): return {}
	var actor:=int(actors[rng.randi_range(0,actors.size()-1)])
	return {"actor":actor,"target":target,"round":rng.randi_range(3,8),"penalty":rng.randf_range(38.0,55.0)}

static func label(p: Dictionary,ru: bool) -> String:
	if str(p.get("grief_target","")).is_empty(): return ""
	return "РУИНИТ → "+str(p.get("grief_target_name",p["grief_target"])) if ru else "GRIEFING → "+str(p.get("grief_target_name",p["grief_target"]))

static func tooltip(p: Dictionary,ru: bool) -> String:
	var caption:=label(p,ru)
	if caption.is_empty(): return ""
	return caption+("\nНамеренный саботаж с раунда %d (событие симуляции, не оценка K/D)." if ru else "\nIntentional sabotage from round %d (simulated event, not inferred from K/D).")%int(p.get("grief_round",0))
