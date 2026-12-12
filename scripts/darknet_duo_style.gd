extends RefCounted
# Small presentation-only components for the anonymous DARKNET workstation.
# No roster access, account changes, timers or game-state mutations.
const TEXT:=Color("#eef0f5")
const MUTED:=Color("#b5b2ca")
const GREEN:=Color("#63e4bf")
const EDGE:=Color("#3c3852")

static func style(bg: Color,stroke: Color,radius: int=10) -> StyleBoxFlat:
	var skin:=StyleBoxFlat.new()
	skin.bg_color=bg
	skin.border_color=stroke
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(radius)
	return skin

static func surface(parent: Control,bg: Color,stroke: Color,radius: int=12,minimum: float=0.0) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.x=minimum
	var skin:=style(bg,stroke,radius)
	skin.content_margin_left=12
	skin.content_margin_right=12
	skin.content_margin_top=12
	skin.content_margin_bottom=12
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	panel.add_child(body)
	return body

static func label(parent: Control,value: String,points: int,ink: Color) -> Label:
	var node:=Label.new()
	node.text=value
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",ink)
	parent.add_child(node)
	return node

static func chip(parent: Control,value: String,ink: Color) -> void:
	var panel:=PanelContainer.new()
	var fill:=Color("#141d25").lerp(ink,0.08)
	var skin:=style(fill,fill.lerp(ink,0.35),8)
	skin.content_margin_left=9
	skin.content_margin_right=9
	skin.content_margin_top=4
	skin.content_margin_bottom=4
	panel.add_theme_stylebox_override("panel",skin)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	label(panel,value,12,ink).mouse_filter=Control.MOUSE_FILTER_IGNORE

static func monogram(parent: Control,value: String,ink: Color,extent: float=44.0) -> void:
	var panel:=PanelContainer.new()
	panel.custom_minimum_size=Vector2(extent,extent)
	panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel",style(Color("#172932").lerp(ink,0.10),ink.darkened(0.35),12))
	parent.add_child(panel)
	var text:=label(panel,value,16,ink)
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

# A deterministic mirrored mosaic from the public anonymous alias only.
# Same alias, same glyph; the current availability never changes its identity.
static func identicon(parent: Control,alias: String) -> void:
	var panel:=PanelContainer.new()
	panel.custom_minimum_size=Vector2(46,46)
	panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var seed_value:=alias.hash()
	var palette: Array[Color]=[GREEN,Color("#8ab9ef"),Color("#c1a8e8"),Color("#eab875"),Color("#86cdd0")]
	var ink:=palette[posmod(seed_value,palette.size())]
	var skin:=style(Color("#14232b"),ink.darkened(0.45),10)
	for side in ["left","right","top","bottom"]: skin.set("content_margin_"+side,8.0)
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var grid:=GridContainer.new()
	grid.columns=5
	grid.add_theme_constant_override("h_separation",2)
	grid.add_theme_constant_override("v_separation",2)
	grid.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(grid)
	for y in range(5):
		for x in range(5):
			var bit:=y*3+mini(x,4-x)
			var cell:=ColorRect.new()
			cell.custom_minimum_size=Vector2(4,4)
			cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			cell.size_flags_vertical=Control.SIZE_EXPAND_FILL
			cell.mouse_filter=Control.MOUSE_FILTER_IGNORE
			cell.color=ink if ((seed_value>>bit)&1)!=0 or (x==2 and y==2) else Color("#1c3038")
			grid.add_child(cell)

static func ratio(parent: Control,done: int,total: int,ink: Color=GREEN) -> void:
	if total<=0: return
	var bar:=ProgressBar.new()
	bar.max_value=total
	bar.value=clampi(done,0,total)
	bar.show_percentage=false
	bar.custom_minimum_size.y=7
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",style(Color("#26333e"),Color("#26333e"),3))
	bar.add_theme_stylebox_override("fill",style(ink,ink,3))
	parent.add_child(bar)

static func metric(parent: Control,title: String,value: String,ink: Color) -> void:
	var body:=surface(parent,Color("#101820"),Color("#293843"),9,112)
	body.add_theme_constant_override("separation",2)
	label(body,title,12,MUTED)
	label(body,value,21,ink)

static func button(node: Button,primary: bool=false,danger: bool=false) -> void:
	var ink:=Color("#e79ca5") if danger else GREEN
	var bg:=Color("#25463b") if primary else Color("#202b36")
	for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		var fill:=bg
		if state=="hover": fill=bg.lightened(0.13)
		elif state in ["pressed","hover_pressed"]: fill=bg.darkened(0.15)
		elif state=="disabled": fill=Color("#151c24")
		var stroke:=ink if state in ["hover","focus"] or primary else EDGE
		if state=="disabled": stroke=EDGE
		var skin:=style(fill,stroke,8)
		skin.content_margin_left=12
		skin.content_margin_right=12
		skin.content_margin_top=8
		skin.content_margin_bottom=8
		if state=="focus":
			skin.draw_center=false
			skin.set_border_width_all(2)
		node.add_theme_stylebox_override(state,skin)
	node.add_theme_color_override("font_color",ink if primary or danger else TEXT)
	node.add_theme_color_override("font_hover_color",TEXT)
	node.add_theme_color_override("font_disabled_color",MUTED)

static func status_text(status: String) -> String:
	return str({"ACTIVE":"В РАБОТЕ","READY":"ЦЕЛЬ ДОСТИГНУТА","BANNED":"БЛОКИРОВКА","EXPIRED":"СРОК ИСТЁК","INELIGIBLE":"НЕДОСТУПЕН","SERVICE_REMOVED":"УСЛУГА НЕДОСТУПНА","MISSING":"АККАУНТ НЕ НАЙДЕН","CANCELLED":"ОТМЕНЁН","COMPLETED":"ВЫПОЛНЕНО"}.get(status,"НЕИЗВЕСТНЫЙ СТАТУС"))
