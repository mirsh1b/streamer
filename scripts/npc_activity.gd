extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Form = preload("res://scripts/player_form.gd")
const CAPS := {"T1": [2, 8], "T2": [3, 12], "T3": [4, 17], "STREAMER": [5, 25], "GRINDER": [6, 32], "TALENT": [5, 23], "CASUAL": [3, 12], "VETERAN": [2, 5], "SEMI_PRO": [4, 18], "STUDENT": [3, 12]}
static var tiers: Dictionary = {}
static var division_tags: Dictionary = {}
const CUP_NAMES := {"T3":"Challenger Cup","T2":"Masters Cup","T1":"Premier Cup"}
const CUP_DAYS := 4
const CUP_INTERVAL := 14

static func _load_clubs() -> void:
	if not division_tags.is_empty():
		return
	for division in Data.scene_rosters():
		var tags: Array = []
		for team in division["teams"]:
			var tag := str(team["tag"])
			tiers[tag] = str(division["tier"])
			tags.append(tag)
		division_tags[str(division["tier"])] = tags

static func entrants(teams: Array, edition: int) -> Array:
	var tags: Array = []
	if teams.is_empty():
		return tags
	var offset := posmod((edition-1)*3,teams.size())
	for i in range(mini(3,teams.size())):
		var team = teams[(offset+i)%teams.size()]
		tags.append(str(team["tag"]) if team is Dictionary else str(team))
	return tags

static func category(p: Dictionary) -> String:
	var club := str(p.get("career_life", {}).get("club", ""))
	if not club.is_empty():
		_load_clubs()
		return str(tiers.get(club, "T3"))
	if str(p.get("npc_category", "")) == "STREAMER" or bool(p.get("streamer_pack", false)):
		return "STREAMER"
	var age := int(p.get("development", {}).get("age", 23))
	if not str(p.get("career_life",{}).get("mix","")).is_empty():
		return "SEMI_PRO"
	if age >= 32:
		return "VETERAN"
	if age <= 20 and float(p.get("skill", 0.0)) >= 60.0:
		return "TALENT"
	if str(p.get("npc_category",""))=="GRINDER" or absi(str(p.get("id","")).hash()) % 100 < 18:
		return "GRINDER"
	return "STUDENT" if age<21 else "CASUAL"

static func _roll(p: Dictionary, day: int, salt: String) -> int:
	return absi(("%s/%d/%s" % [p.get("id",""), day, salt]).hash()) % 100

# One physical person owns the ledger, not the FACEIT account. Retain two
# weeks so a map crossing midnight never resets another day's usage.
static func ledger(p: Dictionary) -> Dictionary:
	var s: Dictionary = p.get("npc_activity", {}) if p.get("npc_activity", {}) is Dictionary else {}
	if not s.get("days") is Dictionary:
		s["days"] = {}
	if not s.get("weeks") is Dictionary:
		s["weeks"] = {}
	if not (s.get("until") is int or s.get("until") is float):
		s["until"] = 0
	p["npc_activity"] = s
	return s

static func week(day: int) -> int:
	return floori(float(maxi(1,day)-1)/7.0)

static func daily_limit(p: Dictionary, day: int) -> int:
	var kind := category(p)
	var cap: int = CAPS[kind][0]
	var roll := _roll(p,day,"quota")
	var off := 35 if kind in ["T1","VETERAN"] else (20 if kind in ["T2","CASUAL"] else 10)
	if roll < off:
		return 1 if day == 1 and str(p.get("id","")) in ["npc_0000","npc_0001","npc_0002","npc_0003"] else 0
	return 1 + floori(float((roll-off)*cap)/float(100-off))

static func count(p: Dictionary, day: int) -> int:
	return int(ledger(p)["days"].get(str(day),0))

static func week_count(p: Dictionary, day: int) -> int:
	return int(ledger(p)["weeks"].get(str(week(day)),0))

# The complete event is reserved, including group-stage off-days and
# the final day. Archives also cover queries during clock catch-up.
static func tournament(c: Dictionary, p: Dictionary, day: int) -> String:
	var club := str(p.get("career_life",{}).get("club",""))
	if club.is_empty():
		return ""
	var cups: Dictionary = c.get("tournaments",{})
	for event in cups.get("events",[])+cups.get("archive",[]):
		if event is Dictionary and club in event.get("teams",[]):
			var stage := day-int(event.get("start",-100))
			if stage>=0 and stage<CUP_DAYS:
				return str(event.get("name","Club tournament"))
	var upcoming := int(cups.get("next_start",-1))
	if upcoming>0 and day>=upcoming:
		var cycle := floori(float(day-upcoming)/CUP_INTERVAL)
		var stage := (day-upcoming)%CUP_INTERVAL
		if stage<CUP_DAYS:
			_load_clubs()
			var tier := str(tiers.get(club,""))
			if club in entrants(division_tags.get(tier,[]),int(cups.get("edition",0))+1+cycle):
				return str(CUP_NAMES.get(tier,"Club tournament"))
	return ""

static func club_day(c: Dictionary, p: Dictionary, day: int) -> bool:
	return not tournament(c,p,day).is_empty()

static func amateur_day(p: Dictionary, day: int) -> bool:
	return day%7==0 and not str(p.get("career_life",{}).get("mix","")).is_empty() and str(p.get("career_life",{}).get("club","")).is_empty()

static func commitment(c: Dictionary, p: Dictionary, day: int, minute: int = 0, background: bool = false) -> String:
	if club_day(c,p,day):
		return "IN TOURNAMENT"
	if amateur_day(p,day):
		return "TEAM MATCH DAY"
	if not background and minute>=21*60:
		if club_day(c,p,day+1):
			return "PREPARING FOR TOURNAMENT"
		if amateur_day(p,day+1):
			return "TEAM MATCH DAY"
	return ""

static func commitment_for(c: Dictionary, id: String, day: int, minute: int = 0, background: bool = false) -> String:
	var result := commitment(c,Accounts.owner(c,id),day,minute,background)
	return "PLAYER BUSY" if not result.is_empty() and Accounts.owner_id(id)!=id else result

static func training_today(c: Dictionary, p: Dictionary, day: int) -> bool:
	if not commitment(c,p,day,0,true).is_empty():
		return false
	var kind := category(p)
	var chance: int = {"T1":82,"T2":75,"T3":68,"SEMI_PRO":64,"TALENT":72,"GRINDER":54,"STREAMER":38,"STUDENT":34,"CASUAL":24,"VETERAN":22}[kind]
	return _roll(p,day,"training")<chance

static func routine_status(c: Dictionary, p: Dictionary, day: int, minute: int, background: bool = false) -> String:
	if p.is_empty():
		return "OFFLINE"
	if p.has("retired_day") or bool(p.get("retired",false)) or c.get("npc_generations",{}).get("retired",{}).has(str(p.get("id",""))):
		return "RETIRED"
	var reserved := commitment(c,p,day,minute,background)
	if not reserved.is_empty():
		return reserved
	var kind := category(p)
	if float(Form.ensure(p)["fatigue"])>=60.0:
		return "RECOVERING"
	if not background:
		var hour := float(minute)/60.0
		var wake := 8 if kind in ["T1","T2","T3","STUDENT","CASUAL"] else 10
		var end := 23 if kind in ["T1","T2","T3","CASUAL","STUDENT","VETERAN"] else 24
		if hour<wake:
			return "SLEEPING"
		if hour>=end:
			return "OFFLINE"
		if kind=="STUDENT" and (day-1)%7<5 and hour<15:
			return "AT SCHOOL"
		if kind=="CASUAL" and (day-1)%7<5 and hour<17:
			return "AT WORK"
		if training_today(c,p,day) and hour>=11 and hour<(17 if kind in ["T1","T2","T3"] else 13):
			return "TEAM PRACTICE" if kind in ["T1","T2","T3","SEMI_PRO"] else "TRAINING"
		var start := 17.0 if kind in ["T1","T2","T3"] else 10.0+float(_roll(p,day,"start")%7)
		if hour<start:
			return "STREAMING" if kind=="STREAMER" else "OFFLINE"
		if (day-1)*1440+minute<int(ledger(p)["until"]):
			return "ON BREAK"
	if daily_limit(p,day)==0:
		return "DAY OFF"
	if count(p,day)>=daily_limit(p,day) or week_count(p,day)>=int(CAPS[kind][1]):
		return "FACEIT LIMIT REACHED"
	return "ONLINE"

static func can_play(c: Dictionary, p: Dictionary, day: int, minute: int, background: bool = false) -> bool:
	return routine_status(c,p,day,minute,background)=="ONLINE"

static func can_account(c: Dictionary, id: String, day: int, minute: int) -> bool:
	return can_play(c,Accounts.owner(c,id),day,minute)

static func public_status(c: Dictionary, id: String, day: int, minute: int) -> String:
	var result := routine_status(c,Accounts.owner(c,id),day,minute)
	return "PLAYER BUSY" if Accounts.owner_id(id)!=id and result in ["IN TOURNAMENT","PREPARING FOR TOURNAMENT","TEAM MATCH DAY","TEAM PRACTICE"] else result

static func record(p: Dictionary, day: int, minute: int, background: bool = false) -> void:
	var s := ledger(p)
	var key := str(day)
	var wk := str(week(day))
	s["days"][key] = int(s["days"].get(key,0))+1
	s["weeks"][wk] = int(s["weeks"].get(wk,0))+1
	if not background:
		s["until"] = maxi(int(s["until"]),(day-1)*1440+minute+15+_roll(p,day+count(p,day),"break")%76)
	for old in s["days"].keys():
		if int(old)<day-14:
			s["days"].erase(old)
	for old in s["weeks"].keys():
		if int(old)<week(day)-2:
			s["weeks"].erase(old)
