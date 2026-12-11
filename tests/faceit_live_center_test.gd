extends SceneTree
const Data=preload("res://scripts/game_data.gd")
const Choice=preload("res://scripts/role_choice.gd")
const Center=preload("res://scripts/faceit_live_center.gd")
var game: Control
func _initialize(): call_deferred("_run")
func settle():
	for i in range(4): await process_frame
func button(id: String) -> Button:
	return game.find_child(id,true,false) as Button
# Dispatch real mouse events through the viewport instead of emitting signals.
func click(b: Button) -> void:
	assert(is_instance_valid(b) and not b.disabled)
	await settle()
	var scroll := game.get("page_scroll") as ScrollContainer
	if scroll.is_ancestor_of(b): scroll.ensure_control_visible(b)
	var strip := game.find_child("LiveMatchStrip",true,false) as ScrollContainer
	if strip!=null and strip.is_ancestor_of(b): strip.ensure_control_visible(b)
	await settle()
	var point := b.get_global_rect().get_center()
	var name_before := str(b.name)
	var motion := InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	var press := InputEventMouseButton.new()
	press.position=point
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	root.push_input(press,true)
	var release := InputEventMouseButton.new()
	release.position=point
	release.button_index=MOUSE_BUTTON_LEFT
	release.pressed=false
	root.push_input(release,true)
	await settle()
	print("CLICK ",name_before," -> ",game.get("active_page"))

func width_check(b: Button) -> void:
	var f := b.get_theme_font("font")
	var w := f.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
	assert(b.size.x+1>=w+b.get_theme_stylebox("normal").get_minimum_size().x,"Clipped: "+b.text)

func _run():
	var saves:=root.get_node("SaveManager")
	var path:="user://live_center_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var fresh:=Data.fresh_career()
	fresh["player_name"]="LiveCenterQA"
	assert(Choice.choose(fresh,"RIFLER"))
	assert(saves.call("save_career",fresh))
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i.ZERO
	root.size=Vector2i(1280,720)
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	var boot_deadline := Time.get_ticks_msec()+120000
	while not bool(game.get("startup_complete")):
		if bool(game.get("startup_finished")) or Time.get_ticks_msec()>=boot_deadline:
			push_error("Career startup failed: "+str(game.get("startup_stage")))
			quit(1)
			return
		await process_frame
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	game.set("clock_running",false)
	game.call("_show_page","OVERVIEW")
	await settle()
	assert(game.find_child("CyberLiveList",true,false)==null,"Career must not duplicate FACEIT LIVE")
	var tabs:=game.find_child("CyberOverview",true,false) as TabContainer
	assert(tabs!=null and not tabs.get_tab_title(2).contains("Эфир"))
	var c: Dictionary=game.get("career")
	var live=game.get("live_world")
	var old_elo:=int(c["elo"])
	var old_matches:=int(c["matches"])
	var browser: Control=game.get("browser_shell")
	browser.call("open_site","faceit")
	assert(game.get("faceit_login_required"))
	# The signed-out chrome deliberately hides the internal navigation.
	assert(button("FaceitNavLIVE")==null)
	var login:=button("FaceitLogin_main")
	assert(login!=null and not login.disabled)
	login.pressed.emit()
	await settle()
	assert(not game.get("faceit_login_required"))
	c["calendar"]["minute"]=1140
	live.ensure(c,int(c["day"]),19,[],1140)
	live.advance(c,(int(c["day"])-1)*1440+1140,30)
	c["calendar"]["minute"]=1170
	var games: Array=live.all_games(c)
	assert(not games.is_empty())
	var serial:=int(live.state(c)["serial"])
	var world_before:=JSON.stringify(live.state(c)["active"])
	var live_nav:=button("FaceitNavLIVE")
	assert(live_nav!=null and live_nav.is_visible_in_tree() and not live_nav.disabled)
	await click(live_nav)
	await settle()
	assert(game.get("active_page")=="LIVE" and game.get("faceit_workspace"))
	assert(browser.get("address").text.ends_with("/faceit/live"))
	var center:=game.find_child("FaceitLiveCenter",true,false) as Control
	assert(center!=null)
	var target: Dictionary=games[0]
	for g in games:
		if int(g["rounds"])>int(target["rounds"]): target=g
	assert(int(target["rounds"])>0)
	var id:=str(target["id"])
	if games.find(target)>=4:
		for i in range(games.find(target)/4): button("LiveNextPage").pressed.emit()
	var watch:=button("FaceitWatch_"+id)
	assert(watch!=null)
	await click(watch)
	await settle()
	var result: Dictionary=live.match_result(target)
	assert(game.get("live_watch")==id)
	assert((game.find_child("LiveScoreValue",true,false) as Label).text=="%d  :  %d"%[result["our_score"],result["enemy_score"]])
	assert(game.find_child("LiveRoundTimeline",true,false).get_child_count()==result["rounds"].size())
	assert(game.find_children("LiveFollow_*","Button",true,false).size()==10)
	var retained:=button("LiveFilterALL")
	assert(Center.refresh(game) and button("LiveFilterALL")==retained,"Unchanged rounds must not rebuild controls")
	width_check(button("LiveInspectLatest"))
	var first_round:=button("LiveInspectRound_1")
	assert(first_round!=null)
	await click(first_round)
	await settle()
	assert(button("LiveFilterALL")==retained,"Inspecting a round must not rebuild the match list")
	assert(int(game.get_meta("live_inspected_round"))==1)
	assert(Center.inspected_round(game,target,result["rounds"])==result["rounds"][0])
	var title:=game.find_child("LiveInspectedRoundTitle",true,false) as Label
	assert(title!=null and title.text.begins_with("Раунд 1 ·"))
	width_check(button("LiveInspectLatest"))
	assert((game.find_child("LiveRoundMode",true,false) as Label).text.contains("архив"))
	await click(button("LiveInspectLatest"))
	assert(Center.inspected_round(game,target,result["rounds"])==result["rounds"].back())
	assert(button("LiveInspectLatest").disabled)
	assert(JSON.stringify(live.state(c)["active"])==world_before)
	var participant:=str(target["lobby"]["ours"][0]["id"])
	var follow:=button("LiveFollow_"+participant)
	assert(follow!=null and not follow.disabled)
	await click(follow)
	assert(live.is_following(c,participant,target["lobby"]))
	await click(button("LiveFilterFOLLOWING"))
	assert(Center.filter_games(game).has(target))
	await click(button("LiveFollow_"+participant))
	assert(not live.is_following(c,participant,target["lobby"]))
	assert(not Center.filter_games(game).has(target))
	assert(game.find_child("LiveScoreValue",true,false)==null,"Empty following filter cannot display a stale match")
	await click(button("LiveResetFilters"))
	assert(game.get("live_filter")=="ALL")
	var map:=game.find_child("LiveMapFilter",true,false) as OptionButton
	var map_idx:=0
	for i in range(map.item_count):
		if map.get_item_text(i)==str(target["lobby"]["map"]): map_idx=i
	assert(map_idx>0)
	map.item_selected.emit(map_idx)
	for g in Center.filter_games(game): assert(g["lobby"]["map"]==target["lobby"]["map"])
	(game.find_child("LiveMapFilter",true,false) as OptionButton).item_selected.emit(0)
	var elo:=game.find_child("LiveEloFilter",true,false) as OptionButton
	elo.item_selected.emit(1)
	for g in Center.filter_games(game): assert(absf((float(g["lobby"]["our_avg"])+float(g["lobby"]["enemy_avg"]))*0.5-float(c["elo"]))<=250.0)
	(game.find_child("LiveEloFilter",true,false) as OptionButton).item_selected.emit(0)
	assert(JSON.stringify(live.state(c)["active"])==world_before and int(live.state(c)["serial"])==serial,"View controls must not spawn or advance games")
	for filter in ["FRIENDS","PROFESSIONALS","TOPELO","ALL"]:
		await click(button("LiveFilter"+filter))
		print("FILTER ",filter," -> ",Center.filter_games(game).size())
	if not button("LiveNextPage").disabled:
		await click(button("LiveNextPage"))
		assert(int(game.get_meta("live_list_page"))==1)
		await click(button("LivePrevPage"))
		assert(int(game.get_meta("live_list_page"))==0)
	await click(button("LivePlayerActionsToggle"))
	assert(game.find_child("LiveContactActions",true,false).visible)
	await click(button("LivePlayerActionsToggle"))
	assert(not game.find_child("LiveContactActions",true,false).visible)
	await click(button("GlobalTimeToggle"))
	assert(game.get("clock_running"))
	await click(button("GlobalTimeToggle"))
	assert(not game.get("clock_running"))
	game.call("_watch_live",id)
	await settle()
	var profile_buttons:=game.find_children("*","Button",true,false)
	for pb in profile_buttons:
		if pb.get_meta("profile_id","")==participant and pb.is_visible_in_tree() and not pb.disabled:
			await click(pb)
			break
	assert(game.get("active_page")=="PROFILE")
	browser.call("go",-1)
	assert(game.get("active_page")=="LIVE" and game.get("live_watch")==id)
	for res in [Vector2i(1280,720),Vector2i(1600,900)]:
		root.size=res
		game.call("_show_page","LIVE")
		await settle()
		assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
		width_check(button("LiveInspectLatest"))
	var count_before:=int(target["rounds"])
	var before_snapshot:=Center.view_snapshot(game,Center.filter_games(game),target)
	var filter_before:=button("LiveFilterALL")
	var card_before:=button("FaceitWatch_"+id)
	var score_before: Label = card_before.find_child("LiveCardScore",true,false) as Label if card_before!=null else null
	await click(button("LiveInspectRound_1"))
	game.call("_advance_clock",3)
	await settle()
	assert(Center.inspected_round(game,target,live.match_result(target)["rounds"])["number"]==1)
	await click(button("LiveInspectLatest"))
	assert(int(target["rounds"])==count_before+1 or bool(target.get("finished",false)))
	var after_snapshot:=Center.view_snapshot(game,Center.filter_games(game),target)
	if before_snapshot["structure"]==after_snapshot["structure"]:
		assert(button("LiveFilterALL")==filter_before,"Round refresh must retain filter controls")
		if card_before!=null:
			assert(button("FaceitWatch_"+id)==card_before)
			assert(card_before.find_child("LiveCardScore",true,false)==score_before)
			var score: Dictionary=live.match_result(target)
			assert(score_before.text=="%d : %d"%[score["our_score"],score["enemy_score"]])
	assert(game.get("live_watch")==id)
	assert(game.find_child("LiveRoundTimeline",true,false).get_child_count()==live.match_result(target)["rounds"].size())
	await click(button("LiveFilterRECENT"))
	for g in Center.filter_games(game): assert(bool(g.get("finished",false)))
	assert(int(c["elo"])==old_elo and int(c["matches"])==old_matches)
	print("PASS: mouse-driven audit; exclusive FACEIT LIVE route, real score/rounds, filters, following, stable redraw, history, responsive layout, simulated progression without player effects")
	game.queue_free()
	await process_frame
	root.get_node("Soundtrack").call("shutdown")
	quit()
