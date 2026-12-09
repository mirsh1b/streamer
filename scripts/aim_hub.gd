extends RefCounted

const Attributes = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Pro = preload("res://scripts/career_contract_data.gd")
const Schema = preload("res://scripts/save_schema.gd")
const MODES = ["RIFLE", "PISTOL", "AWP"]
const WEIGHTS = {
	"RIFLE": {"aim": 0.30, "reaction": 0.16, "spray": 0.25, "movement": 0.12, "crosshair": 0.12, "clutch": 0.05},
	"PISTOL": {"aim": 0.30, "reaction": 0.22, "movement": 0.20, "crosshair": 0.18, "clutch": 0.10},
	"AWP": {"aim": 0.27, "reaction": 0.35, "movement": 0.08, "crosshair": 0.18, "positioning": 0.07, "clutch": 0.05}
}
const MAPS = {"RIFLE": "AIM ARENA", "PISTOL": "PISTOL BOX", "AWP": "SNIPER YARD"}
const PRIZES = [0, 0, 50, 200]
const CUP_CAPACITY := 8
const CUP_OPEN_MINUTE := 480
const CUP_CLOSE_OFFSET := 2 * 1440 + 1080
const NPC_DUEL_HOUR := 19
const NPC_HISTORY_LIMIT := 40

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("aim_hub", {}) if c.get("aim_hub", {}) is Dictionary else {}
	var defaults := {"elo": 1000, "peak": 1000, "played": 0, "wins": 0, "losses": 0, "streak": 0, "history": [], "npc_delta": {}, "npc_stats": {}, "npc_history": [], "npc_last_day": 0, "registration": {}, "npc_cups": [], "cup": {}, "cups": [], "titles": 0, "prize": 0, "next_cup_day": 1, "mode_stats": {}, "serial": 0}
	Schema.fill(s,defaults)
	s["elo"] = clampi(int(s["elo"]),100,4000)
	s["peak"] = maxi(int(s["elo"]),int(s["peak"]))
	var cup: Dictionary = s["cup"]
	var registration: Dictionary = s["registration"]
	if not registration.is_empty() and not _valid_registration(registration):
		s["legacy_registration"] = registration.duplicate(true)
		s["registration"] = {}
	if cup.get("status","") == "ACTIVE" and not _valid_active_cup(cup):
		s["legacy_cup"] = cup.duplicate(true)
		s["cup"] = {}
	c["aim_hub"] = s
	return s

static func _valid_registration(reg: Dictionary) -> bool:
	for key in ["week","open","close","seed"]:
		if not Schema.compatible(reg.get(key),0):
			return false
	if not reg.get("mode","") in MODES or not reg.get("status","") in ["OPEN","PENDING","STARTED","FINISHED","CANCELLED"]:
		return false
	if not reg.get("roster") is Array or not reg.get("queue") is Array or not reg.get("slots") is Array or not reg.get("bracket",{}) is Dictionary:
		return false
	if reg["roster"].size()>CUP_CAPACITY or reg["queue"].size()!=reg["slots"].size() or reg["queue"].size()>CUP_CAPACITY:
		return false
	var seen := {}
	for id in reg["roster"]:
		if not id is String or str(id).is_empty() or seen.has(id):
			return false
		seen[id] = true
	for i in range(reg["queue"].size()):
		if not reg["queue"][i] is String or not Schema.compatible(reg["slots"][i],0):
			return false
	return int(reg["close"])>int(reg["open"])

static func _valid_active_cup(cup: Dictionary) -> bool:
	for key in ["stage","deadline","seed"]:
		if not Schema.compatible(cup.get(key),0):
			return false
	var stage := int(cup["stage"])
	if stage < 0 or stage > 2 or not cup.get("mode","") in MODES or not cup.get("remaining") is Array or not cup.get("results") is Array:
		return false
	var remaining: Array = cup["remaining"]
	if remaining.size() != (8 >> stage) or remaining[0] != "you":
		return false
	var seen := {}
	for id in remaining:
		if not id is String or str(id).is_empty() or seen.has(id):
			return false
		seen[id] = true
	return true

static func power(p: Dictionary, mode: String) -> float:
	return _weighted(Attributes.ensure(p)["attributes"], mode)

static func _weighted(a: Dictionary, mode: String) -> float:
	var weights: Dictionary = WEIGHTS.get(mode, WEIGHTS["RIFLE"])
	var value := 0.0
	for key in weights:
		value += float(a.get(key, 35.0)) * float(weights[key])
	return value

static func rating(c: Dictionary, p: Dictionary) -> int:
	if p.get("id", "you") == "you":
		return int(state(c)["elo"])
	var a := Attributes.ensure(p)
	var average := (_weighted(a["attributes"], "RIFLE") + _weighted(a["attributes"], "PISTOL") + _weighted(a["attributes"], "AWP")) / 3.0
	return clampi(roundi(1000.0 + (average - 35.0) * 24.0) + int(state(c)["npc_delta"].get(p["id"], 0)) + int((float(a.get("consistency", 50.0)) - 50.0) * 2.0), 100, 4000)

# Participation is driven by the current contract, not celebrity names or raw aim.
static func activity_group(c: Dictionary, p: Dictionary) -> String:
	var life: Dictionary = p.get("career_life",{}) if p.get("career_life",{}) is Dictionary else {}
	var tag := str(life.get("club",""))
	if not tag.is_empty():
		var market: Dictionary = c.get("club_market",{}).get("clubs",{}).get(tag,{})
		if not market.is_empty():
			return ["T3","T2","T1"][clampi(int(market.get("tier",0)),0,2)]
		var tier := str(c.get("living_world",{}).get("clubs",{}).get(tag,{}).get("tier","T3"))
		return tier if tier in ["T1","T2","T3"] else "T3"
	if int(p.get("elo",650))>=1800 or int(p.get("matches",0))>=650 or bool(p.get("streamer_pack",false)):
		return "GRINDER"
	return "FREE"

static func _club_played_today(c: Dictionary, p: Dictionary, day: int) -> bool:
	var tag := str(p.get("career_life",{}).get("club",""))
	if tag.is_empty():
		return false
	for event in c.get("tournaments",{}).get("events",[]):
		if not event is Dictionary or not tag in event.get("teams",[]):
			continue
		for fixture in event.get("matches",[]):
			if fixture is Dictionary and int(fixture.get("day",-1))==day and tag in [str(fixture.get("a","")),str(fixture.get("b",""))]:
				return true
	return false

static func activity_weight(c: Dictionary, p: Dictionary, cup: bool = false, day: int = -1) -> float:
	if p.has("retired_day"):
		return 0.0
	var group := activity_group(c,p)
	var weights := {"GRINDER":1.0,"FREE":0.30,"T3":0.13,"T2":0.045,"T1":0.012} if not cup else {"GRINDER":1.0,"FREE":0.22,"T3":0.06,"T2":0.012,"T1":0.002}
	var weight := float(weights[group])
	# Stable individual interests, so not every free agent is an AIM grinder.
	weight *= 0.75+float(posmod(str(p.get("id","")).hash(),51))/100.0
	if group in ["T1","T2","T3"]:
		var tag := str(p["career_life"]["club"])
		var club: Dictionary = c.get("club_market",{}).get("clubs",{}).get(tag,{})
		for deal in club.get("roster",[]):
			if deal is Dictionary and str(deal.get("id",""))==str(p.get("id","")):
				# $200 is substantial to a low-paid player, negligible to a star.
				if cup:
					weight *= clampf(200.0/maxf(200.0,float(deal.get("daily",0))*7.0),0.12,1.0)
				break
	if not cup:
		var fatigue := float(Form.ensure(p)["fatigue"])
		weight *= clampf((70.0-fatigue)/35.0,0.0,1.0)
		if _club_played_today(c,p,int(c.get("day",1)) if day<0 else day):
			weight *= 0.08
	return clampf(weight,0.0,1.0)

# Weighted sampling without replacement; a low-weight pro can still enter.
static func _cup_candidates(c: Dictionary, rng: RandomNumberGenerator, count: int, excluded: Array = []) -> Array:
	var candidates: Array = []
	for p in c.get("faceit_players",[]):
		var id := str(p["id"])
		if id in excluded or Moderation.banned(c,id):
			continue
		var weight := activity_weight(c,p,true)
		if weight<=0.0:
			continue
		candidates.append({"id":id,"priority":-log(maxf(0.0000001,rng.randf()))/weight})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["priority"])<float(b["priority"]))
	var result: Array = []
	for i in range(mini(count,candidates.size())):
		result.append(candidates[i]["id"])
	return result

static func eligible_players(c: Dictionary) -> Array:
	var pool: Array = []
	var blocked: Array = Rules.social(c)["blocked"]
	var live := World.live_ids(c)
	var hour := Rules.queue_hour(c)
	var day := int(c["day"])
	for p in c.get("faceit_players", []):
		var id := str(p["id"])
		if id in blocked or id in live or p.has("retired_day") or Moderation.banned(c,id) or not Rules.online_at(id, day, hour):
			continue
		pool.append(p)
	return pool

static func opponents(c: Dictionary, count: int, seed_value: int, mode: String = "RIFLE") -> Array:
	var pool := eligible_players(c)
	var candidates: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var target := int(state(c)["elo"])
	var own_power := power(c, mode)
	for p in pool:
		var id := str(p["id"])
		# Stable availability for the current hour prevents endless search rerolls
		# from forcing an elite professional into the queue.
		var interest := float(posmod(("%s/%d/%d/aim" % [id,int(c["day"]),Rules.queue_hour(c)]).hash(),10000))/10000.0
		if interest>=activity_weight(c,p):
			continue
		candidates.append({"id": id, "distance": absf(float(rating(c, p) - target)) + absf(power(p, mode) - own_power) * 3.0 + rng.randf_range(0.0, 180.0)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["distance"]) < float(b["distance"]))
	var ids: Array = []
	for row in candidates:
		var id := str(row["id"])
		if not Moderation.banned(c, id):
			ids.append(id)
		if ids.size() >= count:
			break
	return ids

static func simulate(a: Dictionary, b: Dictionary, mode: String, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sa := power(a, mode) + Form.modifier(Form.ensure(a)) * 0.65
	var sb := power(b, mode) + Form.modifier(Form.ensure(b)) * 0.65
	var av := float(Attributes.ensure(a).get("consistency", 50.0))
	var bv := float(Attributes.ensure(b).get("consistency", 50.0))
	sa += rng.randfn(0.0, 5.0 - av * 0.035)
	sb += rng.randfn(0.0, 5.0 - bv * 0.035)
	var score := [0, 0]
	var timeline: Array = []
	var momentum := 0.0
	# First to 13. No draws.
	while maxi(score[0], score[1]) < 13:
		var chance := 1.0 / (1.0 + exp(-(sa - sb + momentum) / 17.0))
		var winner := 0 if rng.randf() < clampf(chance, 0.08, 0.92) else 1
		score[winner] += 1
		momentum = clampf(momentum * 0.6 + (1.2 if winner == 0 else -1.2), -3.0, 3.0)
		timeline.append(winner)
	return {"a": str(a.get("id", "you")), "b": str(b.get("id", "you")), "name": str(b.get("name", b.get("player_name", ""))), "mode": mode, "map": MAPS.get(mode, MAPS["RIFLE"]), "our_score": score[0], "enemy_score": score[1], "won": score[0] > score[1], "rounds": timeline}

# NPC rankings and player rankings share the same Elo offsets, but personal
# career history, energy and FACEIT rating are never changed by NPC duels.
static func _record_npc(c: Dictionary, p: Dictionary, won: bool, delta: int) -> void:
	var s := state(c)
	var id := str(p["id"])
	var offsets: Dictionary = s["npc_delta"]
	var old := rating(c,p)
	var stats: Dictionary = s["npc_stats"].get(id,{}) if s["npc_stats"].get(id,{}) is Dictionary else {}
	Schema.fill(stats,{"played":0,"wins":0,"losses":0,"peak":old})
	offsets[id] = clampi(int(offsets.get(id,0))+delta,-800,800)
	stats["played"] = int(stats["played"])+1
	stats["wins"] = int(stats["wins"])+int(won)
	stats["losses"] = int(stats["losses"])+int(not won)
	stats["peak"] = maxi(int(stats["peak"]),rating(c,p))
	s["npc_stats"][id] = stats

static func advance_npc_duels(c: Dictionary, day: int, excluded: Array = []) -> int:
	var s := state(c)
	if day<1 or day<=int(s["npc_last_day"]):
		return 0
	s["npc_last_day"] = day
	var players: Array = c.get("faceit_players",[])
	if players.size()<2:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = day*9137+127
	var unavailable := {}
	for id in World.live_ids(c)+excluded:
		unavailable[str(id)] = true
	var pool: Array = []
	var target := rng.randi_range(10,20)
	# At most a small random subset of the world plays on any given day.
	for attempt in range(mini(players.size()*2,240)):
		var player: Dictionary = players[rng.randi_range(0,players.size()-1)]
		var id := str(player["id"])
		if unavailable.has(id) or player.has("retired_day") or Moderation.banned(c,id,day) or not Rules.online_at(id,day,NPC_DUEL_HOUR):
			continue
		unavailable[id] = true
		if rng.randf()>=activity_weight(c,player,false,day):
			continue
		pool.append(player)
		if pool.size()>=target*2:
			break
	var completed := 0
	while pool.size()>=2:
		var a: Dictionary = pool.pop_back()
		# Prefer a similarly rated opponent from the sampled available players.
		var best := 0
		var distance := 999999
		var a_rating := rating(c,a)
		for i in range(pool.size()):
			var candidate_distance := absi(rating(c,pool[i])-a_rating)
			if candidate_distance<distance:
				best = i
				distance = candidate_distance
		var b: Dictionary = pool.pop_at(best)
		var mode: String = MODES[rng.randi_range(0,MODES.size()-1)]
		var result := simulate(a,b,mode,rng.randi())
		var won := bool(result["won"])
		var expected := 1.0/(1.0+pow(10.0,float(rating(c,b)-a_rating)/400.0))
		var delta := roundi(32.0*(float(int(won))-expected))
		var b_rating := rating(c,b)
		_record_npc(c,a,won,delta)
		_record_npc(c,b,not won,-delta)
		Form.update(a,"AIM_DUEL",day,1.0+float(int(result["our_score"])-int(result["enemy_score"]))/26.0,won,result["rounds"].size(),true)
		Form.update(b,"AIM_DUEL",day,1.0+float(int(result["enemy_score"])-int(result["our_score"]))/26.0,not won,result["rounds"].size(),true)
		result["day"] = day
		result["ranked"] = true
		result["a_group"] = activity_group(c,a)
		result["b_group"] = activity_group(c,b)
		result["a_name"] = str(a["name"])
		result["a_delta"] = rating(c,a)-a_rating
		result["b_delta"] = rating(c,b)-b_rating
		s["npc_history"].push_front(result)
		while s["npc_history"].size()>NPC_HISTORY_LIMIT:
			s["npc_history"].pop_back()
		completed += 1
	return completed

static func _remember(c: Dictionary, result: Dictionary, ranked: bool) -> void:
	var s := state(c)
	result["day"] = int(c["day"])
	result["ranked"] = ranked
	var won := bool(result["won"])
	var mode: String = result["mode"]
	var stats: Dictionary = s["mode_stats"].get(mode, {}) if s["mode_stats"].get(mode,{}) is Dictionary else {}
	Schema.fill(stats,{"played":0,"wins":0})
	stats["played"] = int(stats["played"]) + 1
	stats["wins"] = int(stats["wins"]) + int(won)
	s["mode_stats"][mode] = stats
	s["played"] = int(s["played"]) + 1
	s["wins"] = int(s["wins"]) + int(won)
	s["losses"] = int(s["losses"]) + int(not won)
	s["streak"] = maxi(0, int(s["streak"])) + 1 if won else mini(0, int(s["streak"])) - 1
	s["serial"] = int(s["serial"]) + 1
	result["elo_delta"] = 0
	if ranked:
		var opponent := World.profile(c, str(result["b"]))
		var old := int(s["elo"])
		var expected := 1.0 / (1.0 + pow(10.0, float(rating(c, opponent) - old) / 400.0))
		var delta := roundi(32.0 * (float(int(won)) - expected))
		s["elo"] = clampi(old + delta, 100, 4000)
		result["elo_delta"] = int(s["elo"]) - old
		_record_npc(c,opponent,not won,-int(result["elo_delta"]))
		s["peak"] = maxi(int(s["peak"]), int(s["elo"]))
	s["history"].push_front(result.duplicate(true))
	while s["history"].size() > 40:
		s["history"].pop_back()
	Attributes.practice_aim(c, mode)
	Form.update(c, "AIM_DUEL", int(c["day"]), 1.0 + float(int(result["our_score"]) - int(result["enemy_score"])) / 26.0, won, result["rounds"].size())

static func ranked(c: Dictionary, id: String, mode: String, seed_value: int) -> Dictionary:
	if not mode in MODES or id == "you":
		return {}
	var p := World.profile(c, id)
	if p.is_empty() or p.has("retired_day") or Moderation.banned(c, id) or Rules.is_blocked(c, id):
		return {}
	var result := simulate(c, p, mode, seed_value)
	_remember(c, result, true)
	return result

static func expire(c: Dictionary) -> void:
	var s := state(c)
	var cup: Dictionary = s["cup"]
	if cup.get("status", "") == "ACTIVE" and int(c["day"]) > int(cup["deadline"]):
		var remaining: Array = cup["remaining"]
		var stage := int(cup["stage"])
		# The absent player forfeits; NPC opponents still finish their bracket.
		var winners: Array = []
		for i in range(0, remaining.size(), 2):
			var a_id := str(remaining[i])
			var b_id := str(remaining[i+1])
			if a_id == "you":
				cup["results"].append({"stage": stage, "a": a_id, "b": b_id, "score": "0:13", "winner": b_id, "forfeit": true})
				winners.append(b_id)
			else:
				winners.append(_npc_cup_pair(c, cup, a_id, b_id, stage, i))
		cup["stage"] = stage + 1
		_finish_npc_bracket(c, cup, winners)
		_finish_cup(c, "EXPIRED", 0)

static func _stamp(c: Dictionary) -> int:
	return (int(c.get("day",1))-1)*1440+int(c.get("calendar",{}).get("minute",480))

static func _new_registration(c: Dictionary, week: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = week*7919+3659
	var queue := _cup_candidates(c,rng,CUP_CAPACITY)
	var opens := week*7*1440+CUP_OPEN_MINUTE
	var slots: Array = []
	# A busy week can fill in under a day; a quiet week leaves space until closing.
	var spacing := rng.randi_range(150,460)
	for i in range(queue.size()):
		slots.append(opens+mini(CUP_CLOSE_OFFSET-CUP_OPEN_MINUTE-1, i*spacing+rng.randi_range(30,120)))
	return {"week":week,"open":opens,"close":week*7*1440+CUP_CLOSE_OFFSET,"seed":rng.randi(),"mode":MODES[week%MODES.size()],"status":"PENDING","roster":[],"queue":queue,"slots":slots,"bracket":{}}

static func _start_registered_cup(c: Dictionary, reg: Dictionary) -> void:
	var s := state(c)
	var roster: Array = reg["roster"]
	if roster.size()!=CUP_CAPACITY:
		reg["status"] = "CANCELLED"
		return
	var human := roster.has("you")
	if human:
		roster.erase("you")
		roster.push_front("you")
	var start_day := floori(float(reg["close"])/1440.0)+1
	var bracket := {"status":"ACTIVE","mode":reg["mode"],"roster":roster.duplicate(),"remaining":roster.duplicate(),"stage":0,"results":[],"start":start_day,"deadline":start_day+4,"seed":reg["seed"]}
	reg["status"] = "STARTED"
	if human:
		s["cup"] = bracket
	else:
		_finish_npc_bracket(c,bracket,roster.duplicate())
		bracket["status"] = "FINISHED"
		_award_npc_cup(c,bracket)
		reg["status"] = "FINISHED"
		reg["bracket"] = bracket
		s["npc_cups"].push_front(bracket.duplicate(true))
		while s["npc_cups"].size()>12:
			s["npc_cups"].pop_back()

static func sync_cups(c: Dictionary) -> Dictionary:
	expire(c)
	var s := state(c)
	var now := _stamp(c)
	var week := floori(float(int(c.get("day",1))-1)/7.0)
	var reg: Dictionary = s["registration"]
	s["next_cup_day"] = (week+1)*7+1
	# Resolve an older event before moving on; regular calendar ticks normally
	# reach the exact deadline. This also handles old saves and skipped dates.
	if not reg.is_empty() and int(reg["week"])<week:
		_update_registration(c,reg,now)
		# A registered player who jumped beyond the event forfeits that cup.
		expire(c)
		reg = {}
	if reg.is_empty() or int(reg["week"])!=week:
		reg = _new_registration(c,week)
		s["registration"] = reg
	_update_registration(c,reg,now)
	expire(c)
	return reg

static func _update_registration(c: Dictionary, reg: Dictionary, now: int) -> void:
	if not reg["status"] in ["PENDING","OPEN"]:
		return
	if now<int(reg["open"]):
		return
	reg["status"] = "OPEN"
	var roster: Array = reg["roster"]
	for i in range(reg["queue"].size()):
		var id: String = reg["queue"][i]
		if int(reg["slots"][i])<=now and roster.size()<CUP_CAPACITY and not roster.has(id):
			var p := World.profile(c,id)
			if not p.is_empty() and not p.has("retired_day") and not Moderation.banned(c,id):
				roster.append(id)
	if now>=int(reg["close"]):
		# Replace retired/suspended registrants at lock time, not after play begins.
		for id in roster.duplicate():
			if id!="you" and (World.profile(c,str(id)).is_empty() or World.profile(c,str(id)).has("retired_day") or Moderation.banned(c,str(id))):
				roster.erase(id)
		if roster.size()<CUP_CAPACITY:
			var rng := RandomNumberGenerator.new()
			rng.seed = int(reg["seed"])+9871
			roster.append_array(_cup_candidates(c,rng,CUP_CAPACITY-roster.size(),roster))
		_start_registered_cup(c,reg)

static func entry_reason(c: Dictionary) -> String:
	var reg := sync_cups(c)
	var s := state(c)
	if reg["status"]=="OPEN" and reg["roster"].has("you"):
		return "REGISTERED"
	if s["cup"].get("status","")=="ACTIVE":
		return "ACTIVE_CUP"
	if reg["status"]=="PENDING":
		return "NOT_OPEN"
	if reg["status"]!="OPEN":
		return "COMPLETED" if reg["roster"].has("you") and reg["status"]=="FINISHED" else "CLOSED"
	if reg["roster"].size()>=CUP_CAPACITY:
		return "FULL"
	if int(s["played"])<5:
		return "QUALIFICATION"
	return ""

static func enter_cup(c: Dictionary, mode: String, _seed_value: int) -> bool:
	var reg := sync_cups(c)
	if mode!=str(reg["mode"]) or not entry_reason(c).is_empty():
		return false
	reg["roster"].append("you")
	return true

static func leave_cup(c: Dictionary) -> bool:
	var reg := sync_cups(c)
	if reg["status"]!="OPEN" or not reg["roster"].has("you"):
		return false
	reg["roster"].erase("you")
	_update_registration(c,reg,_stamp(c))
	return true

# Individual NPC prize earnings live in AIM Hub, not the user's bank or club budget.
static func _award_npc_cup(c: Dictionary, cup: Dictionary) -> void:
	if bool(cup.get("npc_prizes_paid",false)):
		return
	var champion := str(cup.get("champion",""))
	if champion.is_empty():
		return
	var runner := ""
	for result in cup.get("results",[]):
		if result is Dictionary and int(result.get("stage",-1))==2:
			runner = str(result["b"] if str(result["a"])==champion else result["a"])
			break
	var s := state(c)
	for id in [champion,runner]:
		if id.is_empty() or id=="you":
			continue
		var profile := World.profile(c,id)
		if profile.is_empty():
			continue
		var stats: Dictionary = s["npc_stats"].get(id,{}) if s["npc_stats"].get(id,{}) is Dictionary else {}
		Schema.fill(stats,{"played":0,"wins":0,"losses":0,"peak":rating(c,profile),"cup_prize":0,"cup_titles":0})
		stats["cup_prize"] = int(stats["cup_prize"])+int(PRIZES[3] if id==champion else PRIZES[2])
		stats["cup_titles"] = int(stats["cup_titles"])+int(id==champion)
		s["npc_stats"][id] = stats
	cup["npc_prizes_paid"] = true

static func _finish_cup(c: Dictionary, status: String, prize: int) -> void:
	var s: Dictionary = c["aim_hub"]
	var cup: Dictionary = s["cup"]
	cup["status"] = status
	cup["prize"] = prize
	_award_npc_cup(c,cup)
	var reg: Dictionary = s.get("registration",{})
	if reg.get("status","")=="STARTED" and reg.get("roster",[]).has("you") and int(cup.get("seed",-1))==int(reg.get("seed",-2)):
		reg["status"] = "FINISHED"
		reg["bracket"] = cup.duplicate(true)
	s["prize"] = int(s["prize"]) + prize
	if prize > 0:
		var pro := Pro.state(c)
		pro["balance"] = int(pro["balance"]) + prize
	if status == "CHAMPION":
		s["titles"] = int(s["titles"]) + 1
	s["cups"].push_front(cup.duplicate(true))
	while s["cups"].size() > 12:
		s["cups"].pop_back()

static func cup_match(c: Dictionary) -> Dictionary:
	expire(c)
	var cup: Dictionary = state(c)["cup"]
	if cup.get("status", "") != "ACTIVE":
		return {}
	var remaining: Array = cup["remaining"]
	var stage := int(cup["stage"])
	var winners: Array = []
	var own := {}
	for i in range(0, remaining.size(), 2):
		var a_id := str(remaining[i])
		var b_id := str(remaining[i+1])
		var a: Dictionary = c if a_id == "you" else World.profile(c, a_id)
		var b := World.profile(c, b_id)
		if a.is_empty() or b.is_empty():
			_finish_cup(c, "EXPIRED", 0)
			return {}
		var result := simulate(a, b, str(cup["mode"]), int(cup["seed"]) + stage * 100 + i)
		cup["results"].append({"stage": stage, "a": a_id, "b": b_id, "score": "%d:%d" % [result["our_score"], result["enemy_score"]], "winner": a_id if result["won"] else b_id})
		winners.append(a_id if result["won"] else b_id)
		if a_id == "you":
			own = result
	if not own.is_empty():
		_remember(c, own, false)
	cup["remaining"] = winners
	cup["stage"] = stage + 1
	if winners.size() == 1:
		cup["champion"] = winners[0]
		_finish_cup(c, "CHAMPION" if winners[0] == "you" else "ELIMINATED", PRIZES[3] if winners[0] == "you" else PRIZES[stage])
	elif not "you" in winners:
		_finish_npc_bracket(c, cup, winners)
		_finish_cup(c, "ELIMINATED", PRIZES[stage])
	return own

static func _npc_cup_pair(c: Dictionary, cup: Dictionary, a_id: String, b_id: String, stage: int, index: int) -> String:
	var a := World.profile(c, a_id)
	var b := World.profile(c, b_id)
	# Archived or missing contestants cannot crash an unattended bracket.
	var result := simulate(a,b,str(cup["mode"]),int(cup["seed"])+stage*100+index) if not a.is_empty() and not b.is_empty() else {"won":not a.is_empty(),"our_score":13 if not a.is_empty() else 0,"enemy_score":0 if not a.is_empty() else 13}
	var winner := a_id if result["won"] else b_id
	cup["results"].append({"stage": stage, "a": a_id, "b": b_id, "score": "%d:%d" % [result["our_score"], result["enemy_score"]], "winner": winner})
	return winner

static func _finish_npc_bracket(c: Dictionary, cup: Dictionary, winners: Array) -> void:
	while winners.size() > 1:
		var next: Array = []
		for i in range(0, winners.size(), 2):
			next.append(_npc_cup_pair(c, cup, str(winners[i]), str(winners[i+1]), int(cup["stage"]), i))
		winners = next
		cup["stage"] = int(cup["stage"]) + 1
	cup["remaining"] = winners
	if winners.size() == 1:
		cup["champion"] = winners[0]

static func ladder(c: Dictionary) -> Array:
	var rows: Array = [{"id": "you", "name": str(c["player_name"]), "elo": int(state(c)["elo"])}]
	for p in c.get("faceit_players", []):
		rows.append({"id": p["id"], "name": p["name"], "elo": rating(c, p)})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["elo"]) > int(b["elo"]) if int(a["elo"]) != int(b["elo"]) else str(a["id"]) < str(b["id"]))
	return rows
