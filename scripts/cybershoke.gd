extends RefCounted

const Activity = preload("res://scripts/npc_activity.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Contracts = preload("res://scripts/career_contract_data.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Injuries = preload("res://scripts/player_injuries.gd")
const NPC_DM_LIMIT := 90
const MAPS := ["MIRAGE", "INFERNO", "ANCIENT"]
const CAPACITY := 20
const PUBLIC_CAPACITY := 18
const STEP := 3
const WINDOW := 15
const PRICES := {"LITE": 5, "PREMIUM": 12}
const WEAPONS := ["AK-47", "M4A1-S", "M4A4", "AWP", "Desert Eagle", "USP-S", "Glock-18"]
const STYLES := ["BALANCED", "TAP", "SPRAY", "FLICK", "MOVEMENT"]

static func stamp(c: Dictionary) -> int:
	return (int(c.get("day",1))-1)*1440+int(Calendar.state(c)["minute"])

static func empty_server() -> Dictionary:
	return {"rows": [], "last": -1}

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("cybershoke",{}) if c.get("cybershoke",{}) is Dictionary else {}
	Schema.fill(s,{"servers": [], "bucket": -1, "roster_until": -1, "queue_server": -1, "ids": {}, "subscription": "FREE", "expires": 0, "session": {}, "last_session": {}, "records": {}, "history": []})
	if s["servers"].size()!=MAPS.size():
		s["servers"] = [empty_server(),empty_server(),empty_server()]
		s["bucket"] = -1
		s["ids"] = {}
	if not str(s["subscription"]) in ["FREE","LITE","PREMIUM"]:
		s["subscription"] = "FREE"
	c["cybershoke"] = s
	_migrate_records(s)
	return s

# Discard only transient connections on reload. Completed practice and records
# already live in the regular career save; never re-award a partial window.
static func recover(c: Dictionary) -> void:
	var s := state(c)
	s["servers"] = [empty_server(),empty_server(),empty_server()]
	if not s["session"].is_empty():
		finish(c)
	s["queue_server"] = -1
	s["bucket"] = -1
	s["roster_until"] = -1
	s["ids"] = {}

static func tier(c: Dictionary) -> String:
	var s := state(c)
	return str(s["subscription"]) if int(s["expires"])>stamp(c) else "FREE"

static func buy(c: Dictionary, plan: String) -> bool:
	if not PRICES.has(plan) or not state(c)["session"].is_empty():
		return false
	var s := state(c)
	var old := tier(c)
	if old=="PREMIUM" and plan=="LITE":
		return false
	var balance := Contracts.state(c)
	var cost := int(PRICES[plan])
	# Upgrades charge only the remaining proportional difference. A renewal
	# of the same plan extends time; no automatic renewal or real money.
	var until := stamp(c)+30*1440
	if old==plan:
		until = int(s["expires"])+30*1440
	elif old=="LITE" and plan=="PREMIUM":
		until = int(s["expires"])
		cost = maxi(1,ceili(float(int(PRICES[plan])-int(PRICES[old]))*float(until-stamp(c))/(30.0*1440.0)))
	if int(balance["balance"])<cost:
		return false
	balance["balance"] = int(balance["balance"])-cost
	s["subscription"] = plan
	s["expires"] = until
	return true

static func weapon_mode(weapon: String) -> String:
	return "AWP" if weapon=="AWP" else ("RIFLE" if weapon in WEAPONS.slice(0,3) else "PISTOL")

static func styles(weapon: String) -> Array:
	return STYLES.duplicate() if weapon_mode(weapon)=="RIFLE" else ["BALANCED","TAP","FLICK","MOVEMENT"]

static func focus(weapon: String, style: String) -> Array:
	match style:
		"TAP": return ["aim","crosshair"]
		"SPRAY": return ["spray","aim"] if weapon_mode(weapon)=="RIFLE" else ["aim","crosshair"]
		"FLICK": return ["reaction","aim"]
		"MOVEMENT": return ["movement","crosshair"]
		_: return {"RIFLE":["aim","spray","crosshair"],"PISTOL":["aim","reaction","movement"],"AWP":["reaction","aim","crosshair"]}[weapon_mode(weapon)]

static func power(p: Dictionary, weapon: String, style: String) -> float:
	var attrs: Dictionary = Attributes.ensure(p)["attributes"]
	var keys := focus(weapon,style)
	var total := 0.0
	for key in Attributes.MECHANICS:
		total += float(attrs[key])* (0.50/float(keys.size()) if key in keys else 0.50/float(Attributes.MECHANICS.size()-keys.size()))
	return clampf(total+Form.modifier(Form.ensure(p)),1.0,100.0)

static func hit_chance(p: float, other: float) -> float:
	return clampf(1.0/(1.0+exp((other-p)/17.0)),0.08,0.92)

static func npc_style(p: Dictionary, weapon: String) -> String:
	# A stable personal preference, biased toward the player's strongest skill.
	var a: Dictionary = Attributes.ensure(p)["attributes"]
	var options := styles(weapon)
	var best := "BALANCED"
	var best_value := -1.0
	for candidate in options:
		var value := Attributes.average(a,focus(weapon,str(candidate)))+float(posmod((str(p["id"])+"/dm/"+str(candidate)).hash(),15))-7.0
		if value>best_value:
			best_value = value
			best = str(candidate)
	return best

static func npc_minutes(p: Dictionary,day: int) -> int:
	var ledger: Dictionary = p.get("dm_practice",{}) if p.get("dm_practice",{}) is Dictionary else {}
	return int(ledger.get("minutes",0)) if int(ledger.get("day",-1))==day else 0

static func _npc_load(p: Dictionary,weapon: String,style: String,day: int,minutes: int,opponents: int) -> void:
	if minutes<=0 or opponents<1:
		return
	var before := npc_minutes(p,day)
	var credit := mini(minutes,maxi(0,NPC_DM_LIMIT-before))
	p["dm_practice"] = {"day":day,"minutes":mini(NPC_DM_LIMIT,before+minutes)}
	var form := Form.ensure(p)
	form["fatigue"] = minf(100.0,float(form["fatigue"])+float(minutes)*0.16)
	if credit>0 and opponents>=2:
		Attributes.practice_dm_npc(p,focus(weapon,style),float(credit)/15.0*clampf(float(opponents)/10.0,0.65,1.0))

static func _row_profile(c: Dictionary,r: Dictionary) -> Dictionary:
	if str(r["id"])=="you":
		return c
	var slot := int(r.get("slot",-1))
	var players: Array = c.get("faceit_players",[])
	if slot>=0 and slot<players.size() and str(players[slot].get("id",""))==str(r["id"]):
		return players[slot]
	return World.profile(c,str(r["id"]))

static func _refresh_power(p: Dictionary,r: Dictionary) -> void:
	var strength := power(p,str(r["weapon"]),str(r["style"]))
	r["power"] = strength
	r["hs_rate"] = 0.12 if r["weapon"]=="AWP" else clampf(0.20+strength*0.004+(0.10 if r["style"]=="TAP" else 0.0),0.15,0.78)
	r["elo"] = int(p.get("elo",r["elo"]))
	r["slot"] = int(p.get("population_slot",-1))
	if str(r["id"])!="you":
		r["pro"] = Activity.category(p) in Activity.PRO_KINDS

static func row(p: Dictionary, weapon: String, style: String = "BALANCED") -> Dictionary:
	var strength := power(p,weapon,style)
	var hs_rate := 0.12 if weapon=="AWP" else clampf(0.20+strength*0.004+(0.10 if style=="TAP" else 0.0),0.15,0.78)
	return {"id": str(p["id"]), "slot": int(p.get("population_slot",-1)), "name": str(p.get("name",p["id"])), "elo": int(p.get("elo",650)), "pro": Activity.category(p) in Activity.PRO_KINDS, "weapon": weapon, "style": style, "power": strength, "hs_rate": hs_rate,"k":0,"d":0,"hs":0,"sample_k":0,"sample_d":0,"sample_hs":0,"sample_minutes":0}

static func target_load(server: int, at: int) -> int:
	var hour := posmod(at,1440)/60.0
	var peak := exp(-pow((hour-20.0)/5.5,2.0))
	var noise := posmod(("dm/%d/%d"%[server,floori(float(at)/WINDOW)]).hash(),7)-3
	return clampi(roundi(4.0+peak*15.0)+noise+(1-server),0,CAPACITY)

# Stable differences in interest, not ELO gates. Club training and real FACEIT
# rooms take precedence; a person can appear on only one DM server.
static func wants(c: Dictionary, p: Dictionary, day: int, minute: int, bucket: int) -> bool:
	if npc_minutes(p,day)>=NPC_DM_LIMIT or Injuries.blocked(p,day):
		return false
	var status := Activity.routine_status(c,p,day,minute)
	if not status in ["ONLINE","FACEIT LIMIT REACHED","WEEKLY FACEIT LIMIT"]:
		return false
	var category := Activity.category(p)
	var baseline := int({"T1":38,"T2":45,"T3":48,"GRINDER":54,"TALENT":55,"STUDENT":26,"CASUAL":18,"STREAMER":32,"VETERAN":15,"SEMI_PRO":42}.get(category,25))
	var affinity := posmod((str(p["id"])+"/dm-interest").hash(),71)-35
	return posmod(("%s/%d/dm"%[p["id"],bucket]).hash(),100)<clampi(baseline+affinity,3,85)

static func sync(c: Dictionary, at: int, excluded: Array = []) -> void:
	var s := state(c)
	var bucket := floori(float(at)/WINDOW)
	var day := floori(float(at)/1440.0)+1
	var minute := posmod(at,1440)
	var forbidden := Rules.live_owners(c)
	for id in excluded:
		forbidden[str(id)] = true
	var active: Dictionary = s["session"]
	if int(s["bucket"])==bucket:
		# Party membership or another activity may change without advancing time.
		for server in s["servers"]:
			var rows: Array = server["rows"]
			for i in range(rows.size()-1,-1,-1):
				if forbidden.has(str(rows[i]["id"])) and rows[i]["id"]!="you":
					rows.remove_at(i)
		_reindex(s)
		return
	var players: Array = c.get("faceit_players",[])
	var by_id := {}
	for p in players:
		by_id[str(p["id"])] = p
	var used := forbidden.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = ("dm-roster/%d"%bucket).hash()
	for index in range(MAPS.size()):
		var server: Dictionary = s["servers"][index]
		var player_here := not active.is_empty() and int(active.get("server",-1))==index
		var cap := CAPACITY-int(player_here)
		var target := mini(cap,target_load(index,at))
		var rows: Array = []
		for old in server["rows"]:
			var id := str(old.get("id",""))
			if id=="you" or used.has(id) or not by_id.has(id) or rows.size()>=target:
				continue
			var p: Dictionary = by_id[id]
			if posmod(("%s/%d/leave"%[id,bucket]).hash(),100)<22 or not Activity.routine_status(c,p,day,minute) in ["ONLINE","FACEIT LIMIT REACHED","WEEKLY FACEIT LIMIT"] or Moderation.banned(c,id,day):
				continue
			if npc_minutes(p,day)>=NPC_DM_LIMIT or Injuries.blocked(p,day):
				continue
			_refresh_power(p,old)
			# Reserve seats beyond 18 for paying NPCs as well as the player.
			if rows.size()>=PUBLIC_CAPACITY-int(player_here and tier(c)=="FREE") and posmod((id+"/dm-pass").hash(),100)>=18:
				continue
			rows.append(old)
			used[id] = true
		var fill_target := target
		if int(s["queue_server"])==index and not player_here:
			fill_target = mini(target,(PUBLIC_CAPACITY if tier(c)=="FREE" else CAPACITY)-1)
		if not players.is_empty():
			var offset := rng.randi_range(0,players.size()-1)
			for j in range(players.size()):
				if rows.size()>=fill_target:
					break
				var p: Dictionary = players[(offset+j)%players.size()]
				var id := str(p["id"])
				if used.has(id) or posmod((id+"/dm-server").hash(),3)!=index or (rows.size()>=PUBLIC_CAPACITY-int(player_here and tier(c)=="FREE") and posmod((id+"/dm-pass").hash(),100)>=18):
					continue
				if not wants(c,p,day,minute,bucket) or Moderation.banned(c,id,day):
					continue
				var w := str(WEAPONS[posmod((id+"/dm-weapon").hash(),WEAPONS.size())])
				Activity.recover_break(p,day,minute)
				rows.append(row(p,w,npc_style(p,w)))
				used[id] = true
		if player_here:
			var own := row(World.player_profile(c),str(active["weapon"]),str(active["style"]))
			for old in server["rows"]:
				if old["id"]=="you":
					own = old
					break
			rows.append(own)
		server["rows"] = rows
		server["last"] = at
	s["bucket"] = bucket
	s["roster_until"] = (bucket+1)*WINDOW
	_reindex(s)

static func _reindex(s: Dictionary) -> void:
	var ids := {}
	for server in s["servers"]:
		for p in server["rows"]:
			if p["id"]!="you":
				ids[str(p["id"])] = true
	s["ids"] = ids

static func has_pro(c: Dictionary, server: int) -> bool:
	for p in state(c)["servers"][server]["rows"]:
		if p["id"]!="you" and bool(p.get("pro",false)):
			return true
	return false

static func can_join(c: Dictionary, index: int) -> bool:
	return index>=0 and index<MAPS.size() and state(c)["session"].is_empty() and state(c)["servers"][index]["rows"].size()<(PUBLIC_CAPACITY if tier(c)=="FREE" else CAPACITY)

static func reason(c: Dictionary) -> String:
	# The shared calendar blocks training during medical leave in newer careers.
	if c.get("condition",{}).has("injury") and Calendar.reason(c,"AIM_DUEL").begins_with("Injured."):
		return "INJURED"
	if int(Calendar.state(c)["energy"])<1:
		return "ENERGY"
	if float(Form.ensure(c)["fatigue"])>=Calendar.FATIGUE_LIMIT:
		return "FATIGUE"
	var minute := int(Calendar.state(c)["minute"])
	if minute<Calendar.CUP_TIME and minute+STEP>=Calendar.CUP_TIME and Cups.player_reserve(c,int(c["day"]))>0:
		return "CLUB"
	return ""

static func join(c: Dictionary, index: int, weapon: String, style: String) -> bool:
	if not can_join(c,index) or not reason(c).is_empty() or not weapon in WEAPONS or not style in styles(weapon):
		return false
	var s := state(c)
	# Settle elapsed NPC time before joining; no backdated kills for the user.
	var server: Dictionary = s["servers"][index]
	var now := stamp(c)
	_simulate(c,index,maxi(0,now-int(server["last"])),now)
	server["last"] = now
	s["session"] = {"server":index,"weapon":weapon,"style":style,"start":Calendar.stamp(c),"minutes":0,"k":0,"d":0,"hs":0,"energy":0,"gain":{},"encounters":{},"day":int(c.get("day",1))}
	server["rows"].append(row(World.player_profile(c),weapon,style))
	return true

static func change_loadout(c: Dictionary, weapon: String, style: String) -> bool:
	var s := state(c)
	var active: Dictionary = s["session"]
	if active.is_empty() or not weapon in WEAPONS or not style in styles(weapon):
		return false
	if active["weapon"]==weapon and active["style"]==style:
		return true
	active["weapon"] = weapon
	active["style"] = style
	for p in s["servers"][int(active["server"])]["rows"]:
		if p["id"]=="you":
			var fresh := row(World.player_profile(c),weapon,style)
			for key in ["weapon","style","power","hs_rate","sample_k","sample_d","sample_hs","sample_minutes"]:
				p[key] = fresh[key]
	return true

# Store best windows by historical map, weapon and FACEIT level. A single
# overall PB cannot answer filtered queries. Daily buckets retain 30 days.
static func _better(a: Dictionary,b: Dictionary) -> bool:
	return int(a.get("k",0))>int(b.get("k",0)) if int(a.get("k",0))!=int(b.get("k",0)) else int(a.get("d",0))<int(b.get("d",0))

static func _record_key(r: Dictionary) -> String:
	return "%s|%s|%s|%d"%[str(r.get("id","")),str(r.get("map","")),str(r.get("weapon","")),Rules.level(int(r.get("elo",650)))]

static func _store_best(bucket: Dictionary,key: String,r: Dictionary) -> void:
	var old: Dictionary = bucket.get(key,{})
	if old.is_empty() or _better(r,old):
		bucket[key] = r

static func _migrate_records(s: Dictionary) -> void:
	if not s.get("record_scopes") is Dictionary:
		s["record_scopes"] = {}
	if not s.get("record_days") is Dictionary:
		s["record_days"] = {}
	if bool(s.get("records_v2",false)):
		return
	for r in Schema.dictionary_rows(s["records"].values()):
		_store_best(s["record_scopes"],_record_key(r),r)
		var day := str(int(r.get("day",0)))
		if not s["record_days"].has(day):
			s["record_days"][day] = {}
		_store_best(s["record_days"][day],_record_key(r),r)
	s["records_v2"] = true

static func _prune_records(s: Dictionary,day: int) -> void:
	if int(s.get("records_pruned_day",-1))==day:
		return
	s["records_pruned_day"] = day
	for key in s["record_days"].keys():
		if int(key)<day-29:
			s["record_days"].erase(key)
	# Bound long generational saves while keeping the player's own PBs.
	var scopes: Dictionary = s["record_scopes"]
	if scopes.size()>8000:
		var keys := scopes.keys()
		keys.sort_custom(func(a,b): return _better(scopes[b],scopes[a]))
		for key in keys:
			if scopes.size()<=8000:
				break
			if str(scopes[key].get("id",""))!="you":
				scopes.erase(key)

static func _score(c: Dictionary, p: Dictionary, index: int, end: int) -> void:
	var s := state(c)
	var key := str(p["id"])
	var day := floori(float(maxi(0,end-1))/1440.0)+1
	_prune_records(s,day)
	var r := {"id":key,"name":p["name"],"elo":p["elo"],"weapon":p["weapon"],"map":MAPS[index],"k":int(p["sample_k"]),"d":int(p["sample_d"]),"hs":int(p["sample_hs"]),"day":day}
	_store_best(s["records"],key,r)
	var scope := _record_key(r)
	_store_best(s["record_scopes"],scope,r)
	var day_key := str(day)
	if not s["record_days"].has(day_key):
		s["record_days"][day_key] = {}
	_store_best(s["record_days"][day_key],scope,r)
	# Keep legacy absolute PBs bounded as before.
	if s["records"].size()>1600:
		var weakest := ""
		var minimum := 100000
		for id in s["records"]:
			if id!="you" and int(s["records"][id].get("k",0))<minimum:
				minimum = int(s["records"][id].get("k",0))
				weakest = str(id)
		if not weakest.is_empty():
			s["records"].erase(weakest)

static func records(c: Dictionary,map_filter: String = "",weapon_filter: String = "",days: int = 0,level: int = 0) -> Array:
	var s := state(c)
	var today := int(c.get("day",1))
	_prune_records(s,today)
	var buckets: Array = []
	if days<=0:
		buckets.append(s["record_scopes"])
	else:
		for key in s["record_days"]:
			if int(key)>=today-clampi(days,1,30)+1 and int(key)<=today:
				buckets.append(s["record_days"][key])
	var best := {}
	for bucket in buckets:
		for r in bucket.values():
			if not r is Dictionary:
				continue
			if not map_filter.is_empty() and str(r.get("map",""))!=map_filter:
				continue
			if not weapon_filter.is_empty() and str(r.get("weapon",""))!=weapon_filter:
				continue
			if level>0 and Rules.level(int(r.get("elo",650)))!=level:
				continue
			_store_best(best,str(r.get("id","")),r)
	var rows := best.values()
	rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return _better(a,b) if int(a.get("k",0))!=int(b.get("k",0)) or int(a.get("d",0))!=int(b.get("d",0)) else str(a.get("id",""))<str(b.get("id","")))
	return rows

static func _simulate(c: Dictionary,index: int,minutes: int,end: int) -> void:
	# Joining halfway into a roster window can leave different sample offsets.
	# Split at the next completed 15-minute sample rather than dropping it.
	var cursor := end-minutes
	while cursor<end:
		var step := end-cursor
		var rows: Array = state(c)["servers"][index]["rows"]
		if rows.size()>=6:
			for participant in rows:
				step = mini(step,WINDOW-clampi(int(participant.get("sample_minutes",0)),0,WINDOW-1))
		_simulate_slice(c,index,step,cursor+step)
		cursor += step

static func _simulate_slice(c: Dictionary,index: int,minutes: int,end: int) -> void:
	if minutes<=0:
		return
	var s := state(c)
	var rows: Array = s["servers"][index]["rows"]
	var n := rows.size()
	if n<2:
		for p in rows:
			_reset_sample(p)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = ("dm-score/%d/%d/%d"%[index,end,minutes]).hash()
	var counts := {}
	var active: Dictionary = s["session"]
	var connected := not active.is_empty() and int(active.get("server",-1))==index
	var encounters: Dictionary = active.get("encounters",{}) if connected else {}
	var profiles := {}
	for p in rows:
		counts[p["id"]] = [0,0,0]
		var profile := _row_profile(c,p)
		if not profile.is_empty():
			profiles[p["id"]] = profile
			_refresh_power(profile,p)
	var density := clampf(float(n-1)/13.0,0.16,1.0)
	for i in range(roundi(float(n*minutes)*density)):
		var a := rng.randi_range(0,n-1)
		var b := posmod(a+rng.randi_range(1,n-1),n)
		var one: Dictionary = rows[a]
		var two: Dictionary = rows[b]
		var chance := hit_chance(float(one["power"]),float(two["power"]))
		for shot in range(rng.randi_range(2,5)):
			var winner: Dictionary = one if rng.randf()<chance else two
			var loser: Dictionary = two if winner==one else one
			counts[winner["id"]][0] += 1
			counts[loser["id"]][1] += 1
			counts[winner["id"]][2] += int(rng.randf()<float(winner["hs_rate"]))
			if connected and (winner["id"]=="you" or loser["id"]=="you"):
				var other: Dictionary = loser if winner["id"]=="you" else winner
				var contact := str(other["id"])
				var encounter: Dictionary = encounters.get(contact,{"wins":0,"losses":0})
				var result_key := "wins" if winner["id"]=="you" else "losses"
				encounter[result_key] = int(encounter[result_key])+1
				encounters[contact] = encounter
	for p in rows:
		var count: Array = counts[p["id"]]
		for i in range(3):
			var key := str(["k","d","hs"][i])
			p[key] = int(p[key])+int(count[i])
		if n>=6 and int(p["sample_minutes"])+minutes<=WINDOW:
			p["sample_minutes"] = int(p["sample_minutes"])+minutes
			p["sample_k"] = int(p["sample_k"])+int(count[0])
			p["sample_d"] = int(p["sample_d"])+int(count[1])
			p["sample_hs"] = int(p["sample_hs"])+int(count[2])
			if int(p["sample_minutes"])==WINDOW:
				_score(c,p,index,end)
				_reset_sample(p)
		else:
			_reset_sample(p)
		if p["id"]=="you" and connected:
			active["k"] = p["k"]
			active["d"] = p["d"]
			active["hs"] = p["hs"]
		elif profiles.has(p["id"]):
			var profile: Dictionary = profiles[p["id"]]
			_npc_load(profile,str(p["weapon"]),str(p["style"]),floori(float(maxi(0,end-1))/1440.0)+1,minutes,n-1)
			_refresh_power(profile,p)
	if connected:
		active["encounters"] = encounters

static func _reset_sample(p: Dictionary) -> void:
	for key in ["sample_k","sample_d","sample_hs","sample_minutes"]:
		p[key] = 0

# NPC simulation is batched in fifteen-minute windows; the connected server
# updates every three game minutes. Roster changes happen at window boundaries.
static func advance(c: Dictionary,start: int,minutes: int,excluded: Array = []) -> Array:
	var s := state(c)
	var occupied := {}
	var cursor := start
	var end := start+maxi(0,minutes)
	while cursor<end:
		sync(c,cursor,excluded)
		occupied.merge(s["ids"])
		var boundary := (floori(float(cursor)/WINDOW)+1)*WINDOW
		var stop := mini(end,boundary)
		for index in range(MAPS.size()):
			var server: Dictionary = s["servers"][index]
			var playing: bool = not s["session"].is_empty() and int(s["session"]["server"])==index
			if stop==boundary or playing:
				_simulate(c,index,clampi(stop-int(server["last"]),0,WINDOW),stop)
				server["last"] = stop
		cursor = stop
	if end%WINDOW==0:
		sync(c,end,excluded)
	occupied.merge(s["ids"])
	return occupied.keys()

static func train_step(c: Dictionary) -> bool:
	var s := state(c)
	var active: Dictionary = s["session"]
	if active.is_empty() or not reason(c).is_empty():
		return false
	var server: Dictionary = s["servers"][int(active["server"])]
	var opponents: int = server["rows"].size()-1
	Calendar.add_energy(c,-1)
	active["energy"] = int(active["energy"])+1
	active["minutes"] = int(active["minutes"])+STEP
	var form := Form.ensure(c)
	form["fatigue"] = minf(100.0,float(form["fatigue"])+0.8)
	form["strain"] = minf(60.0,Form.strain(form)+0.08)
	if opponents>=2:
		var gains := Attributes.practice_dm(c,focus(str(active["weapon"]),str(active["style"])),clampf(float(opponents)/10.0,0.65,1.0))
		for key in gains:
			active["gain"][key] = float(active["gain"].get(key,0.0))+float(gains[key])
	for p in server["rows"]:
		if p["id"]=="you":
			p["power"] = power(c,str(active["weapon"]),str(active["style"]))
	return true

static func finish(c: Dictionary) -> Dictionary:
	var s := state(c)
	var active: Dictionary = s["session"]
	if active.is_empty():
		return {}
	var index := int(active.get("server",-1))
	if index>=0 and index<MAPS.size():
		var rows: Array = s["servers"][index]["rows"]
		for i in range(rows.size()-1,-1,-1):
			if rows[i]["id"]=="you":
				rows.remove_at(i)
	if int(active.get("minutes",0))>0:
		active["map"] = str(MAPS[index]) if index>=0 and index<MAPS.size() else ""
		_update_personal(s,active)
		if int(active.get("minutes",0))>=15:
			Rules.record_dm_encounters(c,active.get("encounters",{}))
		s["last_session"] = active.duplicate(true)
		s["history"].push_front(active.duplicate(true))
		while s["history"].size()>20:
			s["history"].pop_back()
		Calendar.record(c,"DEATHMATCH",str(active.get("start","")),"%d min · %d/%d"%[int(active.get("minutes",0)),int(active.get("k",0)),int(active.get("d",0))])
	s["session"] = {}
	return active

# Lifetime totals are exact for new sessions. Older saves can recover only
# the most recent sessions they actually retained, never invent missing history.
static func personal(c: Dictionary) -> Dictionary:
	var s := state(c)
	if not s.get("personal") is Dictionary:
		s["personal"] = {"sessions":0,"minutes":0,"k":0,"d":0,"hs":0,"energy":0,"gain":{}}
		for session in Schema.dictionary_rows(s["history"]):
			_update_personal(s,session)
	return s["personal"]

static func _update_personal(s: Dictionary,session: Dictionary) -> void:
	if not s.get("personal") is Dictionary:
		s["personal"] = {"sessions":0,"minutes":0,"k":0,"d":0,"hs":0,"energy":0,"gain":{}}
		for old in Schema.dictionary_rows(s["history"]):
			_update_personal(s,old)
	var total: Dictionary = s["personal"]
	total["sessions"] = int(total.get("sessions",0))+1
	for key in ["minutes","k","d","hs","energy"]:
		total[key] = int(total.get(key,0))+int(session.get(key,0))
	for key in session.get("gain",{}):
		total["gain"][key] = float(total["gain"].get(key,0.0))+float(session["gain"][key])
