extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const DM = preload("res://scripts/cybershoke.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var players: Array = c["faceit_players"]
	assert(players.size()>30)
	var human_id := str(players[0]["id"])
	var party_id := str(players[1]["id"])
	var queued_id := str(players[2]["id"])
	var live_id := str(players[3]["id"])
	c["shared_faceit_queue"]={"human":{"ids":[human_id],"party":[party_id]},"entries":{queued_id:{}}}
	c["live_faceit"]={"active":[{"lobby":{"ours":[{"id":live_id}],"theirs":[]}}]}
	var busy := Activity.faceit_busy_index(c)
	for p in players:
		var id := str(p["id"])
		assert(Activity.faceit_busy(c,id)==Activity.faceit_busy(c,id,busy))
	for id in [human_id,party_id,queued_id,live_id]:
		assert(Activity.faceit_busy(c,id,busy))
	var old: Dictionary = c.duplicate(true)
	var fast: Dictionary = c.duplicate(true)
	var start := (int(c.get("day",1))-1)*1440+18*60
	for at in range(start,start+4*60,15):
		var excluded := [str(players[4]["id"])]
		DM.sync(old,at,excluded,false)
		DM.sync(fast,at,excluded,true)
		assert(old==fast,"Roster/state mismatch at %d"%at)
	print("PASS busy index and 16 complete DM roster windows")
	quit(0)
