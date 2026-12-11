extends SceneTree
const Chemistry=preload("res://scripts/team_chemistry.gd")
const World=preload("res://scripts/faceit_world.gd")
const UI=preload("res://scripts/interface_ui.gd")
var game: Control
func _initialize() -> void: call_deferred("_run")
func settle() -> void:
	for i in range(5): await process_frame
	await create_timer(0.06).timeout
func click(id: String) -> void:
	var b:=game.find_child(id,true,false) as Button
	assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,id)
	b.pressed.emit()
	await settle()
func measure(tag: String) -> void:
	await settle()
	var scroll:=game.get("page_scroll") as ScrollContainer
	var defects:=UI.layout_defects(game.get("page_container"))
	print("CHEMISTRY ",root.size," ",tag," vertical=",scroll.get_v_scroll_bar().visible," horizontal=",scroll.get_h_scroll_bar().visible," labels=",defects.size())
	assert(not scroll.get_v_scroll_bar().visible and not scroll.get_h_scroll_bar().visible and defects.is_empty(),str(defects))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://test-output/chemistry-%d-%s.png"%[root.size.x,tag])==OK)
func _run() -> void:
	var saves:=root.get_node("SaveManager")
	var path:="user://chemistry_ui_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"player_name":"ChemistryQA","elo":1550,"day":100}))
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
	var c: Dictionary=game.get("career")
	var ids: Array=[]
	for p in c["faceit_players"]:
		if ids.size()<8: ids.append(str(p["id"]))
	assert(ids.size()==8)
	var graph: Dictionary={}
	c[Chemistry.FIELD]=graph
	var day:=int(c["day"])
	var me:=Chemistry.identity(c,{"id":"you"})
	Chemistry._store(graph,me,ids[0],[25,18,40,32,90,day,90.0],day)
	Chemistry._store(graph,me,ids[1],[8,1,0,0,40,day,10.0],day)
	for i in range(2,7):
		Chemistry._store(graph,ids[0],ids[i],[12,7,10,8,50,day,60.0],day)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	for size in [Vector2i(1280,720),Vector2i(1600,900)]:
		root.size=size
		await settle()
		game.call("_open_profile",ids[0],"CHEMISTRY")
		await settle()
		await click("ProfileChemistry")
		var v:=Chemistry.pair_score(c,me,ids[0],day)
		assert((game.find_child("ChemistryScore",true,false) as Label).text=="%.1f / 100"%v)
		assert((game.find_child("ChemistryTradeEffect",true,false) as Label).text=="%+.1f%%"%((Chemistry.factor(v)-1.0)*100.0))
		assert((game.find_child("ChemistryUtilityEffect",true,false) as Label).text==(game.find_child("ChemistryTradeEffect",true,false) as Label).text)
		assert((game.find_child("ChemistryAssistEffect",true,false) as Label).text==(game.find_child("ChemistryTradeEffect",true,false) as Label).text)
		await measure("positive")
		await click("ChemistryNext")
		assert(game.find_child("ChemistryPartner_5",true,false)!=null)
		await click("ChemistryPrev")
		game.call("_open_profile",ids[1],"CHEMISTRY")
		await measure("negative")
		assert((game.find_child("ChemistryTradeEffect",true,false) as Label).text.begins_with("-"))
		game.call("_open_profile",ids[7],"CHEMISTRY")
		await measure("neutral")
		assert((game.find_child("ChemistryScore",true,false) as Label).text=="50.0 / 100")
		game.call("_open_profile","you","CHEMISTRY")
		await measure("own")
		assert(is_instance_valid(game.find_child("ChemistryPartner_0",true,false)))
	assert(int(c["day"])==day)
	print("PASS: profile chemistry positive, negative, neutral, own, partner navigation, real effects and unchanged date")
	game.queue_free()
	await process_frame
	var music:=root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
		await create_timer(0.2).timeout
	quit()
