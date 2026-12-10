extends RefCounted
const NativeIcons = preload("res://scripts/ui_native_icons.gd")

# Paint the native controls without changing their layout metrics. A theme can
# be rebuilt for another workspace, so never mutate the inherited StyleBoxes.
static func paint(theme: Theme, kind: String, key: String, fill: Color, edge: Color, radius: int = 4) -> StyleBoxFlat:
	var inherited: StyleBox = theme.get_stylebox(key,kind) if theme.has_stylebox(key,kind) else ThemeDB.get_default_theme().get_stylebox(key,kind)
	var skin := StyleBoxFlat.new()
	skin.bg_color = fill
	skin.border_color = edge
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(radius)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		skin.set_content_margin(side,inherited.get_margin(side))
	theme.set_stylebox(key,kind,skin)
	return skin

static func polish(theme: Theme, bg: Color, raised: Color, edge: Color, accent: Color, text: Color, muted: Color) -> void:
	var soft := raised.lerp(accent,0.12)
	var selected := raised.lerp(accent,0.20)
	for kind in ["Tree","ItemList"]:
		paint(theme,kind,"hovered",soft,edge.lerp(accent,0.30),3)
		paint(theme,kind,"hovered_selected",selected,accent.darkened(0.35),3)
		paint(theme,kind,"hovered_selected_focus",selected,accent,3)
		var cursor := paint(theme,kind,"cursor",Color.TRANSPARENT,accent,3)
		cursor.draw_center = false
		var unfocused := paint(theme,kind,"cursor_unfocused",Color.TRANSPARENT,edge.lerp(accent,0.4),3)
		unfocused.draw_center = false
		theme.set_color("font_hovered_selected_color",kind,text)
		theme.set_color("font_hovered_color",kind,text)
		theme.set_color("guide_color",kind,edge.lerp(bg,0.35))
	for key in ["title_button_normal","title_button_hover","title_button_pressed"]:
		var header := paint(theme,"Tree",key,raised if key=="title_button_normal" else soft,edge,2)
		header.border_width_bottom = 2
		header.border_color = edge.lerp(accent,0.4) if key=="title_button_normal" else accent
	theme.set_color("title_button_color","Tree",text)
	theme.set_color("font_hovered_dimmed_color","Tree",muted)
	paint(theme,"Tree","hovered_dimmed",bg.lerp(raised,0.4),edge,3)
	paint(theme,"Tree","button_hover",soft,accent,3)
	paint(theme,"Tree","button_pressed",selected,accent,3)
	for kind in ["LineEdit","TextEdit"]:
		paint(theme,kind,"read_only",bg.lerp(raised,0.35),edge,4)
	theme.set_color("font_uneditable_color","LineEdit",muted)
	theme.set_color("font_readonly_color","TextEdit",muted)
	theme.set_color("clear_button_color","LineEdit",muted)
	theme.set_color("clear_button_color_pressed","LineEdit",accent)
	theme.set_color("font_separator_color","PopupMenu",muted)
	theme.set_color("font_accelerator_color","PopupMenu",muted)
	theme.set_color("font_hover_color","PopupMenu",text)
	var separator := StyleBoxLine.new()
	separator.color = edge
	separator.thickness = 1
	for key in ["separator","labeled_separator_left","labeled_separator_right"]:
		theme.set_stylebox(key,"PopupMenu",separator)
	for kind in ["HSlider","VSlider"]:
		paint(theme,kind,"slider",bg,edge,4)
		paint(theme,kind,"grabber_area",accent.darkened(0.22),accent.darkened(0.22),4)
		paint(theme,kind,"grabber_area_highlight",accent,accent,4)
	var tip := paint(theme,"TooltipPanel","panel",raised,edge.lerp(accent,0.50),6)
	tip.content_margin_left = 10
	tip.content_margin_right = 10
	tip.content_margin_top = 6
	tip.content_margin_bottom = 6
	theme.set_color("font_color","TooltipLabel",text)
	NativeIcons.apply(theme,bg,raised,edge,accent,text,muted)
