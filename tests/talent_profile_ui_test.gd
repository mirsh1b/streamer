extends SceneTree
const A = preload("res://scripts/player_attributes.gd")
const W = preload("res://scripts/faceit_world.gd")
var game: Control

func _initialize() -> void:
	call_deferred("_run")

func frames() -> void:
	for i in range(5): await process_frame

func login_faceit() -> void:
	var browser: Control=game.get("browser_shell")
	browser.call("open_site","faceit")
	await frames()
	if bool(game.get("faceit_login_required")):
		var login := game.find_child("FaceitLogin_main",true,false) as Button
		assert(is_instance_valid(login) and login.is_visible_in_tree() and not login.disabled)
		login.pressed.emit()
		await frames()
	assert(not bool(game.get("faceit_login_required")))

func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://test-output/lore-talent-"+name+".png")==OK)

func verify(p: Dictionary,kind: String,language: String,faceit: bool) -> Label:
	game.call("_open_profile",str(p["id"]),"FACEIT" if faceit else "")
	await frames()
	var page: Control=game.get("page_container")
	var header := page.find_child("FaceitProfileBanner" if faceit else "ProfileIdentity",true,false) as Control
	assert(header!=null and header.is_visible_in_tree())
	var nick := header.find_child("ProfileNickname",true,false) as Label
	assert(nick!=null and nick.text==str(p["name"]) and nick.is_visible_in_tree())
	var badges := header.find_children("ProfileTalentBadge*","Label",true,false)
	if kind.is_empty():
		assert(badges.is_empty())
		return null
	assert(badges.size()==1)
	var badge := badges[0] as Label
	assert(badge.text==A.prospect_label(kind,language))
	assert(badge.tooltip_text==A.prospect_hint(kind,language))
	assert(badge.is_visible_in_tree() and badge.get_theme_font_size("font_size")<nick.get_theme_font_size("font_size"))
	assert(not badge.get_global_rect().intersects(nick.get_global_rect()))
	assert(header.get_global_rect().encloses(badge.get_global_rect()))
	assert(not (game.get("page_scroll") as ScrollContainer).get_h_scroll_bar().visible)
	if faceit and str(p["name"]).length()<16:
		assert(badge.position.x>=nick.position.x+nick.size.x,"FACEIT badge should sit right of nickname")
		assert(absf(badge.get_global_rect().get_center().y-nick.get_global_rect().get_center().y)<3.0)
	return badge

func _run() -> void:
	var saves := root.get_node("SaveManager")
	var path := "user://profile_talent_qa_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"player_name":"TalentProfileQA","elo":1550,"day":12}))
	file.close()
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i.ZERO
	root.size=Vector2i(1280,720)
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	assert(bool(game.get("startup_complete")))
	game.set("clock_running",false)
	game.call("_set_ui_preferences","ru",1.0,false,false)
	await frames()
	var c: Dictionary=game.get("career")
	var found: Dictionary={}
	for p in c["faceit_players"]:
		var kind:=A.prospect_kind(p)
		if not found.has(kind) and str(p["name"]).length()<16: found[kind]=p
		if found.size()>=3: break
	assert(found.has("TALENT") and found.has("WORKER") and found.has(""))
	var browser: Control=game.get("browser_shell")
	await login_faceit()
	var badge:=await verify(found["TALENT"],"TALENT","ru",true)
	# Matched control: same real profile, same resolution, only badge hidden.
	badge.hide()
	await frames()
	await shot("before-720")
	badge.show()
	await frames()
	await shot("after-720")
	await verify(found["WORKER"],"WORKER","ru",true)
	await shot("worker-720")
	await verify(found[""],"","ru",true)
	browser.call("open_site","home")
	await verify(found["TALENT"],"TALENT","ru",false)
	await verify(found["WORKER"],"WORKER","ru",false)
	await shot("career-worker-720")
	game.call("_set_ui_preferences","en",1.0,false,false)
	root.size=Vector2i(1920,1080)
	await frames()
	browser=game.get("browser_shell")
	await login_faceit()
	await verify(found["WORKER"],"WORKER","en",true)
	await shot("worker-en-1080")
	# A long name must not push the marker or profile out of the card.
	var player: Dictionary=found["TALENT"]
	var original:=str(player["name"])
	player["name"]="VeryLongNicknameForProfileLayoutRegression"
	await verify(player,"TALENT","en",true)
	player["name"]=original
	game.queue_free()
	await process_frame
	var music:=root.get_node_or_null("Soundtrack")
	if music!=null and music.has_method("shutdown"):
		music.call("shutdown")
		await create_timer(0.2).timeout
	print("PASS: profile talent labels match classification; no ordinary badges; FACEIT and career layouts; RU/EN; 720p/1080p; long nicknames")
	quit()
