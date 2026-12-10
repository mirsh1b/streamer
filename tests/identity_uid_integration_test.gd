extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Identity = preload("res://scripts/identity_foundation.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	c["player_name"]="IdentityProbe"
	Accounts.state(c)
	# Existing UIDs transferred to different inventories; old serial counters lost.
	c["faceit_players"]=[{"id":"npc_0001","name":"IdentityNPC1","faceit_account_uid":"faceit_you_alt_1","elo":1250},{"id":"npc_0002","name":"IdentityNPC2","faceit_account_uid":"npc_alt_0001_1","elo":1700}]
	c["faceit_accounts"]["next_alt_serial"]=1
	c["faceit_accounts"]["next_npc_serial"]={}
	c["pro_career"]={"balance":200}
	c["skin_market"]={"npc":{"npc_0001":{"balance":200}}}
	c=Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	var state := Accounts.state(c)
	assert(state["next_alt_serial"]==2 and state["next_npc_serial"]["npc_0001"]==2,"real normalization must repair both allocators")
	assert(Accounts.create(c,"IdentityAlt"),"actual human registration")
	assert(Accounts.active_id(c)=="alt_2")
	assert(c["pro_career"]["balance"]==100 and c["elo"]==650)
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	assert(Accounts._create_npc(c,c["faceit_players"][0],rng,false),"actual NPC registration")
	assert(state["npc"].has("npc_alt_0001_2"))
	assert(c["skin_market"]["npc"]["npc_0001"]["balance"]==100)
	var snapshot := Identity.snapshot(c)
	assert(snapshot["conflicts"].is_empty() and snapshot["issues"].is_empty())
	assert(snapshot["accounts"].size()==5)
	assert(snapshot["accounts"]["faceit_you_alt_1"]["holder_id"]=="npc_0001")
	assert(snapshot["accounts"]["npc_alt_0001_1"]["holder_id"]=="npc_0002")
	assert(snapshot["accounts"]["faceit_you_alt_2"]["holder_id"]=="you")
	assert(snapshot["accounts"]["npc_alt_0001_2"]["holder_id"]=="npc_0001")
	assert(c["faceit_players"][0]["elo"]==1250 and c["faceit_players"][1]["elo"]==1700)
	var restored := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	var reloaded := Accounts.state(restored)
	assert(reloaded["next_alt_serial"]==3 and reloaded["next_npc_serial"]["npc_0001"]==3)
	assert(Identity.snapshot(restored)==snapshot)
	print("PASS: identity UID allocation through actual account normalization and paid human/NPC registration")
	quit()
