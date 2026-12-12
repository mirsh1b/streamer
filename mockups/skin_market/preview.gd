extends VBoxContainer
const Catalog = preload("res://scripts/skin_catalog.gd")
class DemoMarket extends "res://scripts/skin_market_ui.gd":
	func _confirm(_id: String) -> void: pass
	func _trade() -> void: pass
	func _toggle_favorite(_id: String) -> void: pass

var career := {}
var page_scroll := ScrollContainer.new()
var ui_language := "ru"
var animate_pages := false
var match_busy := true
var activity_busy := false
var room_open := false
var planner_running := false
var page: DemoMarket

func _live_page_stamp() -> int: return 0

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#101b29"))

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--ui-review-quit" in args: get_node("/root/Soundtrack").shutdown()
	get_window().content_scale_size=Vector2i.ZERO
	if not "--empty" in args and not "--small" in args: get_window().size=Vector2i(1920,1080)
	var strip := HBoxContainer.new()
	add_child(strip)
	var title := Label.new()
	title.text="   ПРОТОТИП GODOT     /     Демоданные · сделки отключены      "
	strip.add_child(title)
	for mode in ["Лоты","Пустой рынок"]:
		var button := Button.new()
		button.text=mode
		button.pressed.connect(func(): show_market(mode=="Пустой рынок",true))
		strip.add_child(button)
	page_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_child(page_scroll)
	await get_tree().process_frame
	show_market("--empty" in args,not "--grid" in args)

func show_market(empty: bool, rows: bool) -> void:
	if is_instance_valid(page):
		page_scroll.remove_child(page)
		page.queue_free()
	career={"day":1,"player_name":"Demo","pro_career":{"balance":0 if empty else 1520},"skin_market":{"earned_supply_version":1,"stock":{},"own":[],"npc":{}}}
	if not empty:
		for i in 30: career.skin_market.stock[Catalog.ITEMS[i].id]=1+i%6
	set_meta("skin_market_view_state",{"rows":rows})
	page=DemoMarket.new()
	page_scroll.add_child(page)
	page.setup(self,{"id":"you","name":"Demo"},true)
	if "--filtered" in OS.get_cmdline_user_args():
		page.query.text="нет совпадений"
		page.refresh()
