extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const Data = preload("res://scripts/game_data.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Wallet = preload("res://scripts/career_contract_data.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c := Data.fresh_career()
	c["day"] = 20
	Calendar.state(c)["minute"] = 1200
	var roster := []
	var rows := []
	for i in range(20):
		var p := {"id":"queue_probe_%d"%i,"name":"Probe %d"%i,"elo":1500,"skill":65.0,"population_slot":i}
		Attr.ensure(p)
		Form.ensure(p)
		roster.append(p)
		rows.append(DM.row(p,"AK-47"))
	c["faceit_players"] = roster
	var s := DM.state(c)
	s["servers"][0]["rows"] = rows
	s["servers"][0]["last"] = DM.stamp(c)
	s["bucket"] = floori(float(DM.stamp(c))/DM.WINDOW)
	var count := rows.size()
	assert(not DM.can_join(c,0))
	assert(DM.queue(c,0) and not DM.queue(c,1))
	Wallet.state(c)["balance"] = 50
	assert(DM.buy(c,"PREMIUM"))
	assert(not DM.can_join(c,0) and rows.size()==count)
	DM.cancel_queue(c)
	assert(int(s["queue_server"])==-1)
	rows.pop_back()
	assert(DM.can_join(c,0))
	assert(DM.join(c,0,"AK-47","TAP"))
	assert(s["servers"][0]["rows"].size()==20)
	assert(not DM.queue(c,0))
	for step in range(5):
		assert(DM.train_step(c))
		DM._simulate(c,0,3,DM.stamp(c)+3)
		Calendar.state(c)["minute"] += 3
	var first_npc: Dictionary = rows[0]
	var npc_k := int(first_npc["k"])
	var aim := float(Attr.ensure(c)["attributes"]["aim"])
	var active_minutes := int(s["session"]["minutes"])
	var restored := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	DM.recover(restored)
	var rs := DM.state(restored)
	assert(rs["session"].is_empty() and int(rs["queue_server"])==-1)
	assert(DM.personal(restored)["sessions"]==1 and DM.personal(restored)["minutes"]==active_minutes)
	assert(is_equal_approx(float(Attr.ensure(restored)["attributes"]["aim"]),aim))
	assert(int(rs["servers"][0]["rows"][0]["k"])==npc_k)
	assert(rs["servers"][0]["rows"].size()==19)
	DM.recover(restored)
	assert(DM.personal(restored)["sessions"]==1)
	assert(is_equal_approx(float(Attr.ensure(restored)["attributes"]["aim"]),aim))
	var stale := Data.fresh_career()
	stale["cybershoke"] = {"servers":"invalid","records":null,"history":null,"session":[],"subscription":"LITE","expires":99999}
	DM.recover(stale)
	assert(DM.tier(stale)=="PREMIUM" and DM.state(stale)["servers"].size()==3)
	assert(DM.state(stale)["session"].is_empty())
	print("PASS: queue cancellation, reserved capacity, no eviction, server scoreboard persistence and idempotent recovery")
	quit()
