extends RefCounted

# Public, fictional personal goals. No training, roster, skill, reward or
# economy decisions depend on this module. Counters are existing ledgers.
const Identity = preload("res://scripts/identity_link.gd")
const Catalog = preload("res://scripts/link_profile_catalog_voice.gd")
const FIELD := "profile_ambition"
const HISTORY := "profile_ambition_history"
const HISTORY_LIMIT := 6
const NEXT_GOAL_DELAY := 28
const RECONSIDER_DAYS := 365
const TARGETS := {"TOP1":[1],"TOP20":[1,2],"TITLES":[1,2,3],"T1_TITLES":[1,2],"MVP":[1,2],"AIM_CUPS":[1,2,3],"AIM_WINS":[25,50,100],"DM_MINUTES":[300,600,1200]}
const SPECIAL_GOALS := {"s1mple":"TOP1","donk":"T1_TITLES","m0nesy":"T1_TITLES","zywoo":"T1_TITLES","niko":"T1_TITLES","karrigan":"TITLES","jame":"TITLES","ropz":"T1_TITLES","apex":"T1_TITLES","fallen":"TITLES"}

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _count(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or float(value)!=floorf(float(value)) or float(value)<0 or float(value)>1000000000: return -1
	return int(value)

static func counter(c: Dictionary,id: String,kind: String) -> int:
	if Identity.uid_for(id).is_empty() or not TARGETS.has(kind): return -1
	if kind=="DM_MINUTES":
		var profiles := _dict(_dict(c.get("cybershoke",{})).get("career_profiles",{}))
		if not profiles.has(id): return 0
		var total: Variant=_dict(profiles[id]).get("total")
		return _count(total[0]) if total is Array and total.size()>=4 else -1
	if kind in ["AIM_CUPS","AIM_WINS"]:
		var aim := _dict(c.get("aim_hub",{}))
		var stats := aim if id=="you" else _dict(_dict(aim.get("npc_stats",{})).get(id,{}))
		return _count(stats.get(("titles" if id=="you" else "cup_titles") if kind=="AIM_CUPS" else "wins",0))
	var honors := _dict(_dict(_dict(c.get("annual_awards",{})).get("honors",{})).get(id,{}))
	var key: String={"TOP1":"number_one","TOP20":"top20","TITLES":"titles","T1_TITLES":"t1_titles","MVP":"mvps"}[kind]
	return _count(honors.get(key,0))

static func _valid(row: Variant,today: int) -> bool:
	if not row is Dictionary or row.get("version")!=1 or not TARGETS.has(row.get("kind")): return false
	var start := _count(row.get("started"))
	var base := _count(row.get("base"))
	var target := _count(row.get("target"))
	return start>=1 and start<=today and base>=0 and target in TARGETS[row["kind"]]

static func _progress(c: Dictionary,id: String,row: Dictionary) -> int:
	var value := counter(c,id,str(row["kind"]))
	if value<int(row["base"]): return -1
	return mini(int(row["target"]),value-int(row["base"]))

static func _new_goal(c: Dictionary,id: String,kind: String,target: int,day: int) -> Dictionary:
	if not TARGETS.has(kind) or not target in TARGETS[kind]: return {}
	var base := counter(c,id,kind)
	if base<0: return {}
	return {"version":1,"kind":kind,"target":target,"base":base,"started":day,"reviewed":day,"completed":0}

static func _archive(owner: Dictionary,row: Dictionary,progress: int,day: int,outcome: String) -> void:
	var record := {"kind":row["kind"],"target":int(row["target"]),"progress":progress,"started":int(row["started"]),"ended":day,"outcome":outcome}
	var rows: Array=[record]
	var old: Variant=owner.get(HISTORY,[])
	if old is Array:
		for entry in old:
			if rows.size()>=HISTORY_LIMIT: break
			if entry is Dictionary: rows.append(entry)
	owner[HISTORY]=rows

static func _select(c: Dictionary,person: Dictionary,day: int,previous: String="") -> Dictionary:
	var id := str(person.get("id",""))
	var record := Catalog.profile(person)
	var category := str(record.get("category",""))
	var club := str(person.get("career_life",{}).get("club",""))
	var pool: Array=["AIM_WINS","DM_MINUTES","AIM_CUPS"]
	if not club.is_empty() or category in ["PRO","COMPETITIVE","VETERAN"]:
		pool=["TITLES","MVP","TOP20","T1_TITLES"]
		if category=="PRO": pool.append("TOP1")
	elif category=="STREAMER":
		pool=["AIM_WINS","AIM_CUPS","DM_MINUTES","TITLES"]
	var special := str(SPECIAL_GOALS.get(str(record.get("name","")).to_lower(),""))
	var kind := special if previous.is_empty() and not special.is_empty() else ""
	if kind.is_empty():
		pool.erase(previous)
		kind=str(pool[posmod((id+"/ambition/"+str(day)+"/"+previous).hash(),pool.size())])
	var options: Array=TARGETS[kind]
	# One meaningful milestone, not an arbitrary pre-filled progress bar.
	var target := int(options[posmod((id+"/ambition-target/"+kind+"/"+str(day)).hash(),options.size())])
	return _new_goal(c,id,kind,target,day)

# Called once in the existing staggered weekly review, even when a fresh
# biography is not due. No per-frame work or global archive scans.
static func review(c: Dictionary,person: Dictionary,day: int) -> void:
	if day<1 or person.is_read_only() or not Identity.npc_author(str(person.get("id","")),person).has("link_uid"): return
	if not Identity.initialize_npc(person): return
	var owner: Dictionary=person[Identity.FIELD]
	if owner.is_read_only(): return
	var id := str(person["id"])
	var raw: Variant=owner.get(FIELD,{})
	if raw is Dictionary and _count(raw.get("started"))>day: return
	if not _valid(raw,day):
		var fresh := _select(c,person,day)
		if not fresh.is_empty(): owner[FIELD]=fresh
		return
	var row: Dictionary=raw
	if _count(row.get("reviewed",0))>=day: return
	var progress := _progress(c,id,row)
	if progress<0: return
	row["reviewed"]=day
	var complete := _count(row.get("completed",0))
	if progress>=int(row["target"]):
		if complete<=0:
			row["completed"]=day
			return
		if day-complete<NEXT_GOAL_DELAY: return
		var next := _select(c,person,day,str(row["kind"]))
		if next.is_empty(): return
		_archive(owner,row,progress,day,"ACHIEVED")
		owner[FIELD]=next
	elif progress==0 and complete<=0 and day-int(row["started"])>=RECONSIDER_DAYS:
		var next := _select(c,person,day,str(row["kind"]))
		if next.is_empty(): return
		_archive(owner,row,progress,day,"RECONSIDERED")
		owner[FIELD]=next

static func view(c: Dictionary,owner: Dictionary,id: String,today: int) -> Dictionary:
	var raw: Variant=owner.get(FIELD,{})
	if not _valid(raw,today): return {}
	var row: Dictionary=raw
	var out := row.duplicate()
	out["progress"]=_progress(c,id,row)
	return out

static func npc_view(c: Dictionary,person: Dictionary,id: String,today: int) -> Dictionary:
	if Identity.npc_identity(person,id).is_empty(): return {}
	return view(c,_dict(person.get(Identity.FIELD,{})),id,today)

static func history(owner: Dictionary,today: int) -> Array:
	var result: Array=[]
	var raw: Variant=owner.get(HISTORY,[])
	if not raw is Array: return result
	for row in raw.slice(0,HISTORY_LIMIT):
		if not row is Dictionary or not TARGETS.has(row.get("kind")) or not row.get("outcome") in ["ACHIEVED","RECONSIDERED","CHANGED"]: continue
		var started := _count(row.get("started"))
		var ended := _count(row.get("ended"))
		var progress := _count(row.get("progress"))
		var target := _count(row.get("target"))
		if started<1 or ended<started or ended>today or not target in TARGETS[row["kind"]] or progress<0 or progress>target: continue
		if row["outcome"]=="ACHIEVED" and progress!=target: continue
		result.append(row)
	return result

# Human chooses goals manually; exactly the same evidence and target options.
static func set_player(c: Dictionary,owner: Dictionary,kind: String,target: int,day: int) -> bool:
	if day<1 or owner.is_read_only() or Identity.player_author(owner).is_empty(): return false
	var next := _new_goal(c,"you",kind,target,day)
	if next.is_empty(): return false
	var prior := view(c,owner,"you",day)
	if not prior.is_empty():
		var progress := int(prior["progress"])
		if progress<0: return false
		if prior["kind"]==kind and int(prior["target"])==target and progress<target: return false
		_archive(owner,prior,progress,day,"ACHIEVED" if progress>=int(prior["target"]) else "CHANGED")
	owner[FIELD]=next
	return true

static func _remaining_ru(n: int,forms: Array) -> String:
	var tens := n%100
	var digit := n%10
	var index := 2 if tens>=11 and tens<=14 else 0 if digit==1 else 1 if digit>=2 and digit<=4 else 2
	return "%d %s"%[n,str(forms[index])]

static func bio_clause(c: Dictionary,person: Dictionary,day: int,language: String) -> String:
	var id := str(person.get("id",""))
	var row := npc_view(c,person,id,day)
	if row.is_empty() or int(row["progress"])<0 or int(row["progress"])>=int(row["target"]): return ""
	var remaining := int(row["target"])-int(row["progress"])
	var ru := language=="ru"
	match str(row["kind"]):
		"TOP1": return "Цель — первое место HLTV." if ru else "Goal: HLTV number one."
		"TOP20": return ("Цель — ещё "+_remaining_ru(remaining,["попадание","попадания","попаданий"])+" в годовой TOP 20.") if ru else ("Goal: %d more annual TOP 20 finish%s."%[remaining,"" if remaining==1 else "es"])
		"TITLES": return ("Цель — выиграть ещё "+_remaining_ru(remaining,["турнир","турнира","турниров"])+".") if ru else ("Goal: win %d more tournament%s."%[remaining,"" if remaining==1 else "s"])
		"T1_TITLES": return ("Цель — ещё "+_remaining_ru(remaining,["титул","титула","титулов"])+" Tier 1.") if ru else ("Goal: %d more Tier 1 title%s."%[remaining,"" if remaining==1 else "s"])
		"MVP": return ("Цель — ещё %d MVP." if ru else "Goal: %d more MVP awards.")%remaining
		"AIM_CUPS": return ("Цель — выиграть ещё "+_remaining_ru(remaining,["кубок","кубка","кубков"])+" AIM HUB.") if ru else ("Goal: win %d more AIM HUB cup%s."%[remaining,"" if remaining==1 else "s"])
		"AIM_WINS": return ("Цель — ещё "+_remaining_ru(remaining,["победа","победы","побед"])+" в дуэлях.") if ru else ("Goal: %d more duel wins."%remaining)
		"DM_MINUTES": return ("Цель — ещё "+_remaining_ru(remaining,["минута","минуты","минут"])+" DM.") if ru else ("Goal: %d more DM minutes."%remaining)
	return ""
