extends VBoxContainer
const Screen = preload("res://scripts/cs_updates_ui.gd")
var career := {"day":1}
var cs_update_serial := -1
var cs_update_tab := "NOTES"
var page_container := VBoxContainer.new()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#15202e"))

func _ready() -> void:
	get_window().content_scale_size = Vector2i.ZERO
	var strip := HBoxContainer.new()
	add_child(strip)
	var title := Label.new()
	title.text = "   ПРОТОТИП  /  Демо-данные     "
	strip.add_child(title)
	for day in [1,3654]:
		var pick := Button.new()
		pick.text = "Старт" if day==1 else "Архив"
		pick.pressed.connect(func():
			career.day = day
			_select_cs_update("NOTES",-1))
		strip.add_child(pick)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,16)
	add_child(margin)
	margin.add_child(page_container)
	page_container.add_theme_constant_override("separation",12)
	get_viewport().size_changed.connect(func(): _select_cs_update(cs_update_tab,cs_update_serial))
	var args := OS.get_cmdline_user_args()
	if "--hd" in args: get_window().size=Vector2i(1920,1080)
	if "--meta" in args or "--major" in args: career.day=370
	_select_cs_update("META" if "--meta" in args else "NOTES",8 if "--major" in args else -1)

func _select_cs_update(tab: String, serial: int) -> void:
	cs_update_tab = tab
	cs_update_serial = serial
	for child in page_container.get_children():
		page_container.remove_child(child)
		child.queue_free()
	Screen.build(self)
