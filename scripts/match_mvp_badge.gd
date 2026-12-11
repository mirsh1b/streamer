extends RefCounted

# Presentation only: never change recorded ratings or infer awards from sort order.
const RatingPanel = preload("res://scripts/rating_performance_ui.gd")
const GOLD := Color("#ffd477")
const SILVER := Color("#9fc9ec")
static var _font: SystemFont

static func team_mvp(team: Array, match_mvp: String) -> String:
	# The overall MVP represents their own side; award the other side separately.
	if match_mvp.is_empty() or team.size()!=5: return ""
	var seen := {}
	for p in team:
		if not p is Dictionary: return ""
		var id := str(p.get("id",""))
		if id.is_empty() or seen.has(id) or id==match_mvp: return ""
		seen[id]=true
	var best := RatingPanel.best_recorded({"scoreboard":team})
	return str(best.get("id",""))

static func kind(id: String, match_mvp: String, team_best: String) -> String:
	if id.is_empty(): return ""
	if id==match_mvp: return "MVP"
	if id==team_best: return "TEAM MVP"
	return ""

static func description(award: String, ru: bool) -> String:
	if award=="MVP":
		return "Лучший игрок матча · по сохранённому Rating" if ru else "Match MVP · recorded Rating"
	return "Лучший игрок своей команды · по сохранённому Rating" if ru else "Team MVP · recorded Rating"

static func make(parent: Control, award: String, ru: bool) -> PanelContainer:
	var prime := award=="MVP"
	var ink := GOLD if prime else SILVER
	var badge := PanelContainer.new()
	badge.name="MatchMVPBadge" if prime else "TeamMVPBadge"
	badge.set_meta("award",award)
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size=Vector2(66 if prime else 100,23)
	badge.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var skin := StyleBoxFlat.new()
	skin.bg_color=Color("#49321b") if prime else Color("#22313f")
	skin.border_color=ink.darkened(0.18 if prime else 0.34)
	skin.set_border_width_all(1)
	skin.border_width_left=3 if prime else 2
	skin.set_corner_radius_all(5)
	skin.content_margin_left=6
	skin.content_margin_right=6
	skin.content_margin_top=2
	skin.content_margin_bottom=2
	badge.add_theme_stylebox_override("panel",skin)
	parent.add_child(badge)
	var title := Label.new()
	title.text="★ MVP" if prime else "✦ TEAM MVP"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size",12 if prime else 11)
	title.add_theme_color_override("font_color",ink)
	if _font==null:
		_font=SystemFont.new()
		_font.font_names=PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
		_font.font_weight=800
	title.add_theme_font_override("font",_font)
	badge.add_child(title)
	badge.tooltip_text=description(award,ru)
	# Four gentle cycles, then a static badge. Bound to the control lifecycle.
	var light := Color("#fff1c1") if prime else Color("#c7def2")
	var bright_border := Color("#ffe4a0") if prime else Color("#9ab8d2")
	var base_border := skin.border_color
	var duration := 0.95 if prime else 1.65
	var pulse := badge.create_tween().set_loops(4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_method(func(color: Color): title.add_theme_color_override("font_color",color),ink,light,duration)
	pulse.parallel().tween_property(skin,"border_color",bright_border,duration)
	pulse.tween_method(func(color: Color): title.add_theme_color_override("font_color",color),light,ink,duration)
	pulse.parallel().tween_property(skin,"border_color",base_border,duration)
	return badge

static func attach_to_button(button: Button, award: String, ru: bool) -> void:
	if award.is_empty(): return
	var badge := make(button,award,ru)
	var width := badge.get_combined_minimum_size().x
	for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		var original := button.get_theme_stylebox(state)
		var style := original.duplicate() as StyleBox
		style.content_margin_right=maxf(style.get_content_margin(SIDE_RIGHT),width+12.0)
		button.add_theme_stylebox_override(state,style)
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	badge.offset_left=-width-5.0
	badge.offset_right=-5.0
	badge.offset_top=-11.5
	badge.offset_bottom=11.5
	button.tooltip_text+=" · "+description(award,ru)
	button.set_meta("match_award",award)
