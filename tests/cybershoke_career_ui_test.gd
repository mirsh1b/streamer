extends SceneTree
const DM = preload("res://scripts/cybershoke.gd")
const DMUI = preload("res://scripts/cybershoke_ui.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")
const CareerDM = preload("res://scripts/dm_career.gd")
const Contracts = preload("res://scripts/career_contract_data.gd")

func _initialize() -> void:
	call_deferred("_run")

func _snap(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image!=null and not image.is_empty())
	assert(image.save_png(ProjectSettings.globalize_path("res://test-output/"+name+".png"))==OK)

func _run() -> void:
	assert(is_equal_approx(DMUI.profile_weapon_share(585,675),86.6666666667))
	assert(is_equal_approx(DMUI.profile_weapon_share(90,675),13.3333333333))
	assert(DMUI.profile_weapon_share(0,0)==0.0)
	var saves := root.get_node("SaveManager")
	var path := "user://dm_career_probe_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"DMProbe","elo":1550,"day":12,"preferred_role":"ENTRY","role_choice_confirmed":true}))
	file.close()
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	var deadline := Time.get_ticks_msec()+90000
	while not bool(game.get("startup_complete")) and Time.get_ticks_msec()<deadline:
		await process_frame
	assert(bool(game.get("startup_complete")))
	game.set("clock_running",false)
	game.call("_set_ui_preferences","ru",1.0,false,false)
	await process_frame
	var c: Dictionary=game.get("career")
	Calendar.state(c)["minute"]=20*60
	Calendar.state(c)["energy"]=100
	Form.ensure(c)["fatigue"]=0.0
	game.call("_show_page","CYBERSHOKE")
	await process_frame
	var body := game.get("page_container") as Control
	assert(body.find_child("DMTab_SEASON",true,false) is Button)
	assert(body.find_child("DMTab_COACH",true,false) is Button)
	var s := DM.state(c)
	# Controlled cohort of real existing identities. All results are computed
	# by the production DM combat kernel over seven actual combat days.
	var who := str(c["faceit_players"][0]["id"])
	for day in range(12,19):
		c["day"]=day
		Calendar.state(c)["minute"]=20*60
		var rows := []
		for i in range(12):
			var p: Dictionary=c["faceit_players"][i]
			Form.ensure(p)["fatigue"]=0.0
			var entry := DM.row(p,"AK-47" if i%2==0 else "AWP")
			entry["joined_at"]=DM.stamp(c)
			entry["departure_bucket"]=999999
			rows.append(entry)
		s["servers"][0]["rows"]=rows
		s["servers"][0]["last"]=DM.stamp(c)
		if day<19:
			Calendar.state(c)["energy"]=100
			Form.ensure(c)["fatigue"]=0.0
			assert(DM.join(c,0,"AK-47","TAP"))
			for i in range(15):
				assert(DM.train_step(c))
				DM._simulate(c,0,3,DM.stamp(c)+3)
				Calendar.state(c)["minute"]+=3
			assert(DM.finish(c)["minutes"]==45)
			DM._simulate(c,0,15,DM.stamp(c)+15)
			Calendar.state(c)["minute"]+=15
		else:
			for i in range(4):
				DM._simulate(c,0,15,DM.stamp(c)+15)
				Calendar.state(c)["minute"]+=15
	assert(DM.personal(c)["minutes"]==315)
	# Exercise more than one leaderboard page with actual combat from two
	# additional disjoint cohorts, not artificial rating rows.
	for day in range(12,19):
		c["day"]=day
		Calendar.state(c)["minute"]=20*60
		var start := DM.stamp(c)
		for map_index in [1,2]:
			var extra := []
			for i in range(12):
				var person: Dictionary=c["faceit_players"][12*map_index+i]
				Form.ensure(person)["fatigue"]=0.0
				var entry := DM.row(person,"AK-47" if i%2==0 else "AWP")
				entry["joined_at"]=start
				entry["departure_bucket"]=999999
				extra.append(entry)
			s["servers"][map_index]["rows"]=extra
			for step in range(1,5): DM._simulate(c,map_index,15,start+step*15)
		Calendar.state(c)["minute"]+=60
	assert(CareerDM.ladder(s,1).size()==37)
	game.call("_dm_open_platform_profile",who)
	await process_frame
	assert(body.find_child("DMProfilePicker",true,false)==null)
	var initial_results := body.find_child("DMProfileSearchResults",true,false) as ItemList
	assert(initial_results!=null and not initial_results.visible and initial_results.item_count==0)
	assert(body.find_child("DMProfileHistory",true,false) is Tree)
	assert(body.find_child("DMProfileChart",true,false)!=null)
	var shares := body.find_children("DMProfileWeaponShare","Label",true,false)
	var ledger: Dictionary=s["career_profiles"][who]
	assert(shares.size()==ledger["weapons"].size())
	var share_sum := 0.0
	for node in shares:
		var share := node as Label
		var weapon := str(share.get_meta("weapon"))
		var expected := 100.0*float(ledger["weapons"][weapon][0])/float(ledger["total"][0])
		assert(is_equal_approx(float(share.get_meta("percentage")),expected))
		assert(share.text=="%.1f%%"%expected)
		share_sum+=expected
	assert(is_equal_approx(share_sum,100.0))
	assert(body.find_child("DMWeaponDistribution",true,false) is PanelContainer)
	assert(body.find_child("DMFavoriteWeapon",true,false) is Label)
	assert(DMUI.weapon_share_color("AWP")!=DMUI.weapon_share_color("Glock-18"))
	await _snap("dm-career-profile")
	var chart := body.find_child("DMProfileChart",true,false)
	var period := body.find_child("DMProfilePeriod",true,false) as OptionButton
	var metric := body.find_child("DMProfileMetric",true,false) as OptionButton
	period.select(1)
	period.item_selected.emit(1)
	metric.select(1)
	metric.item_selected.emit(1)
	assert(chart.points.size()==18 and chart.metric==2)
	(body.find_child("DMProfileMine",true,false) as Button).pressed.emit()
	await process_frame
	assert(str(game.get_meta("dm_platform_profile"))=="you")
	var own_share := body.find_child("DMProfileWeaponShare",true,false) as Label
	assert(own_share!=null and own_share.text=="100.0%")
	game.call("_dm_open_platform_profile",who)
	await process_frame
	var profile_search := body.find_child("DMProfileSearch",true,false) as LineEdit
	profile_search.text="__no_such_dm_player__"
	profile_search.text_changed.emit(profile_search.text)
	await process_frame
	var profile_results := body.find_child("DMProfileSearchResults",true,false) as ItemList
	var search_hint := body.find_child("DMProfileSearchHint",true,false) as Label
	assert(not profile_results.visible and profile_results.item_count==0 and search_hint.visible)
	assert(body.find_child("DMProfileChart",true,false)!=null)
	assert(str(game.get_meta("dm_platform_profile"))==who)
	profile_search.text=""
	profile_search.text_changed.emit("")
	await process_frame
	assert(not profile_results.visible and not search_hint.visible)
	assert(body.find_child("DMProfileChart",true,false)!=null)
	var other: Dictionary=c["faceit_players"][1]
	profile_search.text=str(other["name"])
	profile_search.text_changed.emit(profile_search.text)
	assert(profile_results.visible and profile_results.item_count>0 and profile_results.item_count<=6)
	assert(str(profile_results.get_item_text(0)).to_lower()==profile_search.text.to_lower())
	assert(str(game.get_meta("dm_platform_profile"))==who)
	var chosen := str(profile_results.get_item_metadata(0))
	profile_search.text_submitted.emit(profile_search.text)
	# Profile routing is deferred to avoid freeing the emitting search widget.
	await process_frame
	await process_frame
	assert(str(game.get_meta("dm_platform_profile"))==chosen)
	profile_search=body.find_child("DMProfileSearch",true,false) as LineEdit
	profile_results=body.find_child("DMProfileSearchResults",true,false) as ItemList
	assert(is_instance_valid(profile_search) and is_instance_valid(profile_results))
	assert(not profile_results.visible and profile_search.text.is_empty())
	assert(body.find_child("DMProfileChart",true,false)!=null)
	game.call("_dm_tab","SEASON")
	await process_frame
	var board := body.find_child("DMSeasonBoard",true,false) as Tree
	assert(board!=null and board.get_root().get_child_count()==30)
	await _snap("dm-career-season")
	(body.find_child("DMSeasonMine",true,false) as Button).pressed.emit()
	assert(str(board.get_selected().get_metadata(0))=="you")
	var pagination := body.find_child("DMSeasonPage",true,false) as Label
	assert(pagination.text.contains("37"))
	var previous := body.find_child("DMSeasonPrev",true,false) as Button
	var next := body.find_child("DMSeasonNext",true,false) as Button
	if not previous.disabled: previous.pressed.emit()
	assert(board.get_root().get_child_count()==30 and not next.disabled)
	next.pressed.emit()
	assert(board.get_root().get_child_count()==7 and next.disabled and not previous.disabled)
	assert(board.get_root().get_first_child().get_text(0)=="31")
	await _snap("dm-season-page2")
	previous.pressed.emit()
	assert(board.get_root().get_child_count()==30 and previous.disabled)
	var season_search := body.find_child("DMSeasonSearch",true,false) as LineEdit
	season_search.text="__no_such_ranked_player__"
	season_search.text_changed.emit(season_search.text)
	assert(board.get_root().get_child_count()==0 and pagination.text.contains("0–0"))
	season_search.text=who
	season_search.text_changed.emit(who)
	assert(board.get_root().get_child_count()==1)
	board.get_root().get_first_child().select(0)
	board.item_activated.emit()
	await process_frame
	await process_frame
	assert(game.get("dm_tab")=="PROFILES" and str(game.get_meta("dm_platform_profile"))==who)
	game.call("_dm_tab","COACH")
	await process_frame
	Contracts.state(c)["balance"]=150
	game.call("_dm_tab","COACH")
	await process_frame
	assert(body.find_child("DMCoachBuy",true,false) is Button)
	await _snap("dm-coach-shop")
	(body.find_child("DMCoachBuy",true,false) as Button).pressed.emit()
	await process_frame
	assert(int(Contracts.state(c)["balance"])==100)
	assert(CareerDM.active(Contracts.state(c),DM.stamp(c)))
	assert(body.find_child("DMCoachBuy",true,false)==null)
	# Explicit known-format evidence fixture exercises the actionable report.
	for i in range(5): CareerDM.observe(c,{"rating":0.85,"won":false,"opening_win":1,"opening_loss":4},int(c["day"]))
	game.call("_dm_tab","COACH")
	await process_frame
	assert(body.find_child("DMCoachPrepare",true,false) is Button)
	await _snap("dm-coach-active")
	(body.find_child("DMCoachPrepare",true,false) as Button).pressed.emit()
	await process_frame
	assert(game.get("dm_tab")=="SERVERS" and game.get("dm_weapon")=="AK-47" and game.get("dm_style")=="TAP")
	assert(int(game.get_meta("dm_target_minutes"))==30)
	game.call("_dm_tab","COACH")
	Contracts.state(c)["dm_coach_until"]=DM.stamp(c)
	preload("res://scripts/cybershoke_ui.gd").refresh(game)
	await process_frame
	await process_frame
	assert(body.find_child("DMCoachPrepare",true,false)==null and body.find_child("DMCoachBuy",true,false)!=null)
	root.get_node("Soundtrack").shutdown()
	await create_timer(0.25).timeout
	print("PASS: actual DM profile, seasonal leaderboard, coach purchase and training preparation")
	quit()
