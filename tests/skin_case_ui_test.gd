extends SceneTree
const CasePanel = preload("res://scripts/skin_case_ui.gd")
const Market = preload("res://scripts/skin_market.gd")
const Cases = preload("res://scripts/skin_cases.gd")
class MockHost extends Control:
	var career := {"day":1,"player_name":"QA","elo":650,"pro_career":{"balance":100000},"faceit_players":[]}
	var ui_language := "ru"
	var browser_shell: Control
	func _pause_clock(_x: bool): pass
class MockPage extends Control:
	var embedded := false
	var wallet_value: Label
	var collection_value: Label
	var person := {"id":"you"}
	func loc(ru: String,_en: String) -> String: return ru
	func owns() -> bool: return true
	func _peer_allowed() -> bool: return true
	func _skin_texture(id: String) -> Texture2D:
		for ext in ["png","jpg","webp"]:
			var path := "res://assets/skins/"+id+"."+str(ext)
			if ResourceLoader.exists(path): return load(path) as Texture2D
		return null
func _initialize(): call_deferred("_run")
func _run():
	root.size=Vector2i(1280,720)
	var host := MockHost.new()
	root.add_child(host)
	var page := MockPage.new()
	host.add_child(page)
	Market.bootstrap(host.career,1)
	var path := "user://case_panel_recheck_%d.json"%Time.get_ticks_usec()
	root.get_node("SaveManager").set("save_path",path)
	var panel := CasePanel.new()
	page.add_child(panel)
	panel.position=Vector2(32,32)
	panel.size=Vector2(1130,600)
	panel.theme=preload("res://scripts/interface_ui.gd").make_theme()
	panel.setup(host,page)
	await process_frame
	panel._confirm()
	panel.confirmation.canceled.emit()
	panel.confirmation.hide()
	panel._open()
	assert(int(host.career["skin_market"]["case_total"])==0)
	panel._confirm()
	panel.confirmation.confirmed.emit()
	panel.confirmation.hide()
	await process_frame
	print("panel debug: ",panel.result_label.text," busy=",panel.busy," children=",panel.strip.get_child_count()," total=",host.career["skin_market"]["case_total"])
	assert(panel.busy and panel.strip.get_child_count()==17)
	assert(int(host.career["skin_market"]["case_total"])==1)
	var cash := Market.wallet(host.career)
	panel._open()
	assert(Market.wallet(host.career)==cash)
	await create_timer(2.7).timeout
	assert(not panel.busy and panel.result_label.text.contains("Выпало:"))
	var midpoint := panel.strip.position.x+panel.winning_card.position.x+panel.winning_card.size.x*0.5
	assert(absf(midpoint-panel.reel.size.x*0.5)<1.0)
	panel._open()
	assert(Market.wallet(host.career)==cash and int(host.career["skin_market"]["case_total"])==1)
	var saved := FileAccess.open(path,FileAccess.READ)
	assert(saved!=null)
	var data: Dictionary=JSON.parse_string(saved.get_as_text())
	saved.close()
	assert(data["skin_market"]["case_last"]["id"]==host.career["skin_market"]["case_last"]["id"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: case panel cancel, saved result, animation alignment and confirmation replay prevention")
	quit()
