extends RefCounted
# Fictional persistent behavioural profile. No diagnosis or claim about the
# private habits of a real person. Identity preferences survive account swaps.
const Dates=preload("res://scripts/career_dates.gd")
const Form=preload("res://scripts/player_form.gd")

static func roll(p: Dictionary,salt: String,modulo: int=101) -> int:
	var x:=("%s/life-v1/%s"%[str(p.get("id","you")),salt]).hash() & 0xffffffff
	x=((x^(x>>16))*0x45d9f3b)&0xffffffff
	x=((x^(x>>16))*0x45d9f3b)&0xffffffff
	return posmod(x^(x>>16),maxi(1,modulo))

static func interest_trait(p: Dictionary,mode: String) -> float:
	# A broad range, not a match-count target. Independent interests allow
	# someone to enjoy both practice and ranked or neither.
	return 0.60+0.008*float(roll(p,mode))

static func discipline(p: Dictionary) -> float:
	return 0.60+0.008*float(roll(p,"DISCIPLINE"))

# Explicit fictional calendar breaks: existing started events are never
# cancelled. New cups begin only when all their dates are outside the break.
static func offseason(day: int) -> bool:
	var d:=Dates.date(day)
	var month:=int(d["month"])
	var date:=int(d["day"])
	return (month==12 and date>=23) or (month==1 and date<=7) or (month==7 and date>=8 and date<=21)

static func cup_start(day: int) -> int:
	var start:=day+posmod(3-Dates.weekday(day),7)
	while offseason(start) or offseason(start+1) or offseason(start+2) or offseason(start+3):
		start+=7
	return start

static func mode(p: Dictionary,day: int) -> String:
	var data: Dictionary=p.get("life_phase_v1",{})
	if int(data.get("day",0))!=day: return "NORMAL"
	return str(data.get("mode","NORMAL"))

static func factor(p: Dictionary,day: int,activity: String) -> float:
	if day<=1: return 1.0
	var base:=interest_trait(p,activity)
	if activity=="TRAIN": base*=discipline(p)
	match mode(p,day):
		"RECOVERY": return base*(0.35 if activity=="FACEIT" else 0.50)
		"VACATION": return base*0.40
		"OFFSEASON": return base*(1.15 if activity=="FACEIT" else 0.85)
		"FREE_AGENT","BENCH": return base*(1.15 if activity=="FACEIT" or activity=="TRAIN" else 1.0)
		"COMPETITION": return base*(0.85 if activity=="FACEIT" else 1.10)
	return base

static func update(p: Dictionary,day: int,club: String,bench: bool,competitive: bool) -> void:
	var old: Dictionary=p.get("life_phase_v1",{})
	if int(old.get("day",0))==day and str(old.get("club",""))==club and bool(old.get("bench",false))==bench: return
	var condition:=Form.ensure(p)
	var mode_now:="NORMAL"
	var until:=day
	var formerly_pro:=bool(old.get("ever_pro",false)) or not club.is_empty()
	if Form.strain(condition)>=35.0 and float(condition["fatigue"])>=45.0 or (str(old.get("mode",""))=="RECOVERY" and Form.strain(condition)>=22.0):
		mode_now="RECOVERY"
	elif str(old.get("mode",""))=="VACATION" and day<=int(old.get("until",0)) and (club.is_empty() or offseason(day)):
		mode_now="VACATION"
		until=int(old["until"])
	elif (club.is_empty() or offseason(day)) and roll(p,"holiday/%d"%day,1000)<4:
		mode_now="VACATION"
		until=day+1+roll(p,"holiday-length/%d"%day,4)
	elif not club.is_empty():
		mode_now="OFFSEASON" if offseason(day) else ("BENCH" if bench else ("COMPETITION" if competitive else "SEASON"))
	elif formerly_pro or (competitive and interest_trait(p,"TEAM")>=1.0): mode_now="FREE_AGENT"
	p["life_phase_v1"]={"day":day,"mode":mode_now,"since":int(old.get("since",day)) if str(old.get("mode",""))==mode_now else day,"until":until,"club":club,"bench":bench,"ever_pro":formerly_pro}
