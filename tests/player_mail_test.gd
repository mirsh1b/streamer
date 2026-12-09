extends SceneTree
const Mail = preload("res://scripts/player_mail.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Network = preload("res://scripts/career_network.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
var game: Control
var body: Control

func _initialize() -> void:
	call_deferred("_run")

func press(id: String) -> void:
	var button := body.find_child(id,true,false) as Button
	assert(is_instance_valid(button) and not button.disabled and button.is_visible_in_tree(),"Unavailable "+id)
	button.pressed.emit()
	await process_frame
	await process_frame

func letter(c: Dictionary,kind: String,tag: String) -> Dictionary:
	for m in Mail.state(c)["messages"]:
		if m["kind"]==kind and m["tag"]==tag: return m
	return {}

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var folder := "user://mail_test_%d" % Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("no_legacy.json"))
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK)
	var file := FileAccess.open(str(saves.call("slot_path",1)),FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"MailProbe","elo":1550,"day":100}))
	file.close()
	var menu := (load("res://scenes/menu.tscn") as PackedScene).instantiate() as Control
	menu.set("settings_path",folder.path_join("settings.cfg"))
	menu.set("preferences_path",folder.path_join("ui.cfg"))
	root.add_child(menu)
	current_scene=menu
	var deadline := Time.get_ticks_msec()+30000
	while not bool(menu.get("menu_boot_complete")) and Time.get_ticks_msec()<deadline: await process_frame
	assert(bool(menu.get("menu_boot_complete")))
	menu.call("_open_slot",1)
	deadline=Time.get_ticks_msec()+120000
	while current_scene==menu and Time.get_ticks_msec()<deadline: await process_frame
	assert(current_scene!=menu and current_scene!=null)
	game=current_scene as Control
	assert(bool(game.get("startup_complete")))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	var c: Dictionary=game.get("career")
	var p := Pro.state(c)
	p["invitations"]=[{"tag":"POL","expires":110},{"tag":"NAVI","expires":110}]
	p["offers"]=[{"tag":"NTH","tier":"T3","expires":101,"daily":20,"duration":56,"win_bonus":10}]
	p["trial"]={}
	Mail.sync(c)
	# Stress the retention policy with a separate copy, so UI fixture
	# ordering and save round-trip assertions stay unchanged.
	var flood := c.duplicate(true)
	var preserved := letter(flood,"TRIAL","POL")
	var preserved_id := int(preserved["id"])
	for i in range(Mail.LIMIT+20):
		Mail.send(flood,"flood:%d"%i,"INFO","Test","NOTICE")
	assert(Mail.state(flood)["messages"].size()==Mail.LIMIT)
	assert(not Mail.find(flood,preserved_id).is_empty(),"Active invitation evicted by routine notices")
	assert(not Mail.opportunity(flood,Mail.find(flood,preserved_id)).is_empty())
	# Repair a legacy save whose active letter was evicted before this fix.
	Mail.state(flood)["messages"].erase(Mail.find(flood,preserved_id))
	assert(Mail.state(flood)["seen"].has(Mail.opportunity_key("TRIAL","POL",110)))
	Mail.sync(flood)
	var repaired := letter(flood,"TRIAL","POL")
	assert(not repaired.is_empty() and not Mail.opportunity(flood,repaired).is_empty())
	var count: int = Mail.state(flood)["messages"].size()
	Mail.sync(flood)
	assert(Mail.state(flood)["messages"].size()==count)
	# Flood past the dedup index limit too. No duplicate actionable mail.
	for i in range(Mail.LIMIT*5):
		Mail.send(flood,"index-flood:%d"%i,"INFO","Test","NOTICE")
	Mail.sync(flood)
	var copies := 0
	for m in Mail.state(flood)["messages"]:
		if m["kind"]=="TRIAL" and m["tag"]=="POL":
			copies+=1
	assert(copies==1,"Duplicate active invitation after dedup index pruning")
	var before: int = Mail.state(c)["messages"].size()
	Mail.sync(c)
	assert(Mail.state(c)["messages"].size()==before,"Duplicate mail")
	var a := letter(c,"TRIAL","POL")
	var b := letter(c,"TRIAL","NAVI")
	var offer := letter(c,"OFFER","NTH")
	assert(not a.is_empty() and not b.is_empty() and not offer.is_empty())
	game.call("_show_page","INBOX")
	await process_frame
	await process_frame
	body=game.get("page_container")
	assert(body.find_child("PlayerMailbox",true,false)!=null)
	assert(body.find_child("MailList",true,false)!=null and body.find_child("MailDetail",true,false)==null)
	assert(body.get_child_count()==2,"Mailbox must contain only the title and letter list")
	assert(body.find_child("MailPrev",true,false)==null,"Do not show pagination for one page")
	await press("MailFilter_NETWORK")
	var network_box := body.find_child("PlayerMailbox",true,false) as VBoxContainer
	assert(network_box!=null and network_box.find_child("MailList",true,false)!=null)
	for child in network_box.get_children():
		assert(not child is Label,"The connections folder must contain letters, not statistics")
	await press("MailFilter_OFFERS")
	await press("MailOpen_"+str(b["id"]))
	assert(b["read"])
	assert(body.find_child("MailList",true,false)==null and body.find_child("MailDetail",true,false)!=null)
	assert(body.find_child("MailFilter_ALL",true,false)==null)
	await press("MailDecline")
	assert(b["status"]=="DECLINED" and p["invitations"].size()==1)
	await press("MailClose")
	assert(body.find_child("MailList",true,false)!=null and body.find_child("MailDetail",true,false)==null)
	await press("MailOpen_"+str(a["id"]))
	await press("MailAccept")
	assert(a["status"]=="ACCEPTED" and p["trial"]["tag"]=="POL")
	await press("MailClose")
	await press("MailOpen_"+str(offer["id"]))
	assert(body.find_child("MailAccept",true,false)!=null)
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/mail-contract-1280.png")==OK)
	c["day"]=101
	Mail.sync(c)
	assert(offer["status"]=="EXPIRED")
	game.call("_show_page","INBOX")
	await process_frame
	await process_frame
	assert(body.find_child("MailAccept",true,false)==null)
	await press("MailArchive")
	assert(offer["archived"])
	await press("MailFilter_ARCHIVE")
	await press("MailOpen_"+str(offer["id"]))
	await press("MailArchive")
	assert(not offer["archived"])
	# Exercise the real contract action, not merely the presence of its button.
	var deal := Pro.terms("LBC")
	deal["expires"]=111
	deal["win_bonus"]=1
	p["offers"]=[deal]
	Mail.sync(c)
	var signing := letter(c,"OFFER","LBC")
	assert(not signing.is_empty())
	game.call("_show_page","INBOX")
	await process_frame
	await process_frame
	await press("MailFilter_ALL")
	await press("MailOpen_"+str(signing["id"]))
	await press("MailAccept")
	assert(signing["status"]=="ACCEPTED" and p["contract"]["tag"]=="LBC","Signing from mailbox did not create contract")
	await press("MailClose")
	# Real NPC profiles and an actual incoming request, then the new mailbox
	# folder and accept button. This is not a fake informational letter.
	var social := Rules.social(c)
	var contacts: Array = []
	for person in c["faceit_players"]:
		var id := str(person["id"])
		if not id in social["friends"] and Network.valid_person(c,social,id):
			contacts.append(person)
		if contacts.size()==2:
			break
	assert(contacts.size()==2)
	var sponsor: Dictionary = contacts[0]
	var target: Dictionary = contacts[1]
	var sponsor_id := str(sponsor["id"])
	var target_id := str(target["id"])
	social["friends"].append(sponsor_id)
	social["friend_links"][sponsor_id]={"day":1,"contact_days":15,"earned_level":4,"matches_at_start":0}
	Dialogue.bond(social,sponsor_id)["trust"]=90
	Dialogue.bond(social,sponsor_id)["tension"]=0
	for pair in [[sponsor,target],[target,sponsor]]:
		var life: Dictionary=pair[0]["career_life"]
		if not life.has("social_bonds"): life["social_bonds"]={}
		life["social_bonds"][pair[1]["id"]]={"status":"FRIEND","trust":85,"tension":0,"since":1}
	social["friend_requests"].erase(target_id)
	social["friend_cooldown"].erase(target_id)
	assert(Network.introduce(c,social,sponsor_id,target_id))
	var introduction := letter(c,"INTRO",target_id)
	assert(not introduction.is_empty())
	game.call("_show_page","INBOX")
	await process_frame
	await process_frame
	await press("MailFilter_NETWORK")
	await press("MailOpen_"+str(introduction["id"]))
	assert(body.find_child("MailContact",true,false)!=null)
	await press("MailAccept")
	assert(introduction["status"]=="ACCEPTED" and target_id in social["friends"])
	await press("MailClose")
	await press("MailFilter_ALL")
	await press("MailReadAll")
	assert(Mail.unread(c)==0)
	assert(saves.call("save_career",c))
	var loaded: Dictionary=saves.call("load_career")
	assert(Mail.find(loaded,int(a["id"]))["status"]=="ACCEPTED")
	assert(Mail.unread(loaded)==0)
	assert(Mail.find(loaded,int(introduction["id"]))["status"]=="ACCEPTED")
	assert(target_id in Rules.social(loaded)["friends"])
	assert(Pro.state(loaded)["contract"]["tag"]=="LBC" and Mail.find(loaded,int(signing["id"]))["status"]=="ACCEPTED")
	assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/mail-inbox-1280.png")==OK)
	game.queue_free()
	await process_frame
	saves.call("leave_slot")
	assert(saves.call("delete_slot",1))
	print("PASS: real career mailbox, deduplication, independent decline, trial acceptance, expiry, archive, read counts and save round trip")
	# Normal window closing stops music before the audio server exits.
	# Exercise the same cleanup for a test-driven shutdown.
	var music := root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
		await create_timer(0.2).timeout
	quit()
