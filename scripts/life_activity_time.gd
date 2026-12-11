extends RefCounted
# Per physical person, absolute game-clock minutes. Half-open intervals.
# Result settlement records actual duration, never adds fabricated matches.
const Score = preload("res://scripts/match_score_rules.gd")
const NONE := -2147483648
const FIXTURE_TIME := 1080
const PREP_START := 960
const TRAIN_MINUTES := 30

static func stamp(day: int, minute: int) -> int:
	return (day-1)*1440+minute

static func map_minutes(rounds: int) -> int:
	return 10+maxi(1,rounds)*Score.ROUND_MINUTES

static func entries(p: Dictionary) -> Array:
	var value: Variant=p.get("life_intervals",[])
	return value if value is Array else []

static func status(p: Dictionary,day: int,minute: int) -> String:
	var at:=stamp(day,minute)
	for row in entries(p):
		if row is Dictionary and at>=int(row.get("start",NONE)) and at<int(row.get("end",NONE)):
			return str(row.get("kind","TRAINING"))
	return ""

static func latest_end(p: Dictionary) -> int:
	var end:=NONE
	for row in entries(p):
		if row is Dictionary: end=maxi(end,int(row.get("end",NONE)))
	return end

static func reserve(p: Dictionary,day: int,minute: int,duration: int,kind: String) -> void:
	if p.is_empty() or duration<=0: return
	var start:=stamp(day,minute)
	var end:=start+duration
	var kept: Array=[]
	for row in entries(p):
		if not row is Dictionary or int(row.get("end",NONE))<=start-1440: continue
		# Idempotent writes if the same settled action is observed again.
		if int(row.get("start",NONE))==start and int(row.get("end",NONE))==end and str(row.get("kind",""))==kind: return
		kept.append(row)
	kept.append({"start":start,"end":end,"kind":kind})
	p["life_intervals"]=kept

# Use actual engine timestamps, never estimate a historical start.
static func record_elapsed(p: Dictionary,start: int,end: int,kind: String) -> void:
	if start==NONE or end<=start or end-start>1440: return
	var day:=floori(float(start)/1440.0)+1
	reserve(p,day,posmod(start,1440),end-start,kind)

static func clip_span(day: int,start: int,end: int) -> Vector2i:
	if start==NONE or end<=start: return Vector2i.ZERO
	var origin:=stamp(day,0)
	var left:=maxi(0,start-origin)
	var right:=mini(1440,end-origin)
	return Vector2i(left,right) if left<right else Vector2i.ZERO

static func blocks(p: Dictionary,day: int) -> Array:
	var start:=stamp(day,0)
	var result: Array=[]
	for row in entries(p):
		if not row is Dictionary: continue
		var left:=maxi(0,int(row.get("start",NONE))-start)
		var right:=mini(1440,int(row.get("end",NONE))-start)
		if left<right: result.append(Vector2i(left,right))
	return result
