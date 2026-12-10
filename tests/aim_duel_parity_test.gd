extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Aim = preload("res://scripts/aim_hub.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Market = preload("res://scripts/skin_market.gd")

static func check(ok: bool, message: String) -> int:
	print("PASS " if ok else "FAIL ",message)
	return 0 if ok else 1

static func played(c: Dictionary,id: String) -> int:
	return int(Aim.state(c)["npc_stats"].get(id,{}).get("played",0))

static func offset(c: Dictionary,id: String) -> int:
	return int(Aim.state(c)["npc_delta"].get(id,0))

static func recent(c: Dictionary,id: String) -> Dictionary:
	var rows: Array = Aim.state(c)["npc_stats"].get(id,{}).get("recent",[])
	return rows[0] if not rows.is_empty() else {}

static func prepare(p: Dictionary) -> void:
	Attr.ensure(p)
	Form.ensure(p)["practice_rust"] = 4.0

static func run() -> int:
	var failures := 0
	var base := Data.fresh_career()
	base["player_name"] = "Aim parity QA"
	World.ensure_world(base)
	Accounts.state(base)["signed_in"] = true
	var ids: Array = []
	var friendly_id := ""
	for minute in range(960,1380,5):
		Calendar.state(base)["minute"] = minute
		ids = Aim.opponents(base,7,42)
		if ids.size()<2: continue
		for id in ids:
			Rules.social(base)["duel_offers"][id] = {"day":1,"expires":3,"mode":"RIFLE"}
			if Rules.duel_offer_reason(base,id).is_empty():
				friendly_id = id
				break
		if not friendly_id.is_empty(): break
	if friendly_id.is_empty():
		return check(false,"available signed-in friendly opponent")
	var c := base.duplicate(true)
	Rules.social(c)["duel_offers"].clear()
	var refused := Rules.conflict_duel(c,friendly_id,12,false)
	failures += check(refused["status"]=="REFUSED" and not Rules.social(c)["duel_offers"].has(friendly_id),"refusal is explicit and creates no fake invitation")
	var accepted := Rules.conflict_duel(c,friendly_id,12,true)
	failures += check(accepted["status"]=="ACCEPTED" and Rules.social(c)["duel_offers"].has(friendly_id),"match conflict creates a playable challenge")
	failures += check(Rules.conflict_duel(c,friendly_id,13,false)["status"]=="ACCEPTED","duplicate challenge retains earlier agreement")
	c["last_match"]={"incidents":[{"duel_challenge":accepted}]}
	var saved: Dictionary=JSON.parse_string(JSON.stringify(c))
	failures += check(Rules.decline_duel_offer(saved,friendly_id) and saved["last_match"]["incidents"][0]["duel_challenge"]["status"]=="CANCELLED","reloaded invitation cancels and records outcome")
	var expired := c.duplicate(true)
	expired["day"]=int(accepted["expires"])
	failures += check(not Rules.social(expired)["duel_offers"].has(friendly_id),"challenge expiry is enforced")
	failures += check(expired["last_match"]["incidents"][0]["duel_challenge"]["status"]=="EXPIRED","expiry is recorded in match history")
	for invalid in [null,12,{"expires":"broken"},{"expires":3,"mode":"MISSING"},{"expires":INF}]:
		var damaged := c.duplicate(true)
		damaged["faceit_social"]["duel_offers"][friendly_id]=invalid
		failures += check(not Rules.social(damaged)["duel_offers"].has(friendly_id),"invalid invitation removed before launch")
		failures += check(damaged["last_match"]["incidents"][0]["duel_challenge"]["status"]=="UNAVAILABLE","invalid invitation outcome recorded")
	var p := World.profile(c,friendly_id)
	prepare(p)
	var initial_steps := int(Form.ensure(p)["steps"])
	var initial_elo := offset(c,friendly_id)
	var initial_played := played(c,friendly_id)
	var result := Aim.play_challenge(c,friendly_id,42)
	failures += check(not result.is_empty(),"friendly duel played")
	failures += check(c["last_match"]["incidents"][0]["duel_challenge"]["status"]=="PLAYED" and not Rules.social(c)["duel_offers"].has(friendly_id),"completed post-match challenge is consumed and recorded")
	failures += check(Aim.play_challenge(c,friendly_id,42).is_empty(),"completed challenge cannot be replayed")
	failures += check(float(Form.ensure(p)["practice_rust"])<4.0,"friendly NPC gets practice")
	failures += check(int(Form.ensure(p)["steps"])==initial_steps+1 and played(c,friendly_id)==initial_played+1,"friendly NPC gets one condition step and match record")
	failures += check(offset(c,friendly_id)==initial_elo and not bool(recent(c,friendly_id).get("ranked",true)),"friendly remains unranked")
	c = base.duplicate(true)
	p = World.profile(c,friendly_id)
	prepare(p)
	initial_steps = int(Form.ensure(p)["steps"])
	initial_elo = offset(c,friendly_id)
	var human_elo := int(Aim.state(c)["elo"])
	Market.bootstrap(c)
	Aim._cup_wallet(c,"you")["balance"] = 100
	Aim._cup_wallet(c,friendly_id)["balance"] = 100
	var s := Aim.state(c)
	s["money_offer_day"] = int(c["day"])
	s["money_offer"] = {"id":friendly_id,"mode":"AWP","stake":25,"expires":int(Calendar.state(c)["minute"])+5,"text":"QA"}
	result = Aim.play_money(c,42)
	failures += check(not result.is_empty(),"cash duel played")
	failures += check(int(Form.ensure(p)["steps"])==initial_steps+1,"cash NPC gets condition step")
	failures += check(float(Form.ensure(p)["practice_rust"])<4.0,"cash NPC gets practice")
	failures += check(offset(c,friendly_id)==initial_elo and int(Aim.state(c)["elo"])==human_elo,"cash ranked Elo offsets unchanged")
	failures += check(int(Aim._cup_wallet(c,"you")["balance"])+int(Aim._cup_wallet(c,friendly_id)["balance"])==200 and absi(int(Aim._cup_wallet(c,"you")["balance"])-100)==25,"cash settlement conserves both wallets")
	failures += check(Aim.play_money(c,42).is_empty(),"cash offer cannot be replayed")
	for human_first in [true,false]:
		c = base.duplicate(true)
		p = World.profile(c,friendly_id)
		prepare(p)
		initial_steps = int(Form.ensure(p)["steps"])
		initial_elo = offset(c,friendly_id)
		initial_played = played(c,friendly_id)
		s = Aim.state(c)
		var pair := ["you",friendly_id] if human_first else [friendly_id,"you"]
		s["cup"] = {"status":"ACTIVE","capacity":4,"mode":"RIFLE","stage":1,"remaining":pair,"roster":pair.duplicate(),"results":[],"deadline":99,"seed":9123,"first_prize":80,"second_prize":20}
		var maps := 0
		while s["cup"]["status"]=="ACTIVE" and maps<3:
			result = Aim.cup_match(c)
			if result.is_empty(): break
			maps += 1
			var row := recent(c,friendly_id)
			failures += check(int(row.get("score",-1))==int(result["enemy_score"]) and int(row.get("against",-1))==int(result["our_score"]) and str(row.get("opponent",""))=="you" and not bool(row.get("ranked",true)),"BO3 map %d correct NPC perspective (human first=%s)"%[maps,human_first])
		failures += check(maps>=2 and s["cup"]["status"]!="ACTIVE","BO3 completed")
		failures += check(played(c,friendly_id)==initial_played+maps and int(Form.ensure(p)["steps"])==initial_steps+maps,"BO3 NPC counted exactly once per real map")
		failures += check(float(Form.ensure(p)["practice_rust"])<4.0,"BO3 NPC gets practice")
		failures += check(offset(c,friendly_id)==initial_elo and Aim.cup_match(c).is_empty(),"BO3 no ranked Elo or duplicate completion")
	c = base.duplicate(true)
	var a := str(ids[0])
	var b := str(ids[1])
	var cup := {"capacity":4,"mode":"PISTOL","seed":42,"results":[]}
	var before_a := played(c,a)
	var before_b := played(c,b)
	Aim._npc_cup_pair(c,cup,a,b,1,0)
	var real_maps: int = cup["results"][0]["maps"].size()
	failures += check(real_maps>=2 and real_maps<=3 and played(c,a)==before_a+real_maps and played(c,b)==before_b+real_maps,"NPC-only final counts all real maps for both")
	before_a = played(c,a)
	Aim._npc_cup_pair(c,cup,a,"missing-qa-id",0,0)
	failures += check(played(c,a)==before_a and bool(cup["results"].back()["forfeit"]),"walkover does not create played match")
	print("AIM PARITY FAILURES: ",failures)
	return failures

func _initialize() -> void:
	quit(0 if run()==0 else 1)
