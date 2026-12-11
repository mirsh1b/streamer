extends SceneTree
# Data-only regression. Run explicitly; never schedules a world or match simulation.
var failures: int=0
var checks: int=0

func _initialize() -> void:
	call_deferred("run")

func ck(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",caption)
	else: print("PASS ",caption)

func run() -> void:
	var I=load("res://scripts/link_private_inbox.gd")
	var D=load("res://scripts/game_data.gd")
	var C=load("res://scripts/link_channel_store.gd")
	var c: Dictionary=D.fresh_career()
	c["player_name"]="Rookie"
	c["calendar"]={"minute":1140}
	c["faceit_players"]=[{"id":"npc_0000","name":"Person A","faceit_name":"Alt A","elo":650,"skill":34.0,"faceit_no_account":true},{"id":"npc_0001","name":"Person B","elo":650,"skill":34.0}]
	if not C.register(c,"Rookie LINK"):
		printerr("Fixture registration failed")
		quit(1)
		return
	c["faceit_social"]={"friends":["npc_0001"],"dm_threads":{"npc_0001":[{"text":"legacy"}]}}
	var old: Dictionary=c["faceit_social"].duplicate(true)
	ck(I.can_message(c,"npc_0000"),"accountless LINK recipient")
	ck(I.set_contact(c,"npc_0000",true),"independent address book")
	ck(I.send(c,"npc_0000","Hello!"),"human outgoing")
	ck(I.send(c,"you","Hello from NPC","npc_0000"),"NPC outgoing to human")
	var s: Dictionary=I.state(c)
	var a: Dictionary=I.state(c,"npc_0000")
	if failures>0 or not s.get("dm_threads",{}).has("npc_0000") or not a.get("dm_threads",{}).has("you"):
		quit(1)
		return
	ck(s["contacts"]==["npc_0000"] and s["friends"].is_empty(),"no FACEIT friendship imported")
	ck(s["dm_threads"]["npc_0000"].size()==a["dm_threads"]["you"].size(),"mirrored history")
	ck(s["dm_threads"]["npc_0000"][0]["author_link_uid"]=="link:npc_0000","physical author")
	I.mark_read(c,"npc_0000")
	ck(a["dm_threads"]["you"][0]["delivery"]=="READ","read receipt propagated")
	ck(I.restrict(c,"npc_0000","blocked",true),"independent block")
	ck(not I.can_message(c,"you","npc_0000") and not I.can_message(c,"npc_0000"),"both directions blocked")
	ck(I.restrict(c,"npc_0000","blocked",false),"unblock")
	ck(not I.can_message(c,"npc_alt_0000"),"reject alias")
	ck(c["faceit_social"]==old,"legacy account data untouched")
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	ck(I.state(restored)["contacts"]==s["contacts"],"JSON persistence")
	ck(I.state(restored)["dm_threads"]==JSON.parse_string(JSON.stringify(s["dm_threads"])),"history JSON persistence")
	ck(I.send(restored,"you","Again from NPC","npc_0000"),"new message after reload")
	ck(I.state(restored)["dm_threads"]["npc_0000"][0]["origin_serial"]>s["dm_threads"]["npc_0000"][0]["origin_serial"],"origin serial monotonic")
	print("RESULT ",checks-failures,"/",checks)
	quit(1 if failures else 0)
