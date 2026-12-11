extends SceneTree
const Meta = preload("res://scripts/cs_meta.gd")
const UI = preload("res://scripts/interface_ui.gd")
var game: Control
func _initialize() -> void:
	call_deferred("_run")

func settle() -> void:
	for i in range(5): await process_frame
	await create_timer(0.06).timeout

func press(id: String) -> void:
	var b := game.find_child(id,true,false) as Button
	assert(is_instance_valid(b) and not b.disabled and b.is_visible_in_tree(),"Unavailable button: "+id)
	b.pressed.emit()
	await settle()

func measure(tag: String) -> void:
	await settle()
	var scroll := game.get("page_scroll") as ScrollContainer
	var defects := UI.layout_defects(game.get("page_container"))
	print("CS UPDATES ",root.size," ",tag," vertical=",scroll.get_v_scroll_bar().visible," horizontal=",scroll.get_h_scroll_bar().visible," labels=",defects.size())
	assert(not scroll.get_v_scroll_bar().visible and not scroll.get_h_scroll_bar().visible and defects.is_empty(),str(defects))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/cs-updates-%d-%s.png"%[root.size.x,tag])==OK)

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://qa_cs_updates_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"player_name":"MetaQA","elo":1550,"day":100,"calendar":{"minute":900,"energy":100}}))
	file.close()
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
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
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i.ZERO
	var browser := game.get("browser_shell") as Control
	var c: Dictionary=game.get("career")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	for size in [Vector2i(1280,720),Vector2i(1600,900)]:
		root.size=size
		await settle()
		browser.call("open_site","cs-updates")
		await settle()
		assert(game.get("active_page")=="CS_UPDATES")
		assert(is_instance_valid(game.find_child("BrowserTab_cs-updates",true,false)))
		for day in [1,3654]:
			c["day"]=day
			game.call("_select_cs_update","NOTES",-1)
			await measure("notes-%d"%day)
			var latest:=int(Meta.snapshot(day)["serial"])
			if latest>5:
				await press("CSArchiveNext")
				assert(int(game.get("cs_update_serial"))<latest)
				await press("CSArchivePrev")
				assert(int(game.get("cs_update_serial"))==-1)
				await press("CSRelease_%d"%(latest-1))
				assert(int(game.get("cs_update_serial"))==latest-1)
				await measure("historical-%d"%(latest-1))
				var latest_major: Dictionary={}
				for entry in Meta.timeline(day):
					if entry["kind"]=="MAJOR": latest_major=entry
				assert(not latest_major.is_empty())
				game.call("_select_cs_update","NOTES",int(latest_major["serial"]))
				await measure("major")
				for change in latest_major["changes"]:
					var delta:=game.find_child("CSChange_"+str(change["group"])+"_"+str(change["key"]),true,false) as Label
					assert(is_instance_valid(delta) and delta.text=="%+.1f"%(float(change["delta"])*0.5))
			await press("CSCurrentMeta")
			await measure("meta-%d"%day)
			for group in Meta.GROUPS:
				for key in Meta.KEYS[group]:
					var item:=game.find_child("CSMeta_"+group+"_"+key,true,false) as Label
					assert(is_instance_valid(item) and item.text=="%+.1f"%Meta.offset(Meta.snapshot(day),group,key))
			browser.call("open_site","home")
			await settle()
			browser.call("open_site","cs-updates")
			await settle()
			assert(game.get("cs_update_tab")=="META")
			await press("CSNotes")
	# Opening news never advances the career; an actual new release refreshes the header.
	var next_day:=int(Meta.timeline(4000)[-1]["day"])
	c["day"]=next_day-1
	game.call("_select_cs_update","NOTES",-1)
	await settle()
	var before: String=(game.find_child("CSMetaVersion",true,false) as Label).text
	c["day"]=next_day
	game.call("_refresh_clock")
	await settle()
	assert((game.find_child("CSMetaVersion",true,false) as Label).text!=before)
	assert(int(c["day"])==next_day)
	print("PASS: native CS 2 Updates browser, twelve layouts, archive, actual coefficients, restored tab, new release refresh")
	game.queue_free()
	await process_frame
	quit()
