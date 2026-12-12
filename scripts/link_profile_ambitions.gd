extends RefCounted

# Public personal goals. Voluntary mode interest reads these records;
# skill, eligibility, rewards and outcomes still come from real activities.
const Identity = preload("res://scripts/identity_link.gd")
const Catalog = preload("res://scripts/link_profile_catalog_voice.gd")
const Connections = preload("res://scripts/link_faceit_connections.gd")
const FIELD := "profile_ambition"
const HISTORY := "profile_ambition_history"
const HISTORY_LIMIT := 6
const NEXT_GOAL_DELAY := 28
const RECONSIDER_DAYS := 365
const PRACTICE_RECONSIDER_DAYS := 60
const COMPETITIVE_RECONSIDER_DAYS := 120
const TARGETS := {"TOP1":[1],"TOP20":[1,2],"TITLES":[1,2,3],"T1_TITLES":[1,2],"MVP":[1,2],"AIM_CUPS":[1,2,3],"AIM_WINS":[25,50,100],"DM_MINUTES":[300,600,1200],"DM_KILLS":[500,1000,2500],"AIM_DUELS":[50,100,200],"TOP5":[1,2],"FACEIT_WINS":[25,50,100]}
const SPECIAL_GOALS := {"s1mple":"TOP1","donk":"T1_TITLES","m0nesy":"T1_TITLES","zywoo":"T1_TITLES","niko":"T1_TITLES","karrigan":"TITLES","jame":"TITLES","ropz":"T1_TITLES","apex":"T1_TITLES","fallen":"TITLES"}

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _count(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or float(value)!=floorf(float(value)) or float(value)<0 or float(value)>1000000000: return -1
	return int(value)

# Use the already-built ownership snapshot in weekly simulation. No per-NPC
# global scan. The human uses the explicitly selected public active slot.
static func faceit_evidence(c: Dictionary,person: Dictionary,id: String,snapshot: Dictionary) -> Dictionary:
	if snapshot.is_empty() or not snapshot.get("issues",[]).is_empty(): return {}
	var uid := ""
	var slot := id
	var raw: Dictionary={}
	if id=="you":
		var inventory := _dict(c.get("faceit_accounts",{}))
		slot=str(inventory.get("active",""))
		var account := _dict(_dict(inventory.get("own",{})).get(slot))
		if account.get("owner")!="you" or not Connections.own_public(account) or Identity.player_author(_dict(c.get("link_channels",{}))).is_empty(): return {}
		uid=str(account.get("account_uid",""))
		raw=c
	else:
		if person.get("id")!=id or person.has("retired_day") or bool(person.get("retired",false)) or not Connections.npc_connected(person) or Identity.npc_identity(person,id).is_empty(): return {}
		uid=Connections.primary_uid(person)
		raw=_dict(person.get("faceit_account_payload",{}))
		if raw.is_empty(): raw=_dict(person.get("faceit_result_totals",{}))
	if uid.is_empty() or snapshot.get("conflicts",{}).has(uid): return {}
	var claim := _dict(_dict(snapshot.get("accounts",{})).get(uid))
	if claim.get("owner_id")!=id or claim.get("holder_id")!=id or claim.get("slot")!=slot or bool(claim.get("loan",false)): return {}
	var wins := _count(raw.get("wins"))
	return {"uid":uid,"wins":wins} if wins>=0 else {}

static func counter(c: Dictionary,id: String,kind: String,evidence: Dictionary={}) -> int:
	if Identity.uid_for(id).is_empty() or not TARGETS.has(kind): return -1
	if kind=="FACEIT_WINS": return _count(evidence.get("wins")) if not str(evidence.get("uid","")).is_empty() else -1
	if kind in ["DM_MINUTES","DM_KILLS"]:
		var profiles := _dict(_dict(c.get("cybershoke",{})).get("career_profiles",{}))
		if not profiles.has(id): return 0
		var total: Variant=_dict(profiles[id]).get("total")
		return _count(total[0 if kind=="DM_MINUTES" else 1]) if total is Array and total.size()>=4 else -1
	if kind in ["AIM_CUPS","AIM_WINS","AIM_DUELS"]:
		var aim := _dict(c.get("aim_hub",{}))
		var stats := aim if id=="you" else _dict(_dict(aim.get("npc_stats",{})).get(id,{}))
		return _count(stats.get(("titles" if id=="you" else "cup_titles") if kind=="AIM_CUPS" else "played" if kind=="AIM_DUELS" else "wins",0))
	var honors := _dict(_dict(_dict(c.get("annual_awards",{})).get("honors",{})).get(id,{}))
	var key: String={"TOP1":"number_one","TOP20":"top20","TOP5":"top5","TITLES":"titles","T1_TITLES":"t1_titles","MVP":"mvps"}[kind]
	return _count(honors.get(key,0))

static func _valid(row: Variant,today: int) -> bool:
	if not row is Dictionary or row.get("version")!=1 or not TARGETS.has(row.get("kind")): return false
	var start := _count(row.get("started"))
	var base := _count(row.get("base"))
	var target := _count(row.get("target"))
	return start>=1 and start<=today and base>=0 and target in TARGETS[row["kind"]] and (row["kind"]!="FACEIT_WINS" or not str(row.get("account_uid","")).is_empty())

static func _progress(c: Dictionary,id: String,row: Dictionary,evidence: Dictionary={}) -> int:
	if row["kind"]=="FACEIT_WINS" and row.get("account_uid")!=evidence.get("uid"): return -1
	var value := counter(c,id,str(row["kind"]),evidence)
	if value<int(row["base"]): return -1
	return mini(int(row["target"]),value-int(row["base"]))

static func _new_goal(c: Dictionary,id: String,kind: String,target: int,day: int,evidence: Dictionary={}) -> Dictionary:
	if not TARGETS.has(kind) or not target in TARGETS[kind]: return {}
	var base := counter(c,id,kind,evidence)
	if base<0: return {}
	var row := {"version":1,"kind":kind,"target":target,"base":base,"started":day,"reviewed":day,"completed":0,"last_progress":0,"progress_day":day}
	if kind=="FACEIT_WINS": row["account_uid"]=evidence["uid"]
	return row

static func _archive(owner: Dictionary,row: Dictionary,progress: int,day: int,outcome: String) -> void:
	var record := {"kind":row["kind"],"target":int(row["target"]),"progress":progress,"started":int(row["started"]),"ended":day,"outcome":outcome}
	if row["kind"]=="FACEIT_WINS": record["account_uid"]=row["account_uid"]
	var rows: Array=[record]
	var old: Variant=owner.get(HISTORY,[])
	if old is Array:
		for entry in old:
			if rows.size()>=HISTORY_LIMIT: break
			if entry is Dictionary: rows.append(entry)
	owner[HISTORY]=rows

static func _select(c: Dictionary,person: Dictionary,day: int,previous: String="",evidence: Dictionary={}) -> Dictionary:
	var id := str(person.get("id",""))
	var record := Catalog.profile(person)
	var category := str(record.get("category",person.get("npc_category","")))
	var club := str(person.get("career_life",{}).get("club",""))
	var role := str(person.get("role",record.get("role","RIFLER"))).to_upper()
	var profile_id := str(record.get("id",""))
	var signature := int(Catalog.PRO_SIGNATURES.get(profile_id,posmod((id+"/ambition-signature-v2").hash(),512)))
	var aim := maxi(0,counter(c,id,"AIM_DUELS"))
	var dm := maxi(0,counter(c,id,"DM_MINUTES"))
	var titles := maxi(0,counter(c,id,"TITLES"))
	var top := maxi(0,counter(c,id,"TOP20"))
	var elite := top>0 or titles>=3
	# All physical identities have attainable practice options. Club and
	# achievement evidence unlock a more ambitious competition portfolio.
	var pool: Array=["AIM_DUELS","AIM_WINS","DM_MINUTES","DM_KILLS"]
	if aim>=25 or category=="STREAMER": pool.append("AIM_CUPS")
	if aim>=100: pool.append("AIM_WINS")
	if dm>=300: pool.append("DM_KILLS")
	if role in ["AWP","AWPER","ENTRY"]: pool.append("AIM_DUELS")
	if not evidence.is_empty():
		pool.append("FACEIT_WINS")
		if club.is_empty(): pool.append("FACEIT_WINS")
	if not club.is_empty():
		pool.append_array(["TITLES","TITLES","MVP","TOP20"])
		if elite or category=="PRO": pool.append_array(["T1_TITLES","TOP5"])
		if elite: pool.append("TOP1")
	elif category in ["PRO","VETERAN","COMPETITIVE"] and titles>0:
		pool.append("TITLES")
	var special := str(SPECIAL_GOALS.get(str(record.get("name","")).to_lower(),""))
	var kind := special if previous.is_empty() and not special.is_empty() else ""
	# Explicit individual authored ambitions remain aspirations, not evidence
	# that a real-world player has already attained the result in this save.
	if kind.is_empty():
		var candidates: Array=[]
		for option in pool:
			if option!=previous and counter(c,id,str(option),evidence)>=0: candidates.append(option)
		if candidates.is_empty(): return {}
		kind=str(candidates[posmod(signature+(id+"/ambition/"+str(day)+"/"+previous).hash(),candidates.size())])
	var options: Array=TARGETS[kind]
	var tier := posmod(signature+(id+"/ambition-target/"+kind+"/"+str(day)).hash(),options.size())
	if kind=="FACEIT_WINS" and int(evidence.get("wins",0))<50: tier=0
	elif kind in ["AIM_WINS","AIM_DUELS","AIM_CUPS"] and aim<50: tier=0
	elif kind in ["DM_MINUTES","DM_KILLS"] and dm<300: tier=0
	elif kind in ["TITLES","T1_TITLES","MVP"] and titles==0: tier=0
	return _new_goal(c,id,kind,int(options[tier]),day,evidence)

# Called once in the existing staggered weekly review, even when a fresh
# biography is not due. No per-frame work or global archive scans.
static func review(c: Dictionary,person: Dictionary,day: int,evidence: Dictionary={}) -> void:
	if day<1 or person.is_read_only() or not Identity.npc_author(str(person.get("id","")),person).has("link_uid"): return
	if not Identity.initialize_npc(person): return
	var owner: Dictionary=person[Identity.FIELD]
	if owner.is_read_only(): return
	var id := str(person["id"])
	var raw: Variant=owner.get(FIELD,{})
	if raw is Dictionary and _count(raw.get("started"))>day: return
	if not _valid(raw,day):
		var fresh := _select(c,person,day,"",evidence)
		if not fresh.is_empty(): owner[FIELD]=fresh
		return
	var row: Dictionary=raw
	if _count(row.get("reviewed",0))>=day: return
	var progress := _progress(c,id,row,evidence)
	if progress<0:
		# An account-bound goal cannot follow an account to a new owner. Give
		# a disconnected goal a grace period, then choose a person-local one.
		if row["kind"]=="FACEIT_WINS" and day-maxi(int(row.get("reviewed",row["started"])),int(row["started"]))>=NEXT_GOAL_DELAY:
			var replacement := _select(c,person,day,"FACEIT_WINS",{})
			if not replacement.is_empty(): owner[FIELD]=replacement
		return
	row["reviewed"]=day
	if not row.has("last_progress") or progress>int(row["last_progress"]):
		row["last_progress"]=progress
		row["progress_day"]=day
	var complete := _count(row.get("completed",0))
	if progress>=int(row["target"]):
		if complete<=0:
			row["completed"]=day
			return
		if day-complete<NEXT_GOAL_DELAY: return
		var next := _select(c,person,day,str(row["kind"]),evidence)
		if next.is_empty(): return
		_archive(owner,row,progress,day,"ACHIEVED")
		owner[FIELD]=next
	elif complete<=0 and day-int(row.get("progress_day",row["started"]))>=_reconsider_days(str(row["kind"])):
		var next := _select(c,person,day,str(row["kind"]),evidence)
		if next.is_empty(): return
		_archive(owner,row,progress,day,"RECONSIDERED")
		owner[FIELD]=next

# Ordinary practice goals can become obsolete sooner than yearly HLTV or
# title ambitions. Archive real progress, never mark an abandoned goal won.
static func _reconsider_days(kind: String) -> int:
	if kind in ["AIM_DUELS","AIM_WINS","DM_MINUTES","DM_KILLS"]: return PRACTICE_RECONSIDER_DAYS
	if kind in ["AIM_CUPS","FACEIT_WINS"]: return COMPETITIVE_RECONSIDER_DAYS
	return RECONSIDER_DAYS

static func view(c: Dictionary,owner: Dictionary,id: String,today: int,evidence: Dictionary={}) -> Dictionary:
	var raw: Variant=owner.get(FIELD,{})
	if not _valid(raw,today): return {}
	var row: Dictionary=raw
	var out := row.duplicate()
	out["progress"]=_progress(c,id,row,evidence)
	return out

static func npc_view(c: Dictionary,person: Dictionary,id: String,today: int,evidence: Dictionary={}) -> Dictionary:
	if Identity.npc_identity(person,id).is_empty(): return {}
	return view(c,_dict(person.get(Identity.FIELD,{})),id,today,evidence)

static func history(owner: Dictionary,today: int,public_uid: String="") -> Array:
	var result: Array=[]
	var raw: Variant=owner.get(HISTORY,[])
	if not raw is Array: return result
	for row in raw.slice(0,HISTORY_LIMIT):
		if not row is Dictionary or not TARGETS.has(row.get("kind")) or not row.get("outcome") in ["ACHIEVED","RECONSIDERED","CHANGED"]: continue
		if row["kind"]=="FACEIT_WINS" and (public_uid.is_empty() or row.get("account_uid")!=public_uid): continue
		var started := _count(row.get("started"))
		var ended := _count(row.get("ended"))
		var progress := _count(row.get("progress"))
		var target := _count(row.get("target"))
		if started<1 or ended<started or ended>today or not target in TARGETS[row["kind"]] or progress<0 or progress>target: continue
		if row["outcome"]=="ACHIEVED" and progress!=target: continue
		result.append(row)
	return result

# Human chooses goals manually; exactly the same evidence and target options.
static func set_player(c: Dictionary,owner: Dictionary,kind: String,target: int,day: int,evidence: Dictionary={}) -> bool:
	if day<1 or owner.is_read_only() or Identity.player_author(owner).is_empty(): return false
	var next := _new_goal(c,"you",kind,target,day,evidence)
	if next.is_empty(): return false
	var prior := view(c,owner,"you",day,evidence)
	if not prior.is_empty():
		var progress := int(prior["progress"])
		if progress<0 and prior["kind"]!="FACEIT_WINS": return false
		if prior["kind"]==kind and prior.get("account_uid","")==next.get("account_uid","") and progress>=0 and int(prior["target"])==target and progress<target: return false
		if progress>=0: _archive(owner,prior,progress,day,"ACHIEVED" if progress>=int(prior["target"]) else "CHANGED")
	owner[FIELD]=next
	return true

static func _remaining_ru(n: int,forms: Array) -> String:
	var tens := n%100
	var digit := n%10
	var index := 2 if tens>=11 and tens<=14 else 0 if digit==1 else 1 if digit>=2 and digit<=4 else 2
	return "%d %s"%[n,str(forms[index])]

static func bio_clause(c: Dictionary,person: Dictionary,day: int,language: String,evidence: Dictionary={}) -> String:
	var id := str(person.get("id",""))
	var row := npc_view(c,person,id,day,evidence)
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
		"FACEIT_WINS": return ("Цель — ещё "+_remaining_ru(remaining,["победа","победы","побед"])+" на FACEIT.") if ru else ("Goal: %d more FACEIT wins."%remaining)
		"DM_KILLS": return ("Цель — ещё "+_remaining_ru(remaining,["убийство","убийства","убийств"])+" в DM.") if ru else ("Goal: %d more DM kills."%remaining)
		"AIM_DUELS": return ("Цель — сыграть ещё "+_remaining_ru(remaining,["дуэль","дуэли","дуэлей"])+".") if ru else ("Goal: play %d more duels."%remaining)
		"TOP5": return ("Цель — ещё "+_remaining_ru(remaining,["попадание","попадания","попаданий"])+" в TOP 5 HLTV.") if ru else ("Goal: %d more annual HLTV TOP 5 finish(es)."%remaining)
	return ""
