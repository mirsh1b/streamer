extends RefCounted

const INK := Color("#eef4fa")
const MUTED := Color("#a5b8ca")
const SURFACE := Color("#202b38")
const BORDER := Color("#43505d")

static func skin(color: Color, edge: Color, radius: int=7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=color
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		s.set_content_margin(side,8)
	return s

static func flow(parent: Control) -> HFlowContainer:
	var result := HFlowContainer.new()
	result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	result.add_theme_constant_override("h_separation",6)
	result.add_theme_constant_override("v_separation",6)
	parent.add_child(result)
	return result

static func label(parent: Control,value: String,size: int,color: Color,wrap: bool=true) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",size)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

static func tile(parent: Control,caption: String,value: String,tint: Color,width: float=116.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x=width
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style := skin(SURFACE,BORDER.lerp(tint,0.35))
	style.border_width_top=2
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",3)
	panel.add_child(content)
	label(content,caption,13,MUTED)
	label(content,value,23,tint)
	return content

static func meter(parent: Control,value: float,target: float,tint: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage=false
	bar.max_value=maxf(1.0,target)
	bar.value=clampf(value,0.0,bar.max_value)
	bar.custom_minimum_size.y=7
	bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_theme_stylebox_override("background",skin(Color("#141c26"),Color("#141c26"),4))
	bar.add_theme_stylebox_override("fill",skin(tint,tint,4))
	parent.add_child(bar)
	return bar

# Only counts that exist in the source appear; empty samples use a neutral track.
static func segments(parent: Control,parts: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",2)
	row.custom_minimum_size.y=8
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	for part in parts:
		if float(part[0])<=0.0: continue
		var block := ColorRect.new()
		block.color=part[1]
		block.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		block.size_flags_stretch_ratio=float(part[0])
		block.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(block)
	if row.get_child_count()==0:
		var empty := ColorRect.new()
		empty.color=BORDER
		empty.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		empty.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(empty)
	return row
