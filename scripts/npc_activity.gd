extends RefCounted

const Data = preload("res://scripts/game_data.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Form = preload("res://scripts/player_form.gd")
const CAPS := {"T1": [2, 8], "T2": [3, 12], "T3": [4, 17], "STREAMER": [5, 25], "GRINDER": [6, 32], "TALENT": [5, 23], "CASUAL": [3, 12], "VETERAN": [2, 5]}
static var tiers: Dictionary = {}

static func category(p: Dictionary) -> String:
	var club := str(p.get("career_life", {}).get("club", ""))
	if not club.is_empty():
		if tiers.is_empty():
			for division in Data.scene_rosters():
				for team in division["teams"]:
					tiers[str(team["tag"])] = str(division["tier"])
		return str(tiers.get(club, "T3"))
	if str(p.get("npc_category", "")) == "STREAMER" or bool(p.get("streamer_pack", false)):
		return "STREAMER"
	var age := int(p.get("development", {}).get("age", 23))
	if age >= 32:
		return "VETERAN"
	if age <= 20 and float(p.get("skill", 0.0)) >= 60.0:
		return "TALENT"
	return "GRINDER" if absi(str(p.get("id","")).hash()) % 100 < 18 else "CASUAL"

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

static func club_day(c: Dictionary, p: Dictionary, day: int) -> bool:
	var club := str(p.get("career_life",{}).get("club",""))
	if club.is_empty():
		return false
	var cups: Dictionary = c.get("tournaments",{})
	# Conservative reserve: no FACEIT on a cup's opening day for contracted players.
	if day == int(cups.get("next_start",-1)):
		return true
	for event in cups.get("events",[]):
		if event is Dictionary and club in event.get("teams",[]):
			var stage := day-int(event.get("start",-100))
			if stage >= 0 and stage <= 3:
				return true
	return false

# Fictional, stable individual queue schedules with overnight wraparound.
static func chronotype(p: Dictionary) -> String:
	var kind := category(p)
	if kind in ["T1","T2","T3"]:
		return "PRO"
	var roll := posmod((str(p.get("id",""))+"/chronotype-v1").hash(),100)
	var night_share := 40 if kind in ["GRINDER","STREAMER"] else (25 if kind=="TALENT" else (10 if kind=="VETERAN" else 20))
	if roll<night_share:
		return "NIGHT"
	if roll<night_share+25:
		return "MORNING"
	return "DAY"

static func schedule(p: Dictionary, day: int) -> Vector2i:
	var kind := category(p)
	if day==1 and str(p.get("id","")) in ["npc_0000","npc_0001","npc_0002","npc_0003"] and not kind in ["T1","T2","T3"]:
		return Vector2i(8*60,22*60)
	var mode := chronotype(p)
	var shift := posmod((str(p.get("id",""))+"/queue-shift-v1").hash(),3)
	match mode:
		"PRO":
			return Vector2i(17*60,22*60)
		"NIGHT":
			return Vector2i((19+shift)*60,(4+shift)*60)
		"MORNING":
			return Vector2i((5+shift)*60,(15+shift)*60)
		_:
			return Vector2i((10+_roll(p,day,"start")%7)*60,22*60 if kind in ["CASUAL","VETERAN"] else 1350)

static func scheduled_at(p: Dictionary, day: int, minute: int) -> bool:
	var window := schedule(p,day)
	var at := posmod(minute,1440)
	if window.x>window.y:
		return at>=window.x or at<window.y
	return at>=window.x and at<window.y

static func can_play(c: Dictionary, p: Dictionary, day: int, minute: int, background: bool = false) -> bool:
	if p.is_empty() or bool(p.get("retired",false)) or c.get("npc_generations",{}).get("retired",{}).has(str(p.get("id",""))):
		return false
	var kind := category(p)
	if count(p,day) >= daily_limit(p,day) or week_count(p,day) >= int(CAPS[kind][1]):
		return false
	if club_day(c,p,day) or float(Form.ensure(p)["fatigue"]) >= 60.0:
		return false
	if background:
		return true
	if not scheduled_at(p,day,minute):
		return false
	return (day-1)*1440+minute >= int(ledger(p)["until"])

static func can_account(c: Dictionary, id: String, day: int, minute: int) -> bool:
	return can_play(c,Accounts.owner(c,id),day,minute)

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
