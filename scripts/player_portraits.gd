extends RefCounted

# Cosmetic character identity, independent of individual FACEIT accounts.
const COUNT := 30
const LEGACY_COUNT := 10
const FIELD := "player_portrait"
const BASE := "res://assets/player_portraits/portrait_%02d.webp"
static var _cache: Dictionary = {}

static func valid(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and int(value) >= 0 and int(value) < COUNT

static func choice(c: Dictionary) -> int:
	var value: Variant = c.get(FIELD, -1)
	return int(value) if valid(value) else posmod(str(c.get("player_name", "ROOKIE")).hash(), LEGACY_COUNT)

static func texture(index: int) -> Texture2D:
	if not valid(index): return null
	if _cache.has(index): return _cache[index] as Texture2D
	var path := BASE % (index + 1)
	if not ResourceLoader.exists(path, "Texture2D"): return null
	var result := ResourceLoader.load(path, "Texture2D") as Texture2D
	if result != null: _cache[index] = result
	return result

static func available() -> bool:
	for index in range(COUNT):
		if texture(index) == null: return false
	return true

static func picker(parent: Control, selected: int, ru: bool, on_change: Callable, tile: int = 106) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "PlayerPortraitGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	parent.add_child(grid)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for index in range(COUNT):
		var button := Button.new()
		button.name = "PlayerPortrait%d" % index
		button.text = "%02d" % (index + 1)
		button.tooltip_text = ("Портрет %02d" if ru else "Portrait %02d") % (index + 1)
		button.icon = texture(index)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.custom_minimum_size = Vector2(tile, tile + 20)
		button.add_theme_constant_override("icon_max_width", tile - 12)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = index == selected
		button.disabled = button.icon == null
		button.pressed.connect(on_change.bind(index))
		grid.add_child(button)
	return grid

static func open_picker(owner: Control, selected: int, ru: bool, on_confirm: Callable) -> void:
	if is_instance_valid(owner.find_child("PlayerPortraitDialog", false, false)): return
	var dialog := ConfirmationDialog.new()
	dialog.name = "PlayerPortraitDialog"
	dialog.title = "Выбрать портрет персонажа" if ru else "Choose character portrait"
	dialog.ok_button_text = "Сохранить" if ru else "Save"
	dialog.cancel_button_text = "Отмена" if ru else "Cancel"
	dialog.set_meta("portrait", selected)
	owner.add_child(dialog)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	dialog.add_child(body)
	var hint := Label.new()
	hint.text = ("Выбери один из %d портретов. Прогресс не изменится." if ru else "Choose one of %d portraits. Career progress is unchanged.") % COUNT
	body.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.name = "PlayerPortraitScroll"
	scroll.custom_minimum_size = Vector2(560, clampf(owner.get_viewport_rect().size.y * 0.65, 160, 550))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var grid := picker(scroll, selected, ru, func(index: int): dialog.set_meta("portrait", index), 100)
	dialog.get_ok_button().disabled = not available()
	dialog.confirmed.connect(func():
		on_confirm.call(int(dialog.get_meta("portrait")))
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	dialog.popup_centered()
	if valid(selected): scroll.call_deferred("ensure_control_visible", grid.get_child(selected))

static func avatar_button(ui, dimensions: Vector2, fallback: Texture2D = null) -> Button:
	var button := Button.new()
	button.name = "ChangePlayerPortrait"
	var image := texture(choice(ui.career))
	button.icon = image if image != null else fallback
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = dimensions
	button.add_theme_constant_override("icon_max_width", int(dimensions.x) - 6)
	button.tooltip_text = "Изменить портрет" if ui.ui_language == "ru" else "Change portrait"
	button.disabled = ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running
	button.pressed.connect(func():
		if ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running: return
		open_picker(ui, choice(ui.career), ui.ui_language == "ru", func(index: int):
			if ui.match_busy or ui.activity_busy or ui.room_open or ui.planner_running: return
			if not valid(index) or texture(index) == null: return
			ui.career[FIELD] = index
			ui._save_faceit_social()))
	return button
