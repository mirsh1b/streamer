extends SceneTree

const D = preload("res://scripts/dynamic_career.gd")
const Ledger = preload("res://scripts/career_contract_data.gd")

func _initialize() -> void:
	var c := {"day":10,"player_name":"Probe","skill":50.0}
	assert(is_zero_approx(D.modifier(c)))
	assert(not c.has("dynamic_career"), "Match power lookup must not mutate career.")
	var s := D.state(c)
	assert(D.choose_goal(c,"DEVELOPMENT"))
	assert(not D.choose_goal(c,"FACEIT FORM"))
	for index in range(5):
		D.activity(c,"TRAINING")
	assert(s["goal"]["status"]=="COMPLETED")
	for index in range(5):
		D.match_result(c,"FACEIT",0.5,false)
	assert(s["phase"]=="CAREER CRISIS")
	assert(D.modifier(c)<0.0)
	var initial := float(s["motivation"])
	for index in range(3):
		D.activity(c,"REST")
	assert(is_equal_approx(float(s["motivation"]),initial+6.0))
	for index in range(5):
		D.match_result(c,"FACEIT",1.5,true)
	assert(s["phase"]=="BREAKTHROUGH")
	var ps := Ledger.state(c)
	ps["contract"]={"tag":"POL","tier":"T3","daily":20,"buyout":1000,"duration":56,"start":10,"end":66}
	ps["bench_since"]=10
	assert(D.request_transfer(c))
	assert(not D.request_transfer(c))
	c["day"]=13
	D.tick(c)
	assert(D.transfer_approved(c))
	assert(D.transfer_fee(c)==650)
	assert(D.withdraw_request(c))
	assert(D.transfer_fee(c)==1000)
	assert(not D.request_transfer(c))
	D.released(c,"POL","test")
	ps["contract"]={}
	assert(not D.transfer_approved(c))
	D.signed(c,"POL","")
	assert(int(s["comebacks"])==1)
	var old := float(s["motivation"])
	D.tick(c)
	D.tick(c)
	assert(is_equal_approx(float(s["motivation"]),old))
	assert(D.choose_goal(c,"FACEIT FORM"))
	c["day"]=30
	D.tick(c)
	assert(s["goal"]["status"]=="FAILED")
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(int(D.state(restored)["comebacks"])==1)
	assert(D.state(restored)["goal"]["status"]=="FAILED")
	print("PASS: dynamic career goals, crisis, recovery, transfers, persistence")
	quit()
