extends RefCounted
## Fictional career simulation. One independent roll per person per new day.
const DAILY_CHANCE := 0.0000125
const MAX_MULTIPLIER := 1.5
const COOLDOWN_DAYS := 90
const KINDS := ["WRIST_STRAIN", "NECK_BACK", "HAND_INJURY", "FRACTURE"]
const TITLES_EN := ["Wrist strain", "Neck / back injury", "Hand injury", "Fracture"]
const TITLES_RU := ["Перенапряжение кисти", "Травма шеи / спины", "Травма руки", "Перелом"]

static func condition(p: Dictionary) -> Dictionary:
	var value: Variant = p.get("condition", {})
	return value if value is Dictionary else {}

static func _integer(value: Variant, fallback: int = 0) -> int:
	return int(value) if (value is int or value is float) and is_finite(float(value)) and absf(float(value)) < 1000000000.0 else fallback

static func _number(value: Variant, fallback: float = 0.0) -> float:
	return float(value) if (value is int or value is float) and is_finite(float(value)) else fallback

static func episode(s: Dictionary) -> Dictionary:
	var raw: Variant = s.get("injury", {})
	if not raw is Dictionary or raw.is_empty(): return {}
	var start := _integer(raw.get("start", 0))
	var leave := _integer(raw.get("leave_until", 0))
	var end := _integer(raw.get("end", 0))
	var severity := _integer(raw.get("severity", -1), -1)
	if start < 1 or leave < start or end <= start or end < leave or end-start > 365 or severity < 0 or severity > 3 or not raw.get("kind", "") in KINDS: return {}
	return raw

static func chance(s: Dictionary) -> float:
	var fatigue := clampf(_number(s.get("fatigue", 0.0)), 0.0, 100.0)
	var strain := clampf(_number(s.get("strain", 0.0)), 0.0, 60.0)
	return DAILY_CHANCE * minf(MAX_MULTIPLIER, 1.0 + fatigue*0.003 + strain*0.004)

static func seed_for(c: Dictionary) -> int:
	# Stable per career, shared by every account; old saves need no migration.
	if _integer(c.get("injury_seed", -1), -1) < 0:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		c["injury_seed"] = int(rng.randi() % 1000000000)
	return _integer(c["injury_seed"])

static func blocked(p: Dictionary, day: int) -> bool:
	var e := episode(condition(p))
	return not e.is_empty() and day >= int(e["start"]) and day < int(e["leave_until"])

static func penalty(s: Dictionary, day: int = -1) -> float:
	var e := episode(s)
	if e.is_empty(): return 0.0
	var today := _integer(s.get("injury_day", e["start"])) if day < 0 else day
	var start := int(e["start"])
	var leave := int(e["leave_until"])
	var end := int(e["end"])
	if today < start or today >= end: return 0.0
	var peak := clampf(_number(e.get("power", 0.0)), 0.0, 24.0)
	if today < leave: return peak
	return peak * (0.50 if leave > start else 1.0) * clampf(float(end-today)/maxf(1.0,float(end-leave)),0.0,1.0)

static func practice_factor(s: Dictionary) -> float:
	return clampf(1.0-penalty(s)*0.025,0.50,1.0)

# Append-only per-person medical timeline. Current injury state remains separate.
static func _record_history(s: Dictionary,day: int,event: String,e: Dictionary) -> void:
	var raw: Variant=s.get("injury_history",[])
	var rows: Array=raw if raw is Array else []
	var episode_start:=int(e.get("start",0))
	for row in rows:
		if row is Dictionary and row.get("event")==event and int(row.get("episode_start",-1))==episode_start:
			return
	rows.append({"day":day,"event":event,"episode_start":episode_start,"episode":e.duplicate(true)})
	s["injury_history"]=rows

# Public for deterministic regression tests; production uses daily().
static func start_episode(p: Dictionary, day: int, severity: int, rng: RandomNumberGenerator) -> Dictionary:
	var s := condition(p)
	if not episode(s).is_empty() or severity < 0 or severity > 3 or day < 1: return {}
	var leave := 0
	var recovery := 0
	var power := 0.0
	match severity:
		0:
			recovery = rng.randi_range(2,5)
			power = rng.randf_range(1.5,3.5)
		1:
			leave = rng.randi_range(2,5)
			recovery = rng.randi_range(4,9)
			power = rng.randf_range(5.0,8.0)
		2:
			leave = rng.randi_range(7,18)
			recovery = rng.randi_range(14,35)
			power = rng.randf_range(12.0,16.0)
		3:
			leave = rng.randi_range(21,45)
			recovery = rng.randi_range(45,90)
			power = rng.randf_range(17.0,20.0)
	var kind: String = KINDS[rng.randi_range(0,1)] if severity == 0 else KINDS[rng.randi_range(0,2)] if severity == 1 else KINDS[rng.randi_range(2,3)]
	var e := {"start":day,"leave_until":day+leave,"end":day+leave+recovery,"severity":severity,"kind":kind,"power":snappedf(power,0.1)}
	if severity == 3:
		e["career_ending"] = rng.randf() < 0.12
	s["injury"] = e
	s["injury_day"] = day
	s["injury_count"] = maxi(0,_integer(s.get("injury_count",0)))+1
	_record_history(s,day,"INJURY",e)
	p["condition"] = s
	return e

static func daily(p: Dictionary, day: int, world_seed: int, allow_new: bool = true) -> Dictionary:
	var s := condition(p)
	if day <= maxi(1,_integer(s.get("injury_day",1),1)): return {}
	s["injury_day"] = day
	p["condition"] = s
	var e := episode(s)
	if not e.is_empty():
		if day >= int(e["end"]):
			s.erase("injury")
			s["injury_cooldown"] = day+COOLDOWN_DAYS
			_record_history(s,day,"RECOVERED",e)
			return {"event":"RECOVERED","episode":e.duplicate(true)}
		if int(e["leave_until"]) > int(e["start"]) and day >= int(e["leave_until"]) and not bool(e.get("returned",false)):
			e["returned"] = true
			_record_history(s,day,"RETURNED",e)
			return {"event":"RETURNED","episode":e.duplicate(true)}
		return {}
	# Invalid legacy data never blocks a save or creates an infinite injury.
	s.erase("injury")
	if not allow_new or day < _integer(s.get("injury_cooldown",0)): return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = ("injury-v1/%d/%s/%d" % [world_seed,str(p.get("id","you")),day]).hash()
	if rng.randf() >= chance(s): return {}
	var roll := rng.randf()
	var severity := 0 if roll < 0.88 else (1 if roll < 0.98 else (2 if roll < 0.999 else 3))
	return {"event":"INJURY","episode":start_episode(p,day,severity,rng)}

static func title(e: Dictionary, ru: bool) -> String:
	var i := KINDS.find(e.get("kind",""))
	return str((TITLES_RU if ru else TITLES_EN)[i]) if i >= 0 else ("Травма" if ru else "Injury")

static func describe(p: Dictionary, day: int, ru: bool) -> String:
	var s := condition(p)
	var e := episode(s)
	if e.is_empty() or day >= int(e["end"]) or day < int(e["start"]): return ""
	var name := title(e,ru)
	if blocked(p,day):
		return ("%s · вне игры ещё %d дн. · полное восстановление через %d дн." if ru else "%s · out for %d more days · full recovery in %d days") % [name,int(e["leave_until"])-day,int(e["end"])-day]
	return ("%s · восстановление %d дн. · готовность −%.1f" if ru else "%s · recovering %d days · readiness −%.1f") % [name,int(e["end"])-day,penalty(s,day)]
