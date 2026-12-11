extends RefCounted
const NeutralPalette = preload("res://scripts/ui_neutral_palette.gd")

# Presentation only: colours encode team identity, not skill or win probability.
const HOME := Color("#ffab70")
const AWAY := Color("#85b9f1")
const INK := Color("#edf3fc")
const MUTED := Color("#a6b1c1")
const WIN := Color("#84dca9")

static func team_tint(side: int) -> Color:
	return HOME if side==0 else AWAY

static func skin(fill: Color,tint: Color,padding: int=0,accented: bool=false) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=NeutralPalette.surface(fill)
	s.border_color=NeutralPalette.surface(s.bg_color.lerp(tint,0.42 if accented else 0.19))
	s.set_border_width_all(1)
	if accented: s.border_width_left=3
	s.set_corner_radius_all(7)
	s.set_content_margin_all(padding)
	return s

static func round_tint(entry: Dictionary,resolved: bool) -> Color:
	if resolved and entry.get("winner")=="YOU": return HOME
	if resolved and entry.get("winner")=="OPPONENT": return AWAY
	return MUTED

static func round_skin(entry: Dictionary,resolved: bool) -> StyleBoxFlat:
	var tint:=round_tint(entry,resolved)
	var s:=skin(Color("#202833").lerp(tint,0.17 if resolved else 0.025),tint,0)
	if resolved and entry.get("winner") in ["YOU","OPPONENT"]:
		s.border_width_bottom=3
		s.border_color=tint
	return s

static func _label(parent: Control,caption: String,px: int,tint: Color) -> Label:
	var l:=Label.new()
	l.text=caption
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static func economy(parent: Control,ru: bool) -> Dictionary:
	var row:=HBoxContainer.new()
	row.name="MatchroomEconomyCards"
	row.add_theme_constant_override("separation",7)
	parent.add_child(row)
	var tiles: Array=[]
	for side in range(2):
		var tint:=team_tint(side)
		var panel:=PanelContainer.new()
		panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel",skin(Color("#18212c"),tint,5,true))
		row.add_child(panel)
		var body:=VBoxContainer.new()
		body.add_theme_constant_override("separation",2)
		panel.add_child(body)
		var top:=HBoxContainer.new()
		body.add_child(top)
		var name:=_label(top,("БАНК КОМАНДЫ" if ru else "TEAM BANK") if side==0 else ("БАНК СОПЕРНИКА" if ru else "OPPONENT BANK"),11,tint)
		name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var cash:=_label(top,"—",16,INK)
		cash.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
		var bottom:=HBoxContainer.new()
		bottom.add_theme_constant_override("separation",4)
		body.add_child(bottom)
		var plan:=_label(bottom,"—",11,MUTED)
		plan.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var slots: Array=[]
		for i in range(5):
			var block:=ColorRect.new()
			block.custom_minimum_size=Vector2(7,7)
			block.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			block.mouse_filter=Control.MOUSE_FILTER_IGNORE
			bottom.add_child(block)
			slots.append(block)
		var ready:=_label(bottom,"—",11,tint)
		ready.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
		tiles.append({"cash":cash,"plan":plan,"ready":ready,"slots":slots,"panel":panel})
	return {"root":row,"tiles":tiles,"ru":ru}

static func update_economy(view: Dictionary,ours: Dictionary,theirs: Dictionary,plans: Array) -> void:
	var root: HBoxContainer=view["root"]
	root.visible=not ours.is_empty() and not theirs.is_empty()
	if not root.visible: return
	for side in range(2):
		var data: Dictionary=ours if side==0 else theirs
		var tile: Dictionary=view["tiles"][side]
		var tint:=team_tint(side)
		var ready:=clampi(int(data.get("ready",0)),0,5)
		tile["cash"].text="$%d"%int(data.get("cash",0))
		tile["plan"].text=str(plans[side])+(" · "+("СБРОС" if view["ru"] else "RESET") if bool(data.get("reset",false)) else "")
		tile["ready"].text=("%d/5 винт." if view["ru"] else "%d/5 rifle")%ready
		for i in range(5): tile["slots"][i].color=tint if i<ready else Color("#384353")
		tile["panel"].tooltip_text=("Банк команды · План закупки · Готовы купить винтовку: %d из 5" if view["ru"] else "Team bank · Buy plan · Rifle-ready: %d of 5")%ready
		tile["panel"].mouse_filter=Control.MOUSE_FILTER_PASS
