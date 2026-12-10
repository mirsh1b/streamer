extends RefCounted
const Injuries = preload("res://scripts/player_injuries.gd")

# Form is temporary and independent of permanent attributes and role mastery.
static func ensure(p: Dictionary, identity: String = "") -> Dictionary:
	var state: Dictionary = p.get("condition", {}) if p.get("condition", {}) is Dictionary else {}
	var complete := state.get("history", null) is Array
	if complete:
		for entry in state["history"]:
			if not entry is Dictionary or not (entry.get("form") is int or entry.get("form") is float):
				complete = false
				break
	for key in ["form", "fatigue", "confidence", "trend", "steps"]:
		if not (state.get(key) is int or state.get(key) is float):
			complete = false
	if complete:
		state["strain"] = strain(state)
		return state
	var id := identity if not identity.is_empty() else str(p.get("id","you"))
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()+31791
	var defaults := {"form": 55.0 if id=="you" else rng.randf_range(38.0,72.0), "fatigue": 0.0 if id=="you" else rng.randf_range(0.0,24.0), "confidence": 50.0 if id=="you" else rng.randf_range(35.0,65.0), "trend":0.0, "steps":0, "history":[]}
	for key in defaults:
		var value = state.get(key)
		if (not value is Array if key == "history" else not (value is int or value is float)):
			state[key] = defaults[key]
	var history: Array = []
	for entry in state["history"]:
		if entry is Dictionary and (entry.get("form") is int or entry.get("form") is float):
			history.append(entry)
	state["history"] = history
	state["strain"] = strain(state)
	p["condition"] = state
	return state

static func _rng(p: Dictionary, state: Dictionary, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/%d/%d" % [str(p.get("id","you")),day,int(state["steps"])]).hash()
	return rng

static func _bound(x: float) -> float:
	return snappedf(clampf(x,0.0,100.0),0.1)

# Persistent overload is separate from the current day's fatigue. Old saves
# start at zero; invalid values cannot poison a career's condition.
static func strain(state: Dictionary) -> float:
	var value: Variant = state.get("strain",0.0)
	return clampf(float(value),0.0,60.0) if (value is int or value is float) and is_finite(float(value)) else 0.0

static func label(state: Dictionary) -> String:
	var v := float(state["form"])
	if v >= 80.0: return "ON FIRE"
	if v >= 65.0: return "GOOD"
	if v >= 45.0: return "STEADY"
	if v >= 30.0: return "OUT OF FORM"
	return "SLUMP"

# Additive duel-power modifier; fatigue remains costly even for elite players.
static func tilt_strength(p: Dictionary, day: int) -> float:
	var state: Dictionary = p.get("ranked_psychology",{})
	if str(state.get("reaction",""))!="CHASE" or day>int(state.get("until",0)): return 0.0
	var consistency := clampf(float(p.get("development",{}).get("consistency",60.0)),0.0,100.0)
	var losses := clampf(float(state.get("losses",3)),3.0,8.0)
	var experience := clampf(float(p.get("matches",0))/1000.0,0.0,1.0)
	var temperament := float(posmod((str(p.get("id",""))+"/tilt-temperament").hash(),101))/100.0
	return clampf(0.35+(losses-3.0)*0.10+(100.0-consistency)*0.003+temperament*0.15-experience*0.15-float(state.get("recovery_wins",0))*0.25,0.05,1.0)

static func sleep_penalty(state: Dictionary) -> float:
	return clampf(float(state.get("sleep_debt",0.0)),0.0,12.0)

static func modifier(state: Dictionary) -> float:
	return (float(state["form"])-55.0)*0.46 + (float(state["confidence"])-50.0)*0.15 - float(state["fatigue"])*0.24 - strain(state)*0.10 - Injuries.penalty(state) - sleep_penalty(state) - clampf(float(state.get("practice_rust",0.0)),0.0,4.0)

static func effective_ovr(ovr: float, state: Dictionary) -> float:
	return clampf(ovr+modifier(state),1.0,100.0)

static func update(p: Dictionary, action: String, day: int, rating: float = 1.0, won: bool = false, rounds: int = 24, npc: bool = false, sleep_minutes: int = 480) -> void:
	var s := ensure(p)
	var rng := _rng(p,s,day)
	var form := float(s["form"])
	var fatigue := float(s["fatigue"])
	var overload := strain(s)
	var confidence := float(s["confidence"])
	var consistency := float(p.get("development",{}).get("consistency",60.0))
	# Slowly changing hot/cold streaks; stronger consistency damps volatility.
	var volatility := 1.25-consistency*0.006
	var trend := clampf(float(s["trend"])*0.70 + rng.randfn(0.0,2.4)*volatility,-7.0,7.0)
	var performance := 0.0
	# A completed match or duel is the same workload regardless of controller.
	var reduced_feedback := npc and action not in ["MATCH","AIM_DUEL"]
	match action:
		"MATCH":
			fatigue += (12.0 + clampf((rounds-20)*0.24,-2.0,8.0)) * (1.15 if tilt_strength(p,day)>0.0 else 1.0)
			overload += clampf(3.0 + (rounds-24)*0.05,2.0,4.5)
			performance = clampf((rating-1.0)*11.0,-5.0,5.0)
			confidence += clampf((rating-1.0)*9.0,-4.0,4.0) + (1.0 if won else -1.0)
		"AIM_DUEL":
			fatigue += 4.0
			overload += 0.6
			performance = clampf((rating-1.0)*5.0,-2.0,2.0)
			confidence += 0.7 if won else -0.5
		"TRAIN":
			fatigue += 12.0
			overload += 2.5
			performance = 1.5 if fatigue<60.0 else -2.0
		"REST":
			fatigue -= 32.0 if npc else 8.0
			performance = 0.8
			confidence += (50.0-confidence)*0.04
		"SLEEP":
			var recovery := clampf(float(sleep_minutes) / 480.0, 0.0, 1.125)
			fatigue -= 48.0 * recovery
			overload -= 8.0 * recovery
			performance = 2.0 * recovery
			confidence += (50.0-confidence)*0.10 * recovery
		_:
			fatigue -= 12.0
	# Short breaks restore acute fatigue, not accumulated overload. Sleep
	# gradually lowers the floor; days off recover it without a permanent lock.
	overload = snappedf(clampf(overload,0.0,60.0),0.1)
	fatigue = maxf(fatigue,overload*0.4)
	s["strain"] = overload
	fatigue = _bound(fatigue)
	# Mean reversion prevents a permanent death spiral or infinite hot streak.
	# Non-match autonomous rest is still represented by its existing longer activity window.
	var scale := 0.25 if action=="REST" and not npc else (clampf(float(sleep_minutes)/480.0, 0.0, 1.0) if action=="SLEEP" else 1.0)
	form += ((55.0-form)*(0.18 if reduced_feedback else 0.09) + trend + rng.randfn(0.0,3.8)*volatility - maxf(0.0,fatigue-45.0)*0.075)*scale + performance
	confidence += (50.0-confidence)*(0.10 if reduced_feedback else 0.055)
	s["form"] = _bound(form)
	s["fatigue"] = fatigue
	s["confidence"] = _bound(confidence)
	s["trend"] = trend
	s["steps"] = int(s["steps"])+1
	if not npc:
		var history: Array = s["history"]
		history.append({"day":day,"action":action,"form":s["form"],"fatigue":fatigue,"confidence":s["confidence"]})
		while history.size()>60:
			history.pop_front()

# NPCs sleep overnight independently of FACEIT availability or club schedule.
# The stamp prevents loading a save, an extra world refresh, or catch-up
# simulation from granting the same night's recovery twice. Keep steps as
# the match/rest condition counter used by the existing simulation.
static func npc_sleep(p: Dictionary, day: int) -> void:
	if str(p.get("id","you")) == "you":
		return
	var s := ensure(p)
	if int(s.get("last_npc_sleep_day",-2147483648)) >= day:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/sleep/%d" % [str(p["id"]),day]).hash()
	var minutes := rng.randi_range(360,540)
	var recovery := clampf(float(minutes)/480.0,0.0,1.125)
	s["strain"] = snappedf(clampf(strain(s)-8.0*recovery,0.0,60.0),0.1)
	s["fatigue"] = _bound(maxf(float(s["fatigue"])-48.0*recovery,float(s["strain"])*0.4))
	s["last_npc_sleep_day"] = day

# NPC sessions are shorter than the user's full training activity.
static func npc_training_load(p: Dictionary) -> void:
	var s := ensure(p)
	# The autonomous role drill lasts 30 of the manual drill's 90 minutes.
	s["strain"] = snappedf(clampf(strain(s)+2.5/3.0,0.0,60.0),0.1)
	s["fatigue"] = _bound(maxf(float(s["fatigue"])+12.0/3.0,float(s["strain"])*0.4))

static func freshness(state: Dictionary) -> float:
	return 100.0-clampf(float(state.get("fatigue",0.0)),0.0,100.0)

static func background_rest(p: Dictionary, day: int) -> bool:
	var s := ensure(p)
	return float(s["fatigue"])>=65.0 or _rng(p,s,day).randf()<0.27

# A short live DM warm-up affects the next match only. Consecutive sessions
# accumulate, so splitting a two-hour grind cannot refresh the bonus.
static func dm_clock(p: Dictionary) -> int:
	return (int(p.get("day",1))-1)*1440+int(p.get("calendar",{}).get("minute",0))

static func record_dm_warmup(p: Dictionary,minutes: int,combat_minutes: int) -> void:
	if minutes<=0:
		return
	var f := ensure(p)
	var now := dm_clock(p)
	var previous: Dictionary = f.get("dm_warmup",{}) if f.get("dm_warmup",{}) is Dictionary else {}
	var same := now-minutes-int(previous.get("end",-10000))<=90 and now>=int(previous.get("end",0)) and int(previous.get("day",-1))==int(p.get("day",1))
	f["dm_warmup"] = {"end":now,"day":int(p.get("day",1)),"minutes":minutes+(int(previous.get("minutes",0)) if same else 0),"combat":combat_minutes+(int(previous.get("combat",0)) if same else 0)}

static func dm_warmup_bonus(p: Dictionary) -> float:
	var f := ensure(p)
	var w: Dictionary = f.get("dm_warmup",{}) if f.get("dm_warmup",{}) is Dictionary else {}
	var minutes := int(w.get("minutes",0))
	var elapsed := dm_clock(p)-int(w.get("end",-10000))
	if int(w.get("day",-1))!=int(p.get("day",1)) or elapsed<0 or elapsed>=90 or minutes<9 or minutes>30 or int(w.get("combat",0))<9 or float(f["fatigue"])>=35.0:
		return 0.0
	var peak := 3.5*clampf(float(minutes)/15.0,0.0,1.0)*clampf(float(36-minutes)/12.0,0.0,1.0)
	return peak*(1.0-float(elapsed)/90.0)

static func clear_dm_warmup(p: Dictionary) -> void:
	ensure(p).erase("dm_warmup")
