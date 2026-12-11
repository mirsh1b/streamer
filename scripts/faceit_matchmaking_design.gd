extends RefCounted
const NeutralPalette = preload("res://scripts/ui_neutral_palette.gd")

# FACEIT matchmaking visual components. All actions and validation stay in
# their existing gameplay controllers; no timers or simulation work here.
const ORANGE:=Color("#ff5500")
const INK:=Color("#f3f3f3")
const MUTED:=Color("#b3b3b3")
static var _shade: GradientTexture2D
static var _invite: Texture2D

static func skin(fill: Color,edge: Color,radius: int=8,pad: int=8,accent: bool=false) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=NeutralPalette.faceit_surface(fill)
	s.border_color=NeutralPalette.faceit_surface(edge)
	s.set_border_width_all(1)
	if accent: s.border_width_top=3
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s

static func surface(body: VBoxContainer,accent: bool=false) -> void:
	var margin:=body.get_parent() as MarginContainer
	if margin==null: return
	var panel:=margin.get_parent() as PanelContainer
	if panel==null: return
	panel.add_theme_stylebox_override("panel",skin(Color("#1e1e1e") if accent else Color("#222222"),Color("#b06743") if accent else Color("#464646"),8,0,accent))
	for side in ["top","bottom","left","right"]: margin.add_theme_constant_override("margin_"+side,11)
	body.add_theme_constant_override("separation",8)

# Match lobby only: smaller vertical margins without reducing text sizes.
static func compact_surface(body: VBoxContainer,accent: bool=false) -> void:
	surface(body,accent)
	var margin:=body.get_parent() as MarginContainer
	if margin==null: return
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,5)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,8)
	body.add_theme_constant_override("separation",4)

static func cta(button: Button,searching: bool) -> void:
	var fill:=Color("#402139") if searching else Color("#f15c20")
	var edge:=Color("#ce6b85") if searching else Color("#ff9a66")
	for state in ["normal","hover","pressed","disabled","focus"]:
		var s:=skin(fill,edge,7,8)
		if state=="hover": s.bg_color=fill.lightened(0.13)
		elif state=="pressed": s.bg_color=fill.darkened(0.16)
		elif state=="disabled":
			s.bg_color=Color("#242424")
			s.border_color=Color("#484848")
		elif state=="focus":
			s.draw_center=false
			s.border_color=Color("#ffca9e")
			s.set_border_width_all(2)
		button.add_theme_stylebox_override(state,s)
	button.add_theme_color_override("font_color",INK)
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	button.add_theme_color_override("font_pressed_color",Color.WHITE)
	button.add_theme_color_override("font_disabled_color",Color("#929292"))

# Search telemetry is presentation only. Values are supplied by the
# controller after each settled world step; no extra matchmaking pass.
static func _search_metric(ui, grid: GridContainer, caption: String, tint: Color, node_name: String) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var surface_style:=skin(Color("#1e1e1e").lerp(tint,0.13),Color("#414141").lerp(tint,0.65),7,9)
	surface_style.border_width_left=3
	card.add_theme_stylebox_override("panel",surface_style)
	grid.add_child(card)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",3)
	card.add_child(body)
	var heading: Label=ui._label(caption,11,tint.lerp(INK,0.25),true)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(heading)
	var value: Label=ui._label("—",23,tint,true)
	value.name=node_name
	value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	body.add_child(value)
	return value

static func search_console(ui, parent: Control, compact: bool=false) -> Dictionary:
	var ru: bool=ui.ui_language=="ru"
	var root := VBoxContainer.new()
	root.name="FaceitSearchConsole"
	root.add_theme_constant_override("separation",3 if compact else 8)
	parent.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var live: Label=ui._label("●  LIVE / "+("МИР АКТИВЕН" if ru else "WORLD ACTIVE"),12,Color("#91e6ad"),true)
	live.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	live.name="FaceitSearchLive"
	header.add_child(live)
	var speed: Label=ui._label("×1",14,ORANGE,true)
	speed.name="FaceitSearchSpeed"
	header.add_child(speed)
	var grid := GridContainer.new()
	grid.columns=4 if compact else 2
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	root.add_child(grid)
	var elapsed := _search_metric(ui,grid,"◷  В ОЧЕРЕДИ, МИН" if ru else "◷  WAIT, MIN",Color("#ffad77"),"FaceitSearchElapsed")
	var radius := _search_metric(ui,grid,"◇  ДИАПАЗОН ELO" if ru else "◇  ELO RANGE",ORANGE,"FaceitSearchRadius")
	var queued := _search_metric(ui,grid,"◉  NPC ИЩУТ" if ru else "◉  NPCS QUEUED",Color("#b9a2ff"),"FaceitSearchQueued")
	var compatible := _search_metric(ui,grid,"✓  ПОДХОДЯТ ПО ELO" if ru else "✓  RATING COMPATIBLE",Color("#79e4b2"),"FaceitSearchCompatible")
	var slots_panel:=PanelContainer.new()
	slots_panel.add_theme_stylebox_override("panel",skin(Color("#242424"),Color("#535353"),7,4 if compact else 8))
	root.add_child(slots_panel)
	var slots_body:=VBoxContainer.new()
	slots_body.add_theme_constant_override("separation",3 if compact else 6)
	slots_panel.add_child(slots_body)
	var slots_header:=HBoxContainer.new()
	slots_body.add_child(slots_header)
	var slots_title: Label=ui._label("ПУЛ СОПЕРНИКОВ" if ru else "CANDIDATE POOL",11,MUTED,true)
	slots_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	slots_header.add_child(slots_title)
	var slots_value: Label=ui._label("—",12,INK,true)
	slots_header.add_child(slots_value)
	var slots_row:=HBoxContainer.new()
	slots_row.add_theme_constant_override("separation",4)
	slots_body.add_child(slots_row)
	var slots: Array[Panel]=[]
	for i in range(9):
		var cell:=Panel.new()
		cell.custom_minimum_size=Vector2(0,12)
		cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slots_row.add_child(cell)
		slots.append(cell)
	var slot_styles: Array[StyleBoxFlat]=[
		skin(Color("#2b2b2b"),Color("#525252"),3,0),
		skin(Color("#206f55"),Color("#79e4b2"),3,0),
		skin(Color("#694723"),Color("#ffb568"),3,0),
		skin(Color("#30234d"),Color("#8663c1"),3,0)]
	var limit: Label=ui._label("ЛИМИТ ОЖИДАНИЯ" if ru else "SEARCH TIME LIMIT",10,MUTED,true)
	root.add_child(limit)
	var bar := ProgressBar.new()
	bar.name="FaceitSearchTimeLimit"
	bar.min_value=0.0
	bar.max_value=60.0
	bar.step=0.0
	bar.show_percentage=false
	bar.custom_minimum_size.y=7
	bar.add_theme_stylebox_override("background",skin(Color("#1d1d1d"),Color("#4c4c4c"),4,0))
	bar.add_theme_stylebox_override("fill",skin(ORANGE,ORANGE,4,0))
	root.add_child(bar)
	var hint: Label=ui._label("",12,MUTED,false)
	hint.name="FaceitSearchHint"
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)
	root.hide()
	return {"root":root,"live":live,"speed":speed,"elapsed":elapsed,"radius":radius,"queued":queued,"compatible":compatible,"bar":bar,"hint":hint,"slots":slots,"slots_value":slots_value,"slot_styles":slot_styles}

static func _caption(label: Label, caption: String) -> void:
	if label.text!=caption: label.text=caption

static func _tint(label: Label, tint: Color) -> void:
	if label.get_theme_color("font_color")!=tint:
		label.add_theme_color_override("font_color",tint)

static func refresh_search_console(controls: Dictionary, data: Dictionary, ru: bool) -> void:
	var root: Control=controls.get("root") as Control
	if not is_instance_valid(root): return
	root.visible=bool(data.get("active",false))
	if not root.visible: return
	var cancelling:=bool(data.get("cancelling",false))
	var waited:=int(data["waited"])
	var limit:=int(data["limit"])
	var radius:=int(data["radius"])
	var queued:=int(data["queued"])
	var needed:=int(data["needed"])
	var compatible:=int(data["compatible"])
	_caption(controls["live"],"●  "+("ОТМЕНА ПОИСКА" if ru else "CANCELLING") if cancelling else "●  LIVE / "+("МИР АКТИВЕН" if ru else "WORLD ACTIVE"))
	_caption(controls["speed"],"×%d"%int(data["speed"]))
	_caption(controls["elapsed"],"%02d / %02d"%[waited,limit])
	_caption(controls["radius"],"±%d"%radius if radius>=0 and radius<999999 else ("ЛЮБОЙ" if ru else "OPEN") if radius>=999999 else "—")
	_caption(controls["queued"],str(queued))
	_caption(controls["compatible"],"%d / %d"%[compatible,needed] if compatible>=0 else "— / %d"%needed)
	var hint: String
	if cancelling:
		hint="Завершаем текущий шаг мира." if ru else "Settling the current world step."
	elif queued<needed:
		hint=("Не хватает минимум %d NPC · проверка прибытий через %d мин." if ru else "At least %d NPCs missing · arrivals checked in %d min.")%[needed-queued,int(data["arrival"])]
	elif compatible<0:
		hint="Проверяем актуальный состав очереди." if ru else "Checking the current queue."
	elif compatible<needed:
		hint="Ждём игроков подходящего рейтинга." if ru else "Waiting for rating-compatible players."
	else:
		hint="Подбор состава и принятие приглашений." if ru else "Assembling teams and checking invitations."
	_caption(controls["hint"],hint)
	var state_ink:=Color("#ffb568") if cancelling or queued<needed or (compatible>=0 and compatible<needed) else Color("#79e4b2") if compatible>=needed else Color("#b3b3b3")
	var compatible_label: Label=controls["compatible"]
	var live_label: Label=controls["live"]
	var hint_label: Label=controls["hint"]
	_tint(compatible_label,state_ink)
	_tint(hint_label,state_ink)
	_tint(live_label,Color("#ffb568") if cancelling else Color("#79e4b2"))
	_caption(controls["slots_value"],("%d / %d" %[mini(compatible,needed),needed]) if compatible>=0 else "— / %d"%needed)
	var slots: Array=controls["slots"]
	var styles: Array=controls["slot_styles"]
	for i in range(slots.size()):
		var cell: Panel=slots[i]
		cell.visible=i<needed
		if not cell.visible: continue
		# This is a count of eligible candidates, never a reserved lobby.
		var state:=3 if compatible<0 else 1 if i<compatible else 2 if queued<needed else 0
		if int(cell.get_meta("pool_state",-1))!=state:
			cell.add_theme_stylebox_override("panel",styles[state])
			cell.set_meta("pool_state",state)
	var bar: ProgressBar=controls["bar"]
	bar.max_value=float(limit)
	if int(bar.get_meta("target",-1))!=waited:
		var old: Tween=bar.get_meta("motion",null) as Tween
		if old!=null and old.is_valid(): old.kill()
		bar.set_meta("target",waited)
		var motion:=bar.create_tween()
		motion.tween_property(bar,"value",float(waited),0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bar.set_meta("motion",motion)

# Full-width portrait; art and border never intercept the profile click.
static func portrait(parent: Control,texture: Texture2D,height: float,action: Callable,own: bool,caption: String) -> Button:
	var button:=Button.new()
	button.name="FaceitPartyPortrait"
	button.custom_minimum_size=Vector2(0,height)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.clip_contents=true
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.tooltip_text=caption
	button.pressed.connect(action)
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	parent.add_child(button)
	_image(button,texture)
	var shade:=_image(button,_gradient())
	shade.stretch_mode=TextureRect.STRETCH_SCALE
	var frame:=Panel.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paint:=func(active: bool):
		var outline:=skin(Color.TRANSPARENT,ORANGE if active or own else Color("#595959"),5,0)
		outline.draw_center=false
		outline.set_border_width_all(2 if active or own else 1)
		frame.add_theme_stylebox_override("panel",outline)
	button.mouse_entered.connect(func(): paint.call(true))
	button.mouse_exited.connect(func(): paint.call(button.has_focus()))
	button.focus_entered.connect(func(): paint.call(true))
	button.focus_exited.connect(func(): paint.call(button.is_hovered()))
	paint.call(false)
	return button

static func invite_icon() -> Texture2D:
	if _invite!=null: return _invite
	var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64"><g fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round"><circle cx="32" cy="32" r="29" stroke-width="1" opacity=".22" stroke-dasharray="3 4"/><circle cx="27" cy="22" r="8" stroke-width="2.2" opacity=".86"/><path d="M12 47v-4c0-7 6-12 15-12 4 0 7 1 10 3" stroke-width="2.2" opacity=".86"/><circle cx="45" cy="42" r="10" stroke-width="1.5" opacity=".6"/><path d="M45 37v10m-5-5h10" stroke-width="2.4"/></g></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)==OK: _invite=ImageTexture.create_from_image(image)
	return _invite

static func _gradient() -> GradientTexture2D:
	if _shade!=null: return _shade
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.38,0.75,1.0])
	gradient.colors=PackedColorArray([Color(0.04,0.06,0.09,0.04),Color(0.04,0.06,0.09,0.08),Color(0.04,0.06,0.09,0.65),Color(0.04,0.06,0.09,0.98)])
	_shade=GradientTexture2D.new()
	_shade.gradient=gradient
	_shade.width=8
	_shade.height=128
	_shade.fill_from=Vector2(0.5,0.0)
	_shade.fill_to=Vector2(0.5,1.0)
	return _shade

static func _image(parent: Control,texture: Texture2D) -> TextureRect:
	var rect:=TextureRect.new()
	rect.texture=texture
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect

static func map_card(parent: Control,map_name: String,texture: Texture2D,action: Callable,ru: bool,compact: bool=false) -> Button:
	var button:=Button.new()
	button.name="FaceitMap_"+map_name
	button.set_meta("map_name",map_name)
	button.custom_minimum_size=Vector2(100,86) if compact else Vector2(105,152)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.toggle_mode=true
	button.clip_contents=true
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.tooltip_text=("Предпочесть карту " if ru else "Prefer map ")+map_name
	button.pressed.connect(action)
	for state in ["normal","hover","pressed","disabled","hover_pressed","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	parent.add_child(button)
	var picture:=_image(button,texture)
	button.set_meta("picture",picture)
	var shade:=_image(button,_gradient())
	shade.stretch_mode=TextureRect.STRETCH_SCALE
	var frame:=Panel.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.set_meta("frame",frame)
	var name_label:=Label.new()
	name_label.text=map_name
	name_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size",15)
	name_label.add_theme_color_override("font_color",INK)
	button.add_child(name_label)
	name_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_label.offset_top=-46
	name_label.offset_bottom=-23
	var tag:=Label.new()
	tag.name="MapPreference"
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tag.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size",13)
	button.add_child(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tag.offset_top=-23
	tag.offset_bottom=-2
	button.set_meta("tag",tag)
	button.set_meta("ru",ru)
	button.mouse_entered.connect(func(): paint_map(button,button.button_pressed))
	button.mouse_exited.connect(func(): paint_map(button,button.button_pressed,false))
	button.focus_entered.connect(func(): paint_map(button,button.button_pressed))
	button.focus_exited.connect(func(): paint_map(button,button.button_pressed))
	paint_map(button,false)
	return button

static func paint_map(button: Button,selected: bool,allow_hover: bool=true) -> void:
	var hover:=allow_hover and button.is_hovered() and not button.disabled
	var emphasis:=selected or hover or button.has_focus()
	var outline:=skin(Color.TRANSPARENT,ORANGE if emphasis else Color("#525252"),4,0)
	outline.draw_center=false
	outline.set_border_width_all(2 if emphasis else 1)
	if selected: outline.border_width_bottom=4
	var frame:=button.get_meta("frame") as Panel
	frame.add_theme_stylebox_override("panel",outline)
	var picture:=button.get_meta("picture") as TextureRect
	picture.modulate=Color(1.0,1.0,1.0,0.72) if button.disabled else Color(1.16,1.16,1.16,1.0) if hover or selected else Color(0.94,0.94,0.94,1.0)
	var tag:=button.get_meta("tag") as Label
	var ru:=bool(button.get_meta("ru",true))
	tag.text=("✓ ВЫБРАНА" if ru else "✓ SELECTED") if selected else ("ВЫБРАТЬ" if ru else "SELECT")
	tag.add_theme_color_override("font_color",Color("#ffb187") if selected else MUTED)
