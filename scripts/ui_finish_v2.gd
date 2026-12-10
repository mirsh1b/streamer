extends RefCounted

# Shared visual vocabulary. Never change the inherited content margins: the
# same layouts must fit at 720p and with larger interface scaling.
static func shape(source: StyleBox, fill: Color, edge: Color, radius: int = 6, emphasis: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	if emphasis==1: s.border_width_bottom=2
	elif emphasis==2: s.border_width_left=3
	elif emphasis==3:
		s.set_border_width_all(2)
		s.draw_center=false
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		s.set_content_margin(side,source.get_margin(side))
	return s

static func _paint(t: Theme, kind: String, key: String, fill: Color, edge: Color, radius: int = 6, emphasis: int = 0) -> void:
	var original: StyleBox=t.get_stylebox(key,kind) if t.has_stylebox(key,kind) else ThemeDB.get_default_theme().get_stylebox(key,kind)
	t.set_stylebox(key,kind,shape(original,fill,edge,radius,emphasis))

# Additional states not covered by the original native control finish.
static func extras(t: Theme,bg: Color,raised: Color,edge: Color,accent: Color,ink: Color,muted: Color) -> void:
	var neutral := bg.lerp(raised,0.65)
	var hover := raised.lerp(accent,0.10)
	var selected := raised.lerp(accent,0.17)
	var subtle_edge := edge.lerp(accent,0.20)
	var kind := "MenuButton"
	_paint(t,kind,"normal",raised,edge)
	_paint(t,kind,"hover",hover,subtle_edge)
	_paint(t,kind,"pressed",selected,accent,6,1)
	_paint(t,kind,"hover_pressed",selected.lightened(0.035),accent,6,1)
	_paint(t,kind,"disabled",neutral,edge.lerp(bg,0.35))
	_paint(t,kind,"focus",Color.TRANSPARENT,accent.lightened(0.18),6,3)
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		t.set_color(state,kind,ink)
	t.set_color("font_disabled_color",kind,muted)
	for control in ["CheckBox","CheckButton"]:
		_paint(t,control,"focus",Color.TRANSPARENT,accent.lightened(0.18),6,3)
	for control in ["ItemList","Tree"]:
		_paint(t,control,"selected",selected,subtle_edge,4,2)
		_paint(t,control,"selected_focus",selected,accent,4,2)
		_paint(t,control,"hovered_selected",hover,subtle_edge,4,2)
		_paint(t,control,"hovered_selected_focus",selected,accent,4,2)
	for control in ["Panel","PanelContainer"]:
		if not t.has_stylebox("panel",control):
			_paint(t,control,"panel",bg.lerp(raised,0.50),edge,7)
