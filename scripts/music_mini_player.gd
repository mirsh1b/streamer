extends CanvasLayer
# Persistent small player; transparent area never intercepts gameplay input.
var music: Node
var popup: PanelContainer
var toggle: Button
var picker: OptionButton
var volume: HSlider
var playing: Label
var pause: Button
var mode: OptionButton

func setup(service: Node) -> void:
	music=service
	layer=25
	var anchor := Control.new()
	anchor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(anchor)
	toggle=Button.new()
	toggle.name="MiniMusicToggle"
	toggle.text="♫"
	toggle.tooltip_text="Музыка / Music (F8)"
	toggle.custom_minimum_size=Vector2(42,34)
	anchor.add_child(toggle)
	toggle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	toggle.offset_left=-54
	toggle.offset_right=-12
	toggle.offset_top=-46
	toggle.offset_bottom=-12
	toggle.pressed.connect(_flip)
	popup=PanelContainer.new()
	popup.name="MiniMusicPanel"
	anchor.add_child(popup)
	popup.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	popup.offset_left=-318
	popup.offset_right=-12
	popup.offset_top=-252
	popup.offset_bottom=-54
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#151b24")
	style.border_color=Color("#536174")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=10
	style.content_margin_bottom=10
	popup.add_theme_stylebox_override("panel",style)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",7)
	popup.add_child(body)
	var title:=Label.new()
	title.text="♫  NEXT ROUND RADIO"
	title.add_theme_color_override("font_color",Color("#ff793c"))
	body.add_child(title)
	playing=Label.new()
	playing.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	body.add_child(playing)
	picker=OptionButton.new()
	picker.name="MiniMusicTrack"
	picker.clip_text=true
	for track in music.TRACKS: picker.add_item(str(track["title"])+" · "+str(track["bpm"])+" BPM")
	body.add_child(picker)
	picker.item_selected.connect(func(i:int): music.select_track(i))
	var row:=HBoxContainer.new()
	body.add_child(row)
	_button(row,"|◀",func(): music.previous_track())
	pause=_button(row,"Ⅱ",func(): music.set_enabled(not music.enabled))
	_button(row,"▶|",func(): music.next_track())
	mode=OptionButton.new()
	for label in ["→","Shuffle","Repeat"]: mode.add_item(label)
	mode.tooltip_text="Порядок / Shuffle / Repeat"
	row.add_child(mode)
	mode.item_selected.connect(func(i:int): music.set_play_mode(i))
	volume=HSlider.new()
	volume.name="MiniMusicVolume"
	volume.min_value=0
	volume.max_value=100
	volume.step=1
	volume.custom_minimum_size.y=22
	body.add_child(volume)
	volume.value_changed.connect(func(v:float): music.set_music_volume(roundi(v)))
	popup.hide()
	music.changed.connect(refresh)
	refresh()

func _button(parent: Control, caption:String, action:Callable) -> Button:
	var b:=Button.new()
	b.text=caption
	b.custom_minimum_size=Vector2(42,32)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _flip() -> void:
	popup.visible=not popup.visible
	if not popup.visible: toggle.release_focus()

func _unhandled_key_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F8:
		_flip()
		get_viewport().set_input_as_handled()

func refresh() -> void:
	var index:=int(music.track_index)
	picker.select(index)
	playing.text=str(music.TRACKS[index]["title"])+"  ·  "+str(music.TRACKS[index]["genre"])
	if music.render_thread!=null and music.render_index==index and music.enabled:
		playing.text += " · …"
	elif not music.audio_available:
		playing.text += " · !"
	playing.tooltip_text=playing.text
	pause.text="Ⅱ" if music.enabled else "▶"
	mode.select(music.play_mode)
	volume.set_value_no_signal(music.music_volume)
	volume.tooltip_text=str(music.music_volume)+"%"
