extends RefCounted
const SurfacePolish = preload("res://scripts/ui_surface_polish.gd")

# Original vector artwork, rendered once per category. No gameplay or external assets.
static var _textures: Dictionary = {}
const TINTS := {
	"AIM":"#64d9e3", "UTILITY":"#a994f5", "MOVEMENT":"#51d9a5",
	"GAME SENSE":"#7faaff", "CLUTCH":"#ffb16d", "TEAM PLAY":"#f08db6",
	"PROFILE":"#64d9e3", "CALENDAR":"#7faaff", "CAREER":"#ffd073",
	"ROSTER":"#ffd073", "SCENE":"#ffd073", "CLUBS":"#ffd073",
	"TOURNAMENTS":"#ffd073", "AWARDS":"#ffd073", "INBOX":"#a994f5",
	"NEWS":"#7faaff", "STATS":"#51d9a5", "LADDER":"#51d9a5",
	"MARKET":"#ffb16d", "OVERVIEW":"#64d9e3", "TRAINING":"#64d9e3"}

static func tint(kind: String) -> Color:
	return Color(str(TINTS.get(kind, "#64d9e3")))

static func motif(kind: String) -> String:
	match kind:
		"AIM":
			return '<circle cx="320" cy="90" r="58"/><circle cx="320" cy="90" r="36"/><circle cx="320" cy="90" r="13"/><path d="M320 10v40m0 80v40M240 90h40m80 0h40"/><circle cx="320" cy="90" r="3" fill="currentColor"/>'
		"UTILITY":
			return '<path d="M245 28h130v124H245zM270 28v53h62v71M375 65h-43M245 112h25"/><path d="M257 137 Q301 8 358 83" stroke-dasharray="5 7"/><circle cx="358" cy="83" r="18" fill="currentColor" fill-opacity=".15"/><circle cx="358" cy="83" r="9"/><circle cx="257" cy="137" r="4" fill="currentColor"/>'
		"MOVEMENT":
			return '<path d="M232 133l55-80 42 39 61-61M245 148l55-80 42 39 61-61" stroke-opacity=".4"/><path d="M237 132l56-80 44 38 61-60m-29 0h29v29"/><circle cx="293" cy="52" r="7" fill="currentColor"/><circle cx="337" cy="90" r="7" fill="currentColor"/>'
		"GAME SENSE", "NEWS":
			return '<rect x="241" y="27" width="158" height="106" rx="8"/><path d="M241 48h158M255 146h130M320 133v13M260 110l28-28 25 15 37-35 31 16"/><circle cx="350" cy="62" r="5" fill="currentColor"/><path d="M260 58h26m-26 7h15" stroke-opacity=".5"/>'
		"CLUTCH":
			return '<path d="M320 22l56 32v62l-56 32-56-32V54z"/><circle cx="320" cy="85" r="27"/><path d="M320 67v18l13 8M320 46v8m0 62v8M281 85h8m62 0h8M245 56l-13 12 13 12m150 20 13 12-13 12"/>'
		"TEAM PLAY", "ROSTER":
			return '<path d="M320 43l-64 75m64-75 64 75m-64-75v75M256 118h128" stroke-opacity=".5"/><g fill="#10212d"><circle cx="320" cy="43" r="18"/><circle cx="256" cy="118" r="18"/><circle cx="320" cy="118" r="18"/><circle cx="384" cy="118" r="18"/></g><path d="M310 43h20m-10-10v20M246 118h20m54-10v20m54-10v20"/>'
		"PROFILE":
			return '<path d="M320 18l65 37v70l-65 37-65-37V55z"/><circle cx="320" cy="70" r="24"/><path d="M280 127c0-38 80-38 80 0M236 48v-15h19m131 0h19v15m0 83v15h-19m-131 0h-19v-15"/>'
		"CALENDAR":
			return '<rect x="246" y="35" width="148" height="114" rx="10"/><path d="M246 65h148m-111-44v28m74-28v28M283 65v84m37-84v84m37-84v84M246 93h148m-148 28h148"/><rect x="323" y="96" width="31" height="22" rx="3" fill="currentColor" fill-opacity=".6"/>'
		"CAREER", "SCENE", "CLUBS", "TOURNAMENTS", "AWARDS":
			return '<path d="M286 27h68v48c0 25-15 38-34 38s-34-13-34-38zM286 40h-27v16q0 35 33 35m62-51h27v16q0 35-33 35M320 113v25m-35 10h70m-60-10h50"/><path d="M320 44l6 13 14 2-10 10 3 14-13-7-13 7 3-14-10-10 14-2z" fill="currentColor" fill-opacity=".25"/>'
		"INBOX", "SOCIAL":
			return '<rect x="240" y="45" width="160" height="103" rx="10"/><path d="M243 48l77 60 77-60M243 143l55-50m99 50-55-50"/><circle cx="391" cy="40" r="13" fill="currentColor"/>'
		"MARKET":
			return '<path d="M320 22l70 37v68l-70 31-70-31V59zM250 59l70 36 70-36m-70 36v63M285 41l70 37"/><path d="M345 109l23-11v17l-23 11z" fill="currentColor" fill-opacity=".25"/>'
		"STATS", "LADDER":
			return '<path d="M245 25v124h153M263 124l30-31 31 8 57-58m-22 0h22v22"/><g fill="currentColor" fill-opacity=".2"><rect x="265" y="111" width="22" height="38"/><rect x="305" y="91" width="22" height="58"/><rect x="345" y="65" width="22" height="84"/></g>'
		_:
			return '<path d="M320 22l63 36v64l-63 36-63-36V58zM320 45l42 24v42l-42 24-42-24V69zM320 66v48m-24-24h48"/>'

static func texture(kind: String) -> Texture2D:
	if _textures.has(kind): return _textures[kind]
	var hex := tint(kind).to_html(false)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="480" height="180" viewBox="0 0 480 180"><defs><linearGradient id="g"><stop stop-color="#101b2a"/><stop offset="1" stop-color="#%s" stop-opacity=".24"/></linearGradient><pattern id="grid" width="24" height="24" patternUnits="userSpaceOnUse"><path d="M24 0H0V24" fill="none" stroke="#%s" stroke-opacity=".12"/></pattern></defs><rect width="480" height="180" rx="10" fill="#0c1420"/><rect width="480" height="180" rx="10" fill="url(#g)"/><rect x="190" width="290" height="180" fill="url(#grid)"/><path d="M0 166h173l18-18h46M0 14h72l10 10h104M190 0l-37 180m51-180-37 180" fill="none" stroke="#%s" stroke-opacity=".35"/><g color="#%s" stroke="#%s" fill="none" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % [hex,hex,hex,hex,hex,motif(kind)]
	# Explicit color rather than SVG currentColor for consistent ThorVG rendering.
	svg = svg.replace("currentColor", "#"+hex)
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	var result := ImageTexture.create_from_image(image)
	_textures[kind] = result
	return result

static func banner(parent: Control, kind: String, height: float = 86.0) -> TextureRect:
	var art := TextureRect.new()
	art.name = "CustomArtwork"
	art.texture = texture(kind)
	art.custom_minimum_size.y = height
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art

static func metric(ui, parent: Control, heading: String, value: String, accent: Color) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#263646")
	style.border_color = Color("#35495c").lerp(accent,0.35)
	style.set_border_width_all(0)
	style.border_width_bottom = 1
	style.border_width_left = 3
	style.set_corner_radius_all(6)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	frame.add_theme_stylebox_override("panel",SurfacePolish.metric(style,accent))
	parent.add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",2)
	frame.add_child(body)
	var label: Label = ui._label(heading,11,Color("#a5b8ce"),false)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(label)
	var number: Label = ui._label(value,20,accent,true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	number.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if value.length()>14 else TextServer.AUTOWRAP_OFF
	body.add_child(number)

static func drill_header(ui, parent: Control, title: String, kind: String) -> void:
	var frame := PanelContainer.new()
	frame.clip_contents = true
	frame.custom_minimum_size.y = 44
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#2a3746")
	style.set_corner_radius_all(1)
	frame.add_theme_stylebox_override("panel",style)
	parent.add_child(frame)
	var art := banner(frame,kind,36)
	art.custom_minimum_size.x = 96
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_horizontal = Control.SIZE_SHRINK_END
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,8)
	frame.add_child(margin)
	var row := HBoxContainer.new()
	margin.add_child(row)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_stretch_ratio = 3.0
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(details)
	var tag: Label = ui._label(("ФОКУС / %02d" if ui.ui_language=="ru" else "FOCUS / %02d") % (["AIM","UTILITY","MOVEMENT","GAME SENSE","CLUTCH","TEAM PLAY"].find(kind)+1),11,Color("#a4b1bf"),false)
	details.add_child(tag)
	var heading: Label = ui._label(title,17,Color("#eef5ff"),true)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(heading)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.size_flags_stretch_ratio = 0.9
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(space)
	for item in [margin,row,details]: item.mouse_filter = Control.MOUSE_FILTER_IGNORE
