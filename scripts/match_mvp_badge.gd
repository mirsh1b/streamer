extends RefCounted

# Presentation only: never change recorded ratings or infer awards from sort order.
const RatingPanel = preload("res://scripts/rating_performance_ui.gd")
const GOLD := Color("#ffd477")
const SILVER := Color("#9fc9ec")
static var _font: SystemFont

# The moving highlight is clipped to its own little surface. No shader,
# timer, perpetual _process or animated minimum-size changes.
class Foil extends Control:
	var ink: Color=Color.WHITE
	var strength: float=0.16
	var phase: float=-0.3:
		set(value):
			phase=value
			queue_redraw()
	func _draw() -> void:
		if size.x<=0.0 or size.y<=0.0: return
		var center:=phase*size.x
		var radius:=maxf(5.0,size.x*0.19)
		for i in range(-5,6):
			var x:=center+float(i)*radius/5.0
			var start:=clampf(x,0.0,size.x)
			var stop:=clampf(x+radius/5.0,0.0,size.x)
			if stop<=start: continue
			var tint:=ink
			tint.a=strength*(1.0-absf(float(i))/6.0)
			draw_rect(Rect2(start,0.0,stop-start,size.y),tint)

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
	badge.custom_minimum_size=Vector2(66 if prime else 94,22)
	badge.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var skin := StyleBoxFlat.new()
	skin.bg_color=Color("#352618") if prime else Color("#202e3a")
	skin.shadow_color=Color(1.0,0.64,0.20,0.18) if prime else Color.TRANSPARENT
	skin.shadow_size=3 if prime else 0
	skin.shadow_offset=Vector2.ZERO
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
	var foil := Foil.new()
	foil.ink=ink
	foil.strength=0.22 if prime else 0.09
	foil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	foil.clip_contents=true
	badge.add_child(foil)
	var title := Label.new()
	title.text="★ MVP" if prime else "✦ TEAM MVP"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size",12 if prime else 11)
	title.add_theme_color_override("font_color",Color.WHITE)
	title.modulate=ink
	if _font==null:
		_font=SystemFont.new()
		_font.font_names=PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
		_font.font_weight=800
	title.add_theme_font_override("font",_font)
	badge.add_child(title)
	badge.tooltip_text=description(award,ru)
	# Brief metallic sweep on reveal; animate draw-only properties to avoid
	# invalidating the theme/layout each frame. Restart only on actual reveal.
	var light := Color("#fff2c4") if prime else Color("#d0e3f5")
	var duration := 1.05 if prime else 1.65
	var animate:=func():
		if not badge.is_visible_in_tree(): return
		var previous: Variant=badge.get_meta("award_tween") if badge.has_meta("award_tween") else null
		if previous is Tween and previous.is_valid(): previous.kill()
		foil.phase=-0.3
		title.modulate=ink
		var pulse:=badge.create_tween().set_loops(3 if prime else 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		badge.set_meta("award_tween",pulse)
		pulse.tween_property(foil,"phase",1.3,duration)
		pulse.parallel().tween_property(title,"modulate",light,duration*0.5)
		pulse.parallel().tween_property(title,"modulate",ink,duration*0.5).set_delay(duration*0.5)
		pulse.tween_interval(0.7 if prime else 1.0)
		pulse.tween_callback(func(): foil.phase=-0.3)
	badge.visibility_changed.connect(func():
		if badge.is_visible_in_tree(): animate.call()
		else:
			var previous: Variant=badge.get_meta("award_tween") if badge.has_meta("award_tween") else null
			if previous is Tween and previous.is_valid(): previous.kill()
			foil.phase=-0.3
			title.modulate=ink)
	animate.call()
	return badge

static func attach_to_button(button: Button, award: String, ru: bool) -> void:
	if award.is_empty(): return
	var badge := make(button,award,ru)
	var width := badge.get_combined_minimum_size().x
	var height := badge.get_combined_minimum_size().y
	# A second line retains the full nickname column width even in the
	# ten-column compact scoreboard. The entire cell stays clickable.
	button.custom_minimum_size.y=maxf(button.custom_minimum_size.y,height+25.0)
	for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		var original := button.get_theme_stylebox(state)
		var style := original.duplicate() as StyleBox
		style.content_margin_bottom=maxf(style.get_content_margin(SIDE_BOTTOM),height+4.0)
		button.add_theme_stylebox_override(state,style)
	badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	badge.offset_left=7.0
	badge.offset_right=7.0+width
	badge.offset_top=-height-3.0
	badge.offset_bottom=-3.0
	button.tooltip_text+=" · "+description(award,ru)
	button.set_meta("match_award",award)
