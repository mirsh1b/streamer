extends RefCounted

# Private, fictional simulation state. Never derive evidence from K/D or rating.
const Nicknames = preload("res://scripts/npc_nicknames.gd")
const MODES := ["LEGIT","WH","AIM","RAGE"]
const BONUS := {"LEGIT":10.0,"WH":24.0,"AIM":38.0,"RAGE":65.0}
const THRESHOLD := {"LEGIT":18,"WH":10,"AIM":6,"RAGE":3}
const MAX_ACTIVE := 10

static func protected_identity(p: Dictionary) -> bool:
	return Nicknames.REAL_PROFILES.has(str(p.get("id",""))) or not str(p.get("public_handle","")).is_empty() or not p.get("reference_stats",{}).is_empty() or str(p.get("npc_category","")) in ["PRO","COMPETITIVE","VETERAN","STREAMER"]

static func protected_account(c: Dictionary, id: String) -> bool:
	var accounts = load("res://scripts/faceit_accounts.gd")
	var owner_id: String = accounts.owner_id(id)
	return Nicknames.REAL_PROFILES.has(owner_id) or protected_identity(accounts.owner(c,id))

static func mode(p: Dictionary) -> String:
	if protected_identity(p): return ""
	var value := str(p.get("_ac_mode",""))
	return value if MODES.has(value) else ""

static func bonus(value: String) -> float:
	return float(BONUS.get(value,0.0))

static func eligible(p: Dictionary) -> bool:
	# Cosmetic names must not confer combat bonuses or change fictional cheat eligibility.
	# Keep the approximate original candidate share and already active cases.
	if protected_identity(p) or p.has("retired_day"): return false
	if not mode(p).is_empty(): return true
	var id := str(p.get("id",""))
	var slot := int(p.get("population_slot",int(id.trim_prefix("npc_")) if id.trim_prefix("npc_").is_valid_int() else -1))
	return (id.begins_with("npc_gen_") and p.has("debut_day")) or (slot>=350 and slot<1000 and posmod((id+"/ac-candidate").hash(),100)<19)

static func _rng(c: Dictionary, salt: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/%s/ac-v1" % [c.get("player_name","ROOKIE"),salt]).hash()
	return rng

static func _pro(p: Dictionary) -> bool:
	return not str(p.get("career_life",{}).get("club","")).is_empty()

static func _start(p: Dictionary, rng: RandomNumberGenerator, day: int) -> void:
	if not eligible(p): return
	var roll := rng.randf()
	p["_ac_mode"] = "LEGIT" if roll<0.48 else ("WH" if roll<0.78 else ("AIM" if roll<0.96 else "RAGE"))
	p["_ac_since"] = day

static func initialize(c: Dictionary) -> void:
	for p in c.get("faceit_players",[]):
		if protected_identity(p):
			p.erase("_ac_mode")
			p.erase("_ac_since")
	if bool(c.get("anticheat_seeded_v1",false)): return
	var candidates: Array = []
	for p in c.get("faceit_players",[]):
		if eligible(p) and not _pro(p): candidates.append(p)
	var rng := _rng(c,"initial")
	var count := mini(candidates.size(),rng.randi_range(5,10))
	for i in range(count):
		var p: Dictionary = candidates.pop_at(rng.randi_range(0,candidates.size()-1))
		_start(p,rng,int(c.get("day",1)))
	c["anticheat_seeded_v1"]=true
	c["anticheat_last_day"]=int(c.get("day",1))

static func daily(c: Dictionary, day: int) -> void:
	initialize(c)
	if day<=int(c.get("anticheat_last_day",0)): return
	c["anticheat_last_day"]=day
	var rng := _rng(c,str(day))
	var active := 0
	var candidates: Array = []
	for p in c.get("faceit_players",[]):
		if not eligible(p): continue
		var banned_until := int(p.get("_ac_banned_until",0))
		if banned_until>day: continue
		if not mode(p).is_empty():
			if rng.randf()<0.012:
				p.erase("_ac_mode")
			else:
				active+=1
		elif int(p.get("_ac_convictions",0))==0:
			candidates.append(p)
	var desired := mini(MAX_ACTIVE,5+int(rng.randf()<0.06 and active>=5))
	while active<desired and not candidates.is_empty():
		var p: Dictionary=candidates.pop_at(rng.randi_range(0,candidates.size()-1))
		if not _pro(p) or rng.randf()<0.005:
			_start(p,rng,day)
			active+=1

# The engine records actual simulated assisted kills in a private result
# channel. Evidence survives quitting cheats and does not rely on reports.
static func collect(c: Dictionary, rows: Dictionary, day: int, token: String) -> Array:
	if rows.is_empty(): return []
	var ledger: Dictionary = c.get("anticheat_evidence",{})
	c["anticheat_evidence"]=ledger
	var ready: Array = []
	for id in rows:
		if protected_account(c,str(id)): continue
		var record: Dictionary = rows[id]
		var kind := str(record.get("mode",""))
		var assisted := int(record.get("assisted",0))
		if not MODES.has(kind) or assisted<=0: continue
		var entry: Dictionary = ledger.get(id,{"points":0,"matches":0,"first":day,"last":day,"tokens":[],"mode":kind,"accounts":[]})
		var tokens: Array = entry.get("tokens",[])
		if token in tokens: continue
		tokens.append(token)
		if tokens.size()>32: tokens.pop_front()
		entry["tokens"]=tokens
		entry["last"]=day
		entry["matches"]=int(entry["matches"])+1
		entry["points"]=int(entry["points"])+clampi(1+floori(float(assisted)/8.0),1,3)
		entry["mode"]=kind
		ledger[id]=entry
		if confirmed(c,str(id),day): ready.append(str(id))
	return ready

static func confirmed(c: Dictionary, id: String, day: int) -> bool:
	if protected_account(c,id): return false
	var e: Dictionary = c.get("anticheat_evidence",{}).get(id,{})
	if e.is_empty() or bool(e.get("processed",false)): return false
	var kind := str(e.get("mode",""))
	return MODES.has(kind) and int(e.get("matches",0))>=2 and int(e.get("points",0))>=int(THRESHOLD[kind]) and day>int(e.get("first",day))

static func convict(c: Dictionary, p: Dictionary, id: String, day: int) -> int:
	if protected_identity(p) or protected_account(c,id): return 0
	var entry: Dictionary = c.get("anticheat_evidence",{}).get(id,{})
	if entry.is_empty() or bool(entry.get("processed",false)): return 0
	entry["processed"]=true
	var duration := 365 if _pro(p) else (90 if int(p.get("_ac_convictions",0))>0 else 45)
	p.erase("_ac_mode")
	p["_ac_convictions"]=int(p.get("_ac_convictions",0))+1
	p["_ac_banned_until"]=day+duration
	p["_ac_return_checked"]=false
	return duration
