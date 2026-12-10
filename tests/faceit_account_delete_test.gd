extends SceneTree
const A = preload("res://scripts/faceit_accounts.gd")

func _initialize() -> void:
	var c := {"player_name":"QA", "day":1, "elo":999,"matches":12,"pro_career":{"balance":400},"skill":52.0}
	var s := A.state(c)
	var data := A._fresh()
	data["elo"] = 777
	data["matches"] = 4
	s["own"]["alt_1"] = {"name":"alt","created":1,"data":data,"account_uid":"uid-alt","pin_salt":"salt","pin_digest":A._pin_hash("salt","1234")}
	c["darknet_market"] = {"listings":{"uid-alt":{"seller":"you"}},"history":{}}
	var ok := func(_c): return true
	var fail := func(_c): return false
	s["own"]["alt_1"]["locked"] = true
	assert(A.transition(c,"delete","alt_1","1234",ok)=="REJECTED")
	s["own"]["alt_1"]["locked"] = false
	assert(A.transition(c,"delete","alt_1","bad",ok)=="REJECTED")
	assert(A.transition(c,"delete","alt_1","1234",fail)=="SAVE_FAILED")
	assert(A.state(c)["own"].has("alt_1") and c["darknet_market"]["listings"].has("uid-alt"))
	assert(A.transition(c,"delete","alt_1","1234",ok)=="OK")
	assert(c["elo"]==999 and c["matches"]==12 and not c["darknet_market"]["listings"].has("uid-alt"))
	A.state(c)["own"]["alt_2"]={"name":"alt2","created":1,"data":data.duplicate(true)}
	assert(A.transition(c,"delete","main","",ok)=="OK")
	assert(A.active_id(c)=="alt_2" and c["elo"]==777 and c["matches"]==4 and not A.signed_in(c))
	c["shared_faceit_queue"]={"human":{"phase":"PLAYING"}}
	assert(A.transition(c,"delete","alt_2","",ok)=="BUSY")
	c.erase("shared_faceit_queue")
	assert(A.transition(c,"delete","alt_2","",ok)=="OK")
	assert(not A.has_account(c) and not A.signed_in(c) and c["matches"]==0 and c["elo"]==650)
	assert(c["pro_career"]["balance"]==400 and c["skill"]==52.0)
	print("PASS delete: PIN, save rollback, listing, inactive, active, last, busy, career preserved")
	quit()
