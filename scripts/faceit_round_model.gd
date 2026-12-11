extends RefCounted

const VERSION := 4
const WARMUP_POLICY := 3
const WARMUP_MAX := 2.0
const WARMUP_WINDOW := 100
const TACTICS := ["BALANCED","FAST","DEFAULT"]

static func cohesion(communication: float, chemistry: float) -> float:
	return clampf(0.5+communication/200.0+(chemistry-50.0)*0.0025,0.2,0.9)

static func captain_quality(players: Array, board: Array, side: int) -> float:
	for i in range(side*5,side*5+5):
		if board[i]["role"]=="IGL":
			var p: Dictionary=players[i]
			var a: Dictionary=p["development"]["attributes"]
			return clampf((float(p["role_skill"])*0.4+float(a["game_sense"])*0.35+float(a["communication"])*0.25)/100.0,0.0,1.0)
	return 0.34

static func choose_tactic(quality: float, ct: bool, rifles: int, enemy_rifles: int, utility: int, draw: float, fallback: String) -> String:
	# Good callers exploit their available equipment; bad callers more often use the meta baseline.
	if draw>=quality: return fallback
	if rifles<=2 and enemy_rifles>=3: return "FAST" if not ct else "BALANCED"
	if rifles>=3 and utility>=5: return "DEFAULT"
	if rifles>=3 and enemy_rifles<=2: return "BALANCED"
	return "BALANCED" if ct else "FAST"

static func plant_chance(tactic: String, attackers: int, defenders: int, utility: int, t_quality: float, ct_quality: float) -> float:
	# Site access becomes plausible only after the opening exchanges.
	var base := 0.42 if tactic=="FAST" else (0.28 if tactic=="DEFAULT" else 0.34)
	return clampf(base+0.065*float(attackers-defenders)+0.05*(t_quality-ct_quality)+0.008*float(mini(utility,5)),0.08,0.75)

static func awp_bonus(a: Dictionary, weapon: String, step: int, ct: bool) -> float:
	if weapon!="AWP": return 0.0
	var precision := (float(a.get("aim",34.0))+float(a.get("reaction",34.0))+float(a.get("positioning",34.0)))/300.0
	return (4.0+5.0*precision)*(1.0 if step<3 else 0.65)*(1.0 if ct else 0.9)

static func trade_exposure(a: Dictionary, weapon: String) -> float:
	if weapon!="AWP": return 1.0
	return 1.0-0.18*clampf(float(a.get("positioning",34.0))/100.0,0.0,1.0)

# A surviving site anchor and rotations determine whether the opening produced access.
const ANCHORS := {"MIRAGE":{"A":["A ANCHOR","CONNECTOR"],"B":["B ANCHOR","SHORT"]},"INFERNO":{"A":["A PIT","A SITE"],"B":["BANANA","B SITE"]},"ANCIENT":{"A":["A SITE","DONUT"],"B":["CAVE","B SITE"]},"NUKE":{"A":["A SITE","OUTSIDE"],"B":["RAMP","B SITE"]},"ANUBIS":{"A":["A SITE","CONNECTOR"],"B":["CANAL","B SITE"]}}
static func _site_cover(i: int, anchors: Array, players: Array, board: Array) -> float:
	var a: Dictionary=players[i]["development"]["attributes"]
	var readiness:=0.7+0.3*(float(a.get("positioning",34.0))+float(a.get("game_sense",34.0)))/200.0
	return readiness*(1.0 if board[i].get("ct_position","") in anchors else 0.30)

static func site_access(map_name: String, site: String, defenders: Array, players: Array, board: Array) -> float:
	var anchors: Array=ANCHORS.get(map_name,{}).get(site,[])
	var cover:=0.0
	for member in defenders:
		cover+=_site_cover(int(member),anchors,players,board)
	return clampf((2.3-cover)*0.025,-0.04,0.06)

# Within a single round the selected site, attributes and CT assignments
# are frozen. Only the actual surviving defender list changes.
static func site_cover_terms(map_name: String, site: String, defenders: Array, players: Array, board: Array) -> PackedFloat64Array:
	var anchors: Array=ANCHORS.get(map_name,{}).get(site,[])
	var terms := PackedFloat64Array()
	terms.resize(10)
	for member in defenders:
		var i:=int(member)
		terms[i]=_site_cover(i,anchors,players,board)
	return terms

static func site_access_from_terms(defenders: Array, terms: PackedFloat64Array) -> float:
	var cover:=0.0
	# Keep the original addition order; no subtraction-based incremental sum.
	for member in defenders:
		cover+=terms[int(member)]
	return clampf((2.3-cover)*0.025,-0.04,0.06)

static func planter(attackers: Array, players: Array, board: Array) -> int:
	var best:=int(attackers[0])
	var best_score:=-INF
	for member in attackers:
		var i:=int(member)
		var a: Dictionary=players[i]["development"]["attributes"]
		var role:=str(board[i]["role"])
		var score:=0.25*(float(a.get("game_sense",34.0))+float(a.get("positioning",34.0)))+(15.0 if role=="SUPPORT" else (8.0 if role=="IGL" else 0.0))-(20.0 if players[i]["weapon"]=="AWP" else 0.0)
		if score>best_score: best=i;best_score=score
	return best

static func defuser(defenders: Array, players: Array) -> int:
	var best:=int(defenders[0])
	var best_score:=-INF
	for member in defenders:
		var i:=int(member)
		var a: Dictionary=players[i]["development"]["attributes"]
		var score:=(100.0 if players[i]["kit"] else 0.0)+float(a.get("positioning",34.0))*0.5+float(a.get("game_sense",34.0))*0.5
		if score>best_score: best=i;best_score=score
	return best

static func save_chance(defenders: Array, attackers: int, players: Array, quality: float) -> float:
	var kit:=false
	for member in defenders:
		if bool(players[int(member)]["kit"]):
			kit=true
			break
	return clampf(0.65+0.06*float(attackers-defenders.size()-2)-0.20*(quality-0.5)-(0.08 if kit else 0.0),0.35,0.85)

static func warmup_record(previous: Dictionary, end: int, minutes: int, combat_minutes: int) -> Dictionary:
	if end<0 or minutes<=0 or end<=int(previous.get("end",-10000)): return previous.duplicate()
	var day:=floori(float(end)/1440.0)+1
	var gap:=end-minutes-int(previous.get("end",-10000))
	var same:=gap>=0 and gap<=90 and int(previous.get("day",-1))==day
	return {"end":end,"day":day,"minutes":minutes+(int(previous.get("minutes",0)) if same else 0),"combat":clampi(combat_minutes,0,minutes)+(int(previous.get("combat",0)) if same else 0)}

static func warmup_bonus(condition: Dictionary, stamp: int, policy: int = WARMUP_POLICY) -> float:
	if stamp<0: return 0.0
	var w: Dictionary=condition.get("dm_warmup",{}) if condition.get("dm_warmup",{}) is Dictionary else {}
	var minutes:=int(w.get("minutes",0))
	var elapsed:=stamp-int(w.get("end",-10000))
	var window := 90 if policy<2 else (45 if policy==2 else WARMUP_WINDOW)
	if policy<3 and int(w.get("day",-1))!=floori(float(stamp)/1440.0)+1: return 0.0
	if elapsed<0 or elapsed>=window or minutes<9 or minutes>30 or int(w.get("combat",0))<9 or float(condition.get("fatigue",100.0))>=35.0: return 0.0
	var duration := clampf(float(minutes)/15.0,0.0,1.0)*clampf(float(36-minutes)/12.0,0.0,1.0)
	if policy<2: return 3.5*duration*(1.0-float(elapsed)/90.0)
	var freshness := clampf((35.0-float(condition.get("fatigue",100.0)))/20.0,0.0,1.0)
	var combat := clampf(float(w.get("combat",0))/12.0,0.0,1.0)
	var maximum := 0.75 if policy==2 else WARMUP_MAX
	return maximum*duration*combat*freshness*(1.0-float(elapsed)/float(window))
