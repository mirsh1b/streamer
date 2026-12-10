extends RefCounted

const BaseUI = preload("res://scripts/interface_ui.gd")
const VisualKit = preload("res://scripts/ui_visuals.gd")
const BG := Color("#0b111a")
const PANEL := Color("#141e2a")
const ALT := Color("#1b2836")
const CYAN := Color("#64d9e3")
const PINK := Color("#c58de6")
const VIOLET := Color("#ad8dff")
const GREEN := Color("#42e6ad")
const RED := Color("#ff668b")
const GOLD := Color("#ffd073")
const WHITE := Color("#eef5ff")
const MUTED := Color("#a5b8ce")
const LINE := Color("#2b3c4d")
const NAV := ["OVERVIEW","NEWS","PROFILE","TRAINING","CALENDAR","FACEIT","AIM","SOCIAL","LIVE","LADDER","STATS","FACEIT_SEASON","CAREER","ROSTER","SCENE","TOURNAMENTS","PRO_STATS","AWARDS","INBOX","MENU"]
const EXTERNAL_PAGES := ["FACEIT","AIM"]

static func enabled(page: String) -> bool:
	return not page in EXTERNAL_PAGES

static func ink(color: Color) -> Color:
	if color == BaseUI.ACCENT:
		return CYAN
	if color == BaseUI.TEXT:
		return WHITE
	if color == BaseUI.MUTED:
		return MUTED
	return color

# Translate legacy shared surface tokens, not arbitrary team/semantic colors.
static func surface_color(color: Color) -> Color:
	if color == BaseUI.BG:
		return BG
	if color == BaseUI.SIDEBAR or color == BaseUI.PANEL:
		return PANEL
	if color == BaseUI.PANEL_ALT:
		return ALT
	if color == BaseUI.LINE:
		return LINE
	if color == BaseUI.ACCENT:
		return CYAN
	if color == BaseUI.ACCENT_DARK:
		return Color("#12323d")
	return color

static func panel(color: Color = CYAN, strong: bool = false) -> StyleBoxFlat:
	var style := BaseUI.surface(PANEL, LINE.lerp(color, 0.20) if not strong else LINE.lerp(color, 0.45), 10)
	style.border_width_top = 2 if strong else 1
	style.shadow_color = Color(0, 0, 0, 0.18)
	style.shadow_size = 3 if strong else 0
	style.shadow_offset = Vector2.ZERO
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style

static func navigation(selected: bool, hover: bool) -> StyleBoxFlat:
	var style := BaseUI.surface(Color("#203b45") if selected else (ALT if hover else Color.TRANSPARENT), CYAN.darkened(0.2) if selected else (LINE if hover else Color.TRANSPARENT), 8)
	style.border_width_left = 3 if selected else 1
	style.content_margin_left = 10
	style.content_margin_right = 6
	if selected:
		style.shadow_color = Color.TRANSPARENT
		style.shadow_size = 0
	return style

static func action(button: Button, primary: bool, color: Color = CYAN) -> void:
	var normal := BaseUI.surface(color if primary else ALT, color if primary else LINE, 7)
	var hover := BaseUI.surface(color.lightened(0.16) if primary else Color("#26384a"), color, 7)
	hover.shadow_color = Color.TRANSPARENT
	hover.shadow_size = 0
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", BaseUI.surface(PANEL, LINE.darkened(0.4), 5))
	button.add_theme_color_override("font_color", BG if primary else WHITE)
	button.add_theme_color_override("font_hover_color", BG if primary else WHITE)
	button.add_theme_color_override("font_pressed_color", BG if primary else WHITE)
	button.add_theme_color_override("font_disabled_color", MUTED.darkened(0.3))
	var focus := BaseUI.surface(Color.TRANSPARENT,color.lightened(0.25),7)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus",focus)

static func width(ui) -> float:
	var viewport_width: float = ui.get_viewport_rect().size.x
	if is_instance_valid(ui.page_scroll) and ui.page_scroll.size.x > 100.0:
		return float(ui.page_scroll.size.x) - 30.0
	return maxf(320.0, viewport_width - 225.0)

static func row(parent: Control, horizontal: bool, gap: int = 8) -> BoxContainer:
	var box: BoxContainer = HBoxContainer.new() if horizontal else VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", gap)
	parent.add_child(box)
	return box

static func column(parent: Control, ratio: float = 1.0) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_stretch_ratio = ratio
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	return box

static func accent_card(ui, parent: Control, heading: String, subtitle: String = "", color: Color = CYAN) -> VBoxContainer:
	var body: VBoxContainer = ui._card(parent, heading, subtitle, 0)
	var frame := body.get_parent().get_parent() as PanelContainer
	frame.add_theme_stylebox_override("panel", panel(color))
	return body

static func separator(parent: Control) -> void:
	var line := HSeparator.new()
	line.add_theme_stylebox_override("separator", BaseUI.surface(LINE, LINE, 0))
	parent.add_child(line)

static func meter(ui, parent: Control, title: String, value: float, color: Color) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	parent.add_child(line)
	var heading: Label = ui._label(title, 12, MUTED, false)
	heading.custom_minimum_size.x = 94
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(heading)
	var bar: ProgressBar = ui._progress(value, color)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(bar)
	var number: Label = ui._label("%d%%" % roundi(value), 12, WHITE, true)
	number.custom_minimum_size.x = 35
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(number)

static func metric(ui, parent: Control, title: String, value: String, color: Color = WHITE) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tile := BaseUI.surface(Color("#101c29"), LINE.lerp(color,0.22),8)
	tile.border_width_top = 2
	frame.add_theme_stylebox_override("panel", tile)
	parent.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	frame.add_child(col)
	var caption: Label = ui._label(title, 11, MUTED, false)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(caption)
	var number: Label = ui._label(value, 20, color, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.autowrap_mode = TextServer.AUTOWRAP_OFF if value.length()<=14 else TextServer.AUTOWRAP_WORD_SMART
	col.add_child(number)
	BaseUI.readable_label(number)
	BaseUI.readable_label(caption)

static func header(ui, parent: Control, kicker: String, title: String, description: String) -> void:
	var frame := PanelContainer.new()
	frame.custom_minimum_size.y = 76
	frame.add_theme_stylebox_override("panel", panel(CYAN, true))
	parent.add_child(frame)
	var art := TextureRect.new()
	art.texture = VisualKit.texture(str(ui.active_page))
	art.custom_minimum_size.x = 240 if width(ui)>=1000.0 else (170 if width(ui)>=740.0 else 0)
	art.visible = width(ui)>=740.0
	art.size_flags_horizontal = Control.SIZE_SHRINK_END
	frame.clip_contents = true
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 9)
	if width(ui)>=740.0: margin.add_theme_constant_override("margin_right",250 if width(ui)>=1000.0 else 180)
	frame.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)
	box.add_child(ui._label(kicker, 11, CYAN, true))
	var title_label: Label = ui._label("//  " + str(ui._t(title)), 27, WHITE, true)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title_label)
	if not description.is_empty():
		var detail: Label = ui._label(description, 12, MUTED, false)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(detail)


static var _neon_theme: Theme

static func page_theme() -> Theme:
	if _neon_theme != null:
		return _neon_theme
	var skin := BaseUI.make_theme().duplicate() as Theme
	for kind in ["Button","OptionButton","LineEdit","CheckButton","Label","PopupMenu","ItemList"]:
		skin.set_color("font_color",kind,WHITE)
		skin.set_color("font_hover_color",kind,CYAN)
		skin.set_color("font_pressed_color",kind,CYAN)
		skin.set_color("font_disabled_color",kind,MUTED.darkened(0.35))
	for kind in ["Button","OptionButton"]:
		skin.set_stylebox("normal",kind,BaseUI.surface(ALT,LINE,5))
		skin.set_stylebox("hover",kind,BaseUI.surface(ALT.lightened(0.05),CYAN,5))
		skin.set_stylebox("pressed",kind,BaseUI.surface(Color("#12323d"),CYAN,5))
		skin.set_stylebox("focus",kind,BaseUI.surface(Color.TRANSPARENT,VIOLET,5))
	for kind in ["Button","OptionButton"]:
		skin.set_stylebox("disabled",kind,BaseUI.surface(PANEL,LINE.darkened(0.35),5))
	skin.set_stylebox("panel","PanelContainer",panel())
	skin.set_stylebox("panel","Panel",panel())
	skin.set_stylebox("background","ProgressBar",BaseUI.surface(ALT,LINE,4))
	skin.set_stylebox("fill","ProgressBar",BaseUI.surface(CYAN,CYAN,4))
	skin.set_stylebox("panel","TabContainer",panel())
	skin.set_stylebox("tab_selected","TabContainer",BaseUI.surface(Color("#12323d"),CYAN,4))
	skin.set_stylebox("tab_unselected","TabContainer",BaseUI.surface(ALT,LINE,4))
	skin.set_stylebox("tab_hovered","TabContainer",BaseUI.surface(ALT,VIOLET,4))
	skin.set_stylebox("separator","HSeparator",BaseUI.surface(LINE,LINE,0))
	skin.set_stylebox("separator","VSeparator",BaseUI.surface(LINE,LINE,0))
	skin.set_stylebox("normal","LineEdit",BaseUI.surface(BG,LINE,5))
	skin.set_stylebox("focus","LineEdit",BaseUI.surface(BG,CYAN,5))
	skin.set_stylebox("panel","ItemList",BaseUI.surface(BG,LINE,5))
	skin.set_stylebox("selected","ItemList",BaseUI.surface(Color("#12323d"),CYAN.darkened(0.25),4))
	skin.set_stylebox("selected_focus","ItemList",BaseUI.surface(Color("#12323d"),CYAN,4))
	skin.set_stylebox("panel","PopupMenu",panel(VIOLET))
	skin.set_stylebox("hover","PopupMenu",BaseUI.surface(Color("#12323d"),CYAN,4))
	for kind in ["HScrollBar","VScrollBar"]:
		skin.set_stylebox("scroll",kind,BaseUI.surface(BG,LINE.darkened(0.4),3))
		skin.set_stylebox("grabber",kind,BaseUI.surface(LINE,LINE,3))
		skin.set_stylebox("grabber_highlight",kind,BaseUI.surface(CYAN.darkened(0.42),CYAN,3))
		skin.set_stylebox("grabber_pressed",kind,BaseUI.surface(CYAN.darkened(0.25),CYAN,3))
	BaseUI.apply_control_skin(skin, BG, ALT, LINE, CYAN, WHITE, MUTED)
	_neon_theme = skin
	return _neon_theme

static var _profile_icon: Texture2D

static func profile_icon() -> Texture2D:
	if _profile_icon == null:
		var image := Image.new()
		if image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24"><g fill="none" stroke="#d6e8f6" stroke-width="1.7" stroke-linecap="round"><circle cx="12" cy="7" r="4"/><path d="M4 21V18Q4 13 12 13T20 18V21Z"/></g></svg>') == OK:
			_profile_icon = ImageTexture.create_from_image(image)
	return _profile_icon


static var _header_texture: Texture2D
static var _header_checked := false

static func header_texture() -> Texture2D:
	if _header_checked:
		return _header_texture
	_header_checked = true
	var path := "res://assets/cyber_header.svg"
	if ResourceLoader.exists(path,"Texture2D"):
		_header_texture = ResourceLoader.load(path,"Texture2D") as Texture2D
	elif FileAccess.file_exists(path):
		var source := FileAccess.get_file_as_string(path)
		var image := Image.new()
		if not source.is_empty() and image.load_svg_from_string(source) == OK:
			_header_texture = ImageTexture.create_from_image(image)
	return _header_texture
