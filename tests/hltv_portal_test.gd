extends SceneTree
const Stats = preload("res://scripts/pro_stats.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const UIStrings = preload("res://scripts/interface_ui.gd")
var game: Control
var body: Control
var portal: Control

func _initialize() -> void:
	call_deferred("_run")

func press(id: String) -> void:
	var button := portal.find_child(id,true,false) as Button
	assert(is_instance_valid(button) and not button.disabled and button.is_visible_in_tree(),"Unavailable "+id)
	button.pressed.emit()
	await process_frame
	await process_frame

func select_filter(id: String,index: int) -> void:
	var option := portal.find_child("ProStatsFilter_"+id,true,false) as OptionButton
	assert(is_instance_valid(option) and option.is_visible_in_tree(),"Missing filter "+id)
	option.select(index)
	option.item_selected.emit(index)
	await process_frame
	await process_frame

func screenshot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/"+name+".png")==OK)

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var folder := "user://hltv_test_%d" % Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("no_legacy.json"))
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK)
	var file := FileAccess.open(str(saves.call("slot_path",1)),FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"HLTVProbe","elo":1550,"day":100}))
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
	# Complete required onboarding before testing actual clickable controls.
	await process_frame
	await process_frame
	var role_window: Window = game.get("role_choice_window")
	if is_instance_valid(role_window):
		var confirm := role_window.find_child("PlayerRoleConfirm",true,false) as Button
		assert(is_instance_valid(confirm) and not confirm.disabled)
		confirm.pressed.emit()
		await process_frame
		await process_frame
	assert(not is_instance_valid(game.get("role_choice_window")))
	var c: Dictionary=game.get("career")
	var maps: Array=[]
	for i in range(45):
		var rows: Array=[]
		for j in range(10):
			rows.append(["hltv_%d"%j,"SameNick" if j in [0,5] else "Player %d"%j,0 if j<5 else 1,16+j,12,5,1400,7,15,0.8+float(i)/100.0,"RIFLER"])
		maps.push_front({"id":i+1,"day":i+1,"a":"POL" if i<25 else "NAVI","b":"NAVI" if i<25 else "POL","tier":"T1","event":"HLTV TEST","map":"MIRAGE" if i%2==0 else "NUKE","score_a":13 if i%2==0 else 9,"score_b":9 if i%2==0 else 13,"rounds":22,"rows":rows})
	c["pro_stats"]={"maps":maps,"serial":45,"discarded":0}
	var played := Stats.player_maps(maps,"hltv_0")
	assert(played.size()==45 and int(played[0]["match"]["id"])==45)
	assert(Stats.player_summary(played)["maps"]==45)
	assert(Stats.history(played,100,0,"MIRAGE","win","date").size()==23)
	assert(Stats.history(played,100,30,"","","date").is_empty())
	game.call("_show_page","PRO_STATS")
	await process_frame
	await process_frame
	portal=game.get("page_container").find_child("ProStatisticsPortal",true,false)
	body=portal.find_child("ProStatisticsResults",true,false)
	assert(portal!=null and body!=null)
	await select_filter("team",1)
	await press("HLTVPlayer_hltv_0")
	assert(body.get_meta("hltv_profile_maps")==45,"Global team filter must not hide career history")
	await screenshot("hltv-player-1280")
	await press("HLTVNext")
	assert(body.get_meta("hltv_page")==1)
	await press("HLTVMatch_25")
	assert(body.get_meta("pro_stats_view")=="match")
	await screenshot("hltv-match-1280")
	# Match details intentionally expose the match protocol, not player-list buttons.
	# Return through the real navigation stack before opening a different player.
	await press("HLTVBack")
	assert(body.get_meta("pro_stats_view")=="player" and body.get_meta("hltv_page")==1)
	await press("HLTVBack")
	assert(body.get_meta("pro_stats_view")=="players")
	await press("HLTVPlayer_hltv_5")
	assert(body.get_meta("hltv_player")=="hltv_5" and body.get_meta("hltv_profile_maps")==45)
	await press("HLTVBack")
	assert(body.get_meta("pro_stats_view")=="players")
	await press("HLTVPlayer_hltv_0")
	assert(body.get_meta("hltv_profile_maps")==45)
	await select_filter("history_outcome",1)
	assert(body.find_child("HLTVHistory",true,false).get_meta("match_count")==23)
	await select_filter("history_order",1)
	assert(body.get_meta("hltv_page")==0)
	await press("HLTVBack")
	assert(body.get_meta("pro_stats_view")=="players")
	assert((portal.find_child("ProStatsFilter_team",true,false) as OptionButton).selected==1)
	await press("ProStatsTab_teams")
	await press("HLTVGroup_team_0")
	assert(body.get_meta("pro_stats_view")=="group")
	await press("HLTVBack")
	await press("ProStatsTab_events")
	await press("HLTVGroup_event_0")
	assert(body.get_meta("pro_stats_view")=="group")
	await press("ProStatsTab_roster")
	var roster := Stats.roster(c)
	assert(not roster.is_empty())
	var first: Dictionary=roster[0]
	await press("HLTVPlayer_"+str(first["id"]))
	assert(body.get_meta("hltv_profile_maps")==0)
	assert(body.find_child("HLTVProfileName",true,false)!=null)
	await press("HLTVBack")
	await process_frame
	assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
	await screenshot("hltv-rosters-1280")
	# Character navigation uses stable IDs and never mixes FACEIT with official maps.
	assert(Accounts.has_account(c))
	Accounts.state(c)["signed_in"] = true
	var npc_id := ""
	for candidate in c.get("faceit_players",[]):
		if not bool(candidate.get("faceit_no_account",false)):
			npc_id = str(candidate["id"])
			break
	assert(not npc_id.is_empty())
	game.call("_open_profile","you")
	await process_frame
	await process_frame
	var page: Control = game.get("page_container")
	var empty_metrics := page.find_child("CharacterProMetrics",true,false)
	assert(is_instance_valid(empty_metrics) and empty_metrics.get_meta("pro_maps")==0)
	# Opposite sides of two official maps, two different clubs; test fixture only.
	var sample_a: Dictionary = maps[0].duplicate(true)
	var sample_b: Dictionary = maps[1].duplicate(true)
	sample_a["a"]="POL"
	sample_a["b"]="NAVI"
	sample_b["a"]="POL"
	sample_b["b"]="NAVI"
	sample_a["rows"][0][Stats.ID]="you"
	sample_a["rows"][5][Stats.ID]=npc_id
	sample_b["rows"][0][Stats.ID]=npc_id
	sample_b["rows"][5][Stats.ID]="you"
	c["pro_stats"]={"maps":[sample_a,sample_b],"serial":45,"discarded":0}
	game.call("_show_page","PROFILE")
	await process_frame
	await process_frame
	var team_filter := page.find_child("CharacterProTeamFilter",true,false) as OptionButton
	var pro_metrics := page.find_child("CharacterProMetrics",true,false)
	assert(is_instance_valid(team_filter) and team_filter.item_count==3)
	assert(pro_metrics.get_meta("pro_maps")==2)
	for index in range(1,team_filter.item_count):
		team_filter.select(index)
		team_filter.item_selected.emit(index)
		assert(pro_metrics.get_meta("pro_maps")==1)
	team_filter.select(0)
	team_filter.item_selected.emit(0)
	assert(pro_metrics.get_meta("pro_maps")==2)
	await screenshot("hltv-character-pro-1280")
	game.call("_open_profile",npc_id)
	await process_frame
	await process_frame
	var open_faceit := page.find_child("CharacterOpenFaceit",true,false) as Button
	assert(is_instance_valid(open_faceit) and not open_faceit.disabled)
	var day_before := int(c["day"])
	open_faceit.pressed.emit()
	await process_frame
	await process_frame
	assert(game.get("faceit_workspace") and game.get("profile_tab")=="FACEIT" and game.get("profile_id")==npc_id)
	assert(is_instance_valid(page.find_child("FaceitProfileBanner",true,false)))
	assert(page.find_child("CharacterProStats",true,false)==null and int(c["day"])==day_before)
	await screenshot("hltv-character-faceit-1280")
	game.call("_back_from_profile")
	assert(game.get("active_page")=="LADDER")
	game.get("browser_shell").call("open_site","home")
	await process_frame
	assert(not game.get("faceit_workspace") and game.get("profile_id")==npc_id)
	game.call("_open_profile","you")
	await process_frame
	open_faceit=page.find_child("CharacterOpenFaceit",true,false) as Button
	assert(is_instance_valid(open_faceit))
	open_faceit.pressed.emit()
	assert(game.get("faceit_workspace") and game.get("profile_id")=="you" and game.get("profile_tab")=="FACEIT")
	print("PASS: character profile FACEIT deep link and separate official team statistics")
	game.queue_free()
	await process_frame
	saves.call("leave_slot")
	assert(saves.call("delete_slot",1))
	print("PASS: HLTV actual career scene, cross-team player navigation, full history, paging, filters, back stack and empty roster profile")
	quit()
