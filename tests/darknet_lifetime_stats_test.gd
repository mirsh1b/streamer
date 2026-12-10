extends SceneTree
const Accounts=preload("res://scripts/faceit_accounts.gd")
const World=preload("res://scripts/faceit_world.gd")
const Trade=preload("res://scripts/darknet_trade.gd")
func _initialize()->void:
	var p: Dictionary={"id":"npc_1300","name":"QA","elo":1800,"matches":0,"history":[]}
	for i in range(60): World._append(p,{"won":i%3!=0},0)
	assert(p["history"].size()==20)
	var data:=Trade._payload(p)
	assert(data["matches"]==60 and data["wins"]==40 and data["losses"]==20)
	var other: Dictionary={"faceit_result_totals":{"wins":99,"losses":99}}
	Trade._install_primary(other,{"uid":"qa","name":"QA","created":1,"data":data})
	assert(not other.has("faceit_result_totals"))
	for i in range(30): World._append(other,{"won":i%2==0},0)
	other=JSON.parse_string(JSON.stringify(other))
	data=Trade._payload(other)
	assert(data["matches"]==90 and data["wins"]==55 and data["losses"]==35)
	var old: Dictionary={"elo":650,"matches":40,"history":[{"won":true},{"won":false}]}
	World._append(old,{"won":true},0)
	data=Trade._payload(old)
	assert(data["matches"]==41 and data["wins"]==2 and data["losses"]==1)
	print("PASS: lifetime results across history truncation, ownership transfer, JSON reload; no fabricated legacy outcomes")
	quit()
