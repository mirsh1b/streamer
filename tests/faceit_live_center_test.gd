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
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	game.set("clock_running",false)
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
	assert(button("FaceitTopLive").disabled)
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
	button("FaceitTopLive").pressed.emit()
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
	watch.pressed.emit()
	await settle()
	var result: Dictionary=live.match_result(target)
	assert(game.get("live_watch")==id)
	assert((game.find_child("LiveScoreValue",true,false) as Label).text=="%d  :  %d"%[result["our_score"],result["enemy_score"]])
	assert(game.find_child("LiveRoundTimeline",true,false).get_child_count()==result["rounds"].size())
	assert(game.find_children("LiveFollow_*","Button",true,false).size()==10)
	var retained:=button("LiveFilterALL")
	assert(Center.refresh(game) and button("LiveFilterALL")==retained,"Unchanged rounds must not rebuild controls")
	var first_round:=button("LiveInspectRound_1")
	assert(first_round!=null)
	first_round.pressed.emit()
	await settle()
	assert(button("LiveFilterALL")==retained,"Inspecting a round must not rebuild the match list")
	assert(int(game.get_meta("live_inspected_round"))==1)
	assert(Center.inspected_round(game,target,result["rounds"])==result["rounds"][0])
	var title:=game.find_child("LiveInspectedRoundTitle",true,false) as Label
	assert(title!=null and title.text.begins_with("Раунд 1 ·"))
	button("LiveInspectLatest").pressed.emit()
	assert(Center.inspected_round(game,target,result["rounds"])==result["rounds"].back())
	assert(button("LiveInspectLatest").disabled)
	assert(JSON.stringify(live.state(c)["active"])==world_before)
	var participant:=str(target["lobby"]["ours"][0]["id"])
	var follow:=button("LiveFollow_"+participant)
	assert(follow!=null and not follow.disabled)
	follow.pressed.emit()
	assert(live.is_following(c,participant))
	button("LiveFilterFOLLOWING").pressed.emit()
	assert(Center.filter_games(game).has(target))
	button("LiveFilterALL").pressed.emit()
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
	game.call("_watch_live",id)
	game.call("_open_profile",participant)
	assert(game.get("active_page")=="PROFILE")
	browser.call("go",-1)
	assert(game.get("active_page")=="LIVE" and game.get("live_watch")==id)
	for res in [Vector2i(1280,720),Vector2i(1600,900)]:
		root.size=res
		game.call("_show_page","LIVE")
		await settle()
		assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
	var count_before:=int(target["rounds"])
	var before_snapshot:=Center.view_snapshot(game,Center.filter_games(game),target)
	var filter_before:=button("LiveFilterALL")
	var card_before:=button("FaceitWatch_"+id)
	var score_before: Label = card_before.find_child("LiveCardScore",true,false) as Label if card_before!=null else null
	game.call("_advance_clock",3)
	await settle()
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
	button("LiveFilterRECENT").pressed.emit()
	for g in Center.filter_games(game): assert(bool(g.get("finished",false)))
	assert(int(c["elo"])==old_elo and int(c["matches"])==old_matches)
	print("PASS: exclusive FACEIT LIVE route, real score/rounds, filters, following, stable redraw, history, responsive layout, simulated progression without player effects")
	game.queue_free()
	await process_frame
	root.get_node("Soundtrack").call("shutdown")
	quit()
