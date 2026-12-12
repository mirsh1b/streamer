extends RefCounted
const ClubBadge = preload("res://scripts/professional_club_badge.gd")
# In-client FACEIT account preview. Presentation only: does not pause the match,
# reveal hidden LINK identities, modify account state or stage a save.
const Levels = preload("res://scripts/faceit_level_badge.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const BG := Color("#101010")
const SURFACE := Color("#171717")
const EDGE := Color("#303030")
const ORANGE := Color("#ff5500")
const TEXT := Color("#f5f5f5")
const MUTED := Color("#a3a3a3")
const GREEN := Color("#65d69a")
const RED := Color("#ff767c")

static func skin(fill: Color,edge: Color,radius: int=4,padding: int=0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color=fill
	st.border_color=edge
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.set_content_margin_all(padding)
	return st

static func label(value: String,points: int,color: Color=TEXT,strong: bool=false) -> Label:
	var l := Label.new()
	l.text=value
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",color)
	l.add_theme_constant_override("outline_size",0)
	if strong:
		var font := FontVariation.new()
		font.base_font=l.get_theme_font("font")
		font.variation_embolden=0.4
		l.add_theme_font_override("font",font)
	return l

static func button(value: String,action: Callable,primary: bool=false) -> Button:
	var b := Button.new()
	b.text=value
	b.tooltip_text=value
	b.custom_minimum_size.y=40
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",14)
	var fill := ORANGE if primary else Color("#202020")
	var edge := ORANGE if primary else Color("#414141")
	b.add_theme_stylebox_override("normal",skin(fill,edge,4,9))
	b.add_theme_stylebox_override("hover",skin(fill.lightened(0.13),ORANGE,4,9))
	b.add_theme_stylebox_override("pressed",skin(fill.darkened(0.16),ORANGE,4,9))
	var focus := skin(Color.TRANSPARENT,Color("#ffb18a"),4,9)
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focus)
	for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		b.add_theme_color_override(key,Color("#111111") if primary else TEXT)
	b.pressed.connect(action)
	return b

static func metric(parent: Control,caption: String,value: String,tint: Color=TEXT) -> void:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var st := skin(SURFACE,EDGE,3,12)
	st.border_width_top=2
	st.border_color=Color("#3c3c3c") if tint==TEXT else tint.darkened(0.38)
	tile.add_theme_stylebox_override("panel",st)
	parent.add_child(tile)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",4)
	tile.add_child(column)
	column.add_child(label(caption,12,MUTED,true))
	column.add_child(label(value,28,tint,true))

static func level_progress(parent: Control,elo: int,ru: bool) -> void:
	var n := Levels.level(elo)
	var limits: Array=Rules.LEVEL_MAX+Levels.EXTENDED_MAX
	if n<=0 or n>limits.size(): return
	var lo := int(limits[n-2])+1 if n>1 else 0
	var hi := int(limits[n-1])+1
	var max_level := n>=20 or hi<=lo
	var line := HBoxContainer.new()
	parent.add_child(line)
	var left := label(("УРОВЕНЬ %d" if ru else "LEVEL %d")%n,12,MUTED,true)
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(left)
	line.add_child(label(("МАКС. УРОВЕНЬ" if ru else "MAX LEVEL") if max_level else (("%d ELO до ур. %d" if ru else "%d ELO to level %d")%[maxi(0,hi-elo),n+1]),12,ORANGE,true))
	var progress := ProgressBar.new()
	progress.custom_minimum_size.y=5
	progress.show_percentage=false
	progress.max_value=1.0
	progress.value=1.0 if max_level else clampf(float(elo-lo)/float(maxi(1,hi-lo)),0.0,1.0)
	progress.add_theme_stylebox_override("background",skin(Color("#303030"),Color("#303030"),2))
	progress.add_theme_stylebox_override("fill",skin(ORANGE,ORANGE,2))
	parent.add_child(progress)

static func open(ui,id: String,person: Dictionary,stats: Dictionary,avatar_texture: Texture2D,identity_detail: String,can_open: bool) -> void:
	var ru: bool=ui.ui_language=="ru"
	var elo := int(person.get("elo",0))
	var viewport_size: Vector2=ui.get_viewport_rect().size
	var target := Vector2i(maxi(1,mini(680,int(viewport_size.x)-32)),maxi(1,mini(650,int(viewport_size.y)-32)))
	var dialog := Window.new()
	dialog.name="QuickPlayerProfile"
	dialog.title="FACEIT · "+str(person.get("name",id))
	dialog.visible=false
	dialog.transient=true
	dialog.exclusive=true
	dialog.unresizable=true
	dialog.borderless=true
	# Explicitly remove the embedded editor/OS-style title border as well.
	var theme := Theme.new()
	theme.set_stylebox("embedded_border","Window",StyleBoxEmpty.new())
	theme.set_stylebox("embedded_unfocused_border","Window",StyleBoxEmpty.new())
	dialog.theme=theme
	ui.add_child(dialog)
	var close := func():
		if is_instance_valid(dialog):
			dialog.hide()
			dialog.queue_free()
	dialog.close_requested.connect(close)
	dialog.window_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_cancel"):
			dialog.set_input_as_handled()
			close.call()
	)
	var shell := PanelContainer.new()
	shell.name="FaceitPreviewSurface"
	dialog.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel",skin(BG,Color("#393939"),0))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation",0)
	shell.add_child(outer)
	var strip := ColorRect.new()
	strip.custom_minimum_size.y=4
	strip.color=ORANGE
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	outer.add_child(strip)
	var title_bar := PanelContainer.new()
	title_bar.add_theme_stylebox_override("panel",skin(Color("#191919"),Color("#191919"),0,12))
	outer.add_child(title_bar)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation",12)
	title_bar.add_child(bar)
	var wordmark := label("FACEIT",23,ORANGE,true)
	wordmark.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	bar.add_child(wordmark)
	var eyebrow := label("ПРОФИЛЬ ИГРОКА" if ru else "PLAYER PROFILE",12,MUTED,true)
	eyebrow.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	eyebrow.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	eyebrow.clip_text=true
	bar.add_child(eyebrow)
	var x := button("×",close)
	x.name="QuickProfileClose"
	x.tooltip_text="Закрыть · Esc" if ru else "Close · Esc"
	x.custom_minimum_size=Vector2(42,38)
	x.add_theme_font_size_override("font_size",24)
	bar.add_child(x)
	var scroll := ScrollContainer.new()
	scroll.name="QuickProfileScroll"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for side in ["top","bottom","left","right"]: margin.add_theme_constant_override("margin_"+side,16)
	scroll.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",14)
	margin.add_child(body)
	var hero := PanelContainer.new()
	var hero_skin := skin(Color("#1a1a1a"),Color("#3a3a3a"),4,14)
	hero_skin.border_width_left=3
	hero_skin.border_color=ORANGE
	hero.add_theme_stylebox_override("panel",hero_skin)
	body.add_child(hero)
	var hero_column := VBoxContainer.new()
	hero_column.add_theme_constant_override("separation",12)
	hero.add_child(hero_column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation",14)
	hero_column.add_child(head)
	var avatar := TextureRect.new()
	avatar.texture=avatar_texture
	var avatar_size := 90.0 if target.x>=460 else 62.0
	avatar.custom_minimum_size=Vector2(avatar_size,avatar_size)
	avatar.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	head.add_child(avatar)
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation",5)
	head.add_child(info)
	var nick := label(str(person.get("name",id)),30,TEXT,true)
	nick.clip_text=true
	nick.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(nick)
	ClubBadge.attach_current(ui,nick,id,false,ClubBadge.PROFILE_SIZE)
	var rank := HBoxContainer.new()
	rank.add_theme_constant_override("separation",9)
	info.add_child(rank)
	rank.add_child(Levels.make(elo,ru,44.0))
	rank.add_child(label(str(elo),34,TEXT,true))
	var elo_caption := label("ELO",15,ORANGE,true)
	elo_caption.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	rank.add_child(elo_caption)
	var matches := label(("%d матчей FACEIT" if ru else "%d FACEIT matches")%int(person.get("matches",0)),13,MUTED)
	matches.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	info.add_child(matches)
	if not identity_detail.is_empty():
		var extra := label(identity_detail,13,MUTED)
		extra.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		info.add_child(extra)
	level_progress(hero_column,elo,ru)
	var count := int(stats.get("count",0))
	var summary := HBoxContainer.new()
	body.add_child(summary)
	var section := label("СТАТИСТИКА" if ru else "STATISTICS",16,TEXT,true)
	section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	summary.add_child(section)
	summary.add_child(label(("%d / 20 матчей" if ru else "%d / 20 matches")%count,12,MUTED))
	var grid := GridContainer.new()
	grid.columns=3 if target.x>=510 else 2
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	body.add_child(grid)
	metric(grid,"K/D","%.2f"%float(stats["kd"]) if bool(stats.get("kd_available",false)) else "—")
	metric(grid,"AVG KILLS","%.1f"%float(stats["avg_kills"]) if count>0 else "—")
	metric(grid,"WIN RATE","%.0f%%"%float(stats["winrate"]) if count>0 else "—",MUTED if count==0 else (GREEN if float(stats["winrate"])>=50.0 else RED))
	metric(grid,"ADR","%.1f"%float(stats["adr"]) if float(stats["adr"])>=0 else "—")
	metric(grid,"K/R","%.2f"%float(stats["kr"]) if bool(stats.get("kr_available",false)) else "—")
	metric(grid,"RATING","%.2f"%float(stats["rating"]) if float(stats["rating"])>=0 else "—",ORANGE if float(stats["rating"])>=0 else MUTED)
	var history: Array=person.get("history",[]) if person.get("history",[]) is Array else []
	var recent: Array[bool]=[]
	for i in range(maxi(0,history.size()-10),history.size()):
		var entry: Variant=history[i]
		if entry is Dictionary and entry.has("won"): recent.append(bool(entry["won"]))
	var form_head := HBoxContainer.new()
	body.add_child(form_head)
	var form_title := label("ПОСЛЕДНИЕ 10 МАТЧЕЙ" if ru else "LAST 10 MATCHES",14,TEXT,true)
	form_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	form_head.add_child(form_title)
	if not recent.is_empty(): form_head.add_child(label("%dW  /  %dL"%[recent.count(true),recent.count(false)],12,MUTED))
	var form := HBoxContainer.new()
	form.add_theme_constant_override("separation",4)
	body.add_child(form)
	for won in recent:
		var chip := PanelContainer.new()
		chip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size.y=32
		chip.add_theme_stylebox_override("panel",skin(Color("#143222") if won else Color("#351b1d"),Color("#2b6943") if won else Color("#71383b"),3,3))
		var mark := label("W" if won else "L",14,GREEN if won else RED,true)
		mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		chip.add_child(mark)
		form.add_child(chip)
	if recent.is_empty(): form.add_child(label("Нет сыгранных матчей" if ru else "No recorded matches",13,MUTED))
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel",skin(Color("#191919"),Color("#292929"),0,12))
	outer.add_child(footer)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	footer.add_child(actions)
	var close_button := button("Закрыть" if ru else "Close",close)
	close_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.add_child(close_button)
	if can_open:
		var full := button("Открыть профиль  →" if ru else "Open profile  →",func():
			close.call()
			ui._open_profile(id,"FACEIT")
		,true)
		full.name="QuickProfileFull"
		full.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		actions.add_child(full)
	dialog.popup_centered(target)
	close_button.grab_focus.call_deferred()
