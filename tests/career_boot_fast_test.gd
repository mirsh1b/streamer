extends SceneTree

const Rules = preload("res://scripts/faceit_rules.gd")

# The real menu-to-career path, without generating thousands of prehistory maps.
# Uses only a temporary save directory, not the user's career slots.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var folder := "user://fast_career_probe_%d" % Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("no_legacy.json"))
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK)
	var path: String = saves.call("slot_path",1)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"RecoveryProbe","elo":1550,"day":12}))
	file.close()
	var packed := load("res://scenes/menu.tscn") as PackedScene
	assert(packed!=null)
	var menu := packed.instantiate() as Control
	menu.set("settings_path",folder.path_join("settings.cfg"))
	menu.set("preferences_path",folder.path_join("ui.cfg"))
	root.add_child(menu)
	current_scene = menu
	var deadline := Time.get_ticks_msec()+30000
	while not bool(menu.get("menu_boot_complete")) and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(bool(menu.get("menu_boot_complete")))
	menu.call("_open_slot",1)
	deadline = Time.get_ticks_msec()+120000
	while current_scene==menu and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(current_scene!=menu and current_scene!=null)
	var game := current_scene
	assert(bool(game.get("startup_complete")))
	assert(int(game.get("career")["elo"])==1550)
	var body := game.get("page_container") as Control
	assert(body!=null and body.get_child_count()>0)
	game.call("_show_page","AIM")
	for tab in ["DUELS","CUPS","HISTORY","LADDER"]:
		game.call("_aim_switch_tab",tab)
		await process_frame
		await process_frame
		assert(game.get("active_page")=="AIM")
		assert(body.find_child("AimTab"+tab,true,false)!=null,"Missing AIM tab "+tab)
		assert(body.get_child_count()>0)
	game.call("_aim_close")
	await process_frame
	assert(game.get("active_page")!="AIM")
	# Actual career scene and text controls, using the temporary save above.
	var c: Dictionary = game.get("career")
	c["elo"]=600
	var star := Rules.contact_profile(c,"npc_0031")
	assert(not star.is_empty())
	c["faceit_social"] = {}
	game.set("party_ids",[])
	game.call("_open_social_contact","npc_0031")
	await process_frame
	await process_frame
	var input := body.find_child("SocialMessageInput",true,false) as LineEdit
	assert(input!=null and input.editable)
	for i in range(3):
		assert(body.find_child("SocialSuggestedMessage%d" % i,true,false)!=null)
	input.text="го фейсит?"
	input.text_changed.emit(input.text)
	input.text_submitted.emit(input.text)
	await process_frame
	await process_frame
	await process_frame
	var thread: Array = Rules.social(c)["dm_threads"]["npc_0031"]
	assert(thread.size()==1 and thread[0]["delivery"]=="UNREAD")
	assert((game.get("party_ids") as Array).is_empty())
	assert(body.find_child("SocialMessageDelivery",true,false)!=null)
	print("PASS: actual career chat UI: rookie message to m0NESY remains unread")
	assert(Rules.request_friend(c,"npc_0031")=="FRIEND REQUEST SENT")
	var social := Rules.social(c)
	social["friend_requests"]["npc_0039"]={"status":"INCOMING","direction":"IN","sent":int(c["day"]),"due":int(c["day"])+3}
	game.call("_set_social_tab","OUTGOING")
	await process_frame
	await process_frame
	assert(body.find_child("SocialOutgoingRequests",true,false)!=null)
	assert(body.find_child("RequestStatus_npc_0031",true,false)!=null)
	assert(body.find_child("RequestStatus_npc_0039",true,false)==null)
	game.call("_set_social_tab","INCOMING")
	await process_frame
	await process_frame
	assert(body.find_child("SocialIncomingRequests",true,false)!=null)
	assert(body.find_child("RequestStatus_npc_0039",true,false)!=null)
	assert(body.find_child("RequestStatus_npc_0031",true,false)==null)
	game.call("_open_profile","npc_0031")
	await process_frame
	await process_frame
	assert(body.find_child("ProfileFollowers",true,false)!=null)
	var follow := body.find_child("ProfileFollowButton",true,false) as Button
	assert(follow!=null and not follow.disabled)
	follow.pressed.emit()
	await process_frame
	assert(Rules.Followers.follows(c,"npc_0031",Rules.Followers.key(c,"you")))
	print("PASS: actual career incoming/outgoing tabs and profile follow button")
	game.queue_free()
	await process_frame
	saves.call("leave_slot")
	assert(saves.call("delete_slot",1))
	print("PASS: fast saved-career boot and four AIM tabs")
	quit(0)
