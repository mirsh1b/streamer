extends Control
# Paint-only, reusable profile affordance. Never handles clicks or changes navigation.
# Button padding is identical in each state, so compact rows never move on hover.

static func _box(accent: Color, fill: Color, width: int, radius: int = 5) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color=fill
	skin.border_color=accent
	skin.set_border_width_all(width)
	skin.set_corner_radius_all(radius)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		skin.set_content_margin(side,0)
	return skin

static func button(link: Button,accent: Color) -> void:
	var normal := link.get_theme_stylebox("normal")
	var fill := Color("#172536")
	if normal is StyleBoxFlat:
		fill=normal.bg_color
	# Preserve normal padding, including platform-specific icon/text spacing.
	var hover := _box(accent.lightened(0.14),fill.lerp(accent,0.20),2)
	var down := _box(accent,fill.lerp(accent,0.32),2)
	var focus := _box(accent.lightened(0.24),Color.TRANSPARENT,2)
	focus.draw_center=false
	for skin in [hover,down,focus]:
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
			skin.set_content_margin(side,normal.get_margin(side))
	link.add_theme_stylebox_override("hover",hover)
	link.add_theme_stylebox_override("pressed",down)
	link.add_theme_stylebox_override("hover_pressed",down)
	link.add_theme_stylebox_override("focus",focus)
	link.add_theme_color_override("font_hover_color",accent.lightened(0.38))
	link.add_theme_color_override("font_pressed_color",accent.lightened(0.44))
	link.add_theme_color_override("font_hover_pressed_color",accent.lightened(0.44))
	link.mouse_default_cursor_shape=Control.CURSOR_ARROW if link.disabled else Control.CURSOR_POINTING_HAND

# Native Tree rows may be rebuilt frequently (live DM and paging).
# Track the cell under the pointer, not a stored TreeItem, and draw a passive
# overlay above its nickname. No per-row nodes or mutations of player stats.
var board: Tree
var nickname_column := 0
var whole_row := false
var outline: StyleBoxFlat
var highlight := Rect2()

static func attach_tree(tree: Tree,column: int,accent: Color,row_opens_profile: bool) -> void:
	if tree.has_meta("profile_hover_attached"): return
	tree.set_meta("profile_hover_attached",true)
	var layer := new()
	layer.name="ProfileNicknameHover"
	layer.board=tree
	layer.nickname_column=column
	layer.whole_row=row_opens_profile
	layer.outline=_box(accent.lightened(0.16),Color(accent,0.075),2,4)
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.focus_mode=Control.FOCUS_NONE
	tree.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.mouse_default_cursor_shape=Control.CURSOR_ARROW
	if row_opens_profile:
		var hover := _box(accent.darkened(0.25),Color("#20364a"),1,3)
		tree.add_theme_stylebox_override("hovered",hover)
		tree.add_theme_stylebox_override("hovered_selected",hover)
		tree.add_theme_stylebox_override("hovered_selected_focus",hover)
		tree.add_theme_color_override("font_hovered_color",Color("#f1f7ff"))
	tree.mouse_entered.connect(layer._entered)
	tree.mouse_exited.connect(layer._exited)
	tree.visibility_changed.connect(layer._visibility_changed)
	layer.set_process(false)

func _entered() -> void:
	set_process(true)
	_update_hover()

func _exited() -> void:
	set_process(false)
	_set_highlight(Rect2(),false)

func _visibility_changed() -> void:
	if not board.is_visible_in_tree(): _exited()

func _process(_delta: float) -> void:
	_update_hover()

func _set_highlight(rect: Rect2,clickable: bool) -> void:
	var cursor := Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	if board.mouse_default_cursor_shape!=cursor: board.mouse_default_cursor_shape=cursor
	if highlight==rect: return
	highlight=rect
	queue_redraw()

func _update_hover() -> void:
	if not is_instance_valid(board) or not board.is_visible_in_tree(): return
	if board.get_viewport().gui_get_hovered_control()!=board:
		_set_highlight(Rect2(),false)
		return
	var pointer := board.get_local_mouse_position()
	var item := board.get_item_at_position(pointer)
	var column := board.get_column_at_position(pointer)
	if item==null or column<0 or (not whole_row and column!=nickname_column) or not item.is_selectable(nickname_column):
		_set_highlight(Rect2(),false)
		return
	var data: Variant=item.get_metadata(0)
	var identity := str(data.get("id","")) if data is Dictionary else (str(data) if data is String else "")
	if identity.is_empty():
		_set_highlight(Rect2(),false)
		return
	var rect := board.get_item_area_rect(item,nickname_column)
	# Account for scrolled content only if the returned row isn't at the pointer.
	if pointer.y<rect.position.y or pointer.y>=rect.end.y:
		rect.position-=board.get_scroll()
	if pointer.y<rect.position.y or pointer.y>=rect.end.y:
		_set_highlight(Rect2(),true)
		return
	rect=rect.intersection(Rect2(Vector2.ZERO,board.size)).grow(-1)
	_set_highlight(rect if rect.has_area() else Rect2(),true)

func _draw() -> void:
	if highlight.has_area() and outline!=null:
		draw_style_box(outline,highlight)
