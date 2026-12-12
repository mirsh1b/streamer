extends SceneTree
const Data = preload("res://scripts/darknet_preview.gd")
const Service = preload("res://scripts/darknet_service.gd")

func _initialize() -> void:
	var seen := {}
	for i in 4096:
		var id := "npc_%04d"%i
		var nick := Data.alias(id)
		assert(not seen.has(nick.to_lower()))
		assert(not Data.Handles.error(nick.to_upper()).is_empty())
		assert(nick!=Data.private_alias(id))
		seen[nick.to_lower()]=true
	for name in Data.Handles.PICKS: assert(Data.Handles.error(name).is_empty())
	var c := {"day":1,"player_name":"Demo","elo":925,"matches":25,"pro_career":{"balance":0},"faceit_players":[]}
	Data.Accounts.state(c)["signed_in"]=true
	var save := func(_state): return true
	assert(Service.action(c,"register","925",save,"Полночь"))
	assert(Data.alias("you",c)=="Полночь")
	var before := JSON.stringify(c)
	for invalid in ["","a","Bad/Name","anon_system",Data.alias("npc_0001")]:
		assert(not Service.action(c,"update_claim","1500",save,invalid))
	assert(not Service.action(c,"update_claim","1500",func(_state): return false,"NightShift"))
	assert(JSON.stringify(c)==before)
	assert(Service.action(c,"update_claim","925",save,"NightShift"))
	assert(Service.action(c,"update_claim","1200",save))
	assert(Data.alias("you",JSON.parse_string(JSON.stringify(c)))=="NightShift")
	print("PASS DARKNET handles")
	quit()
