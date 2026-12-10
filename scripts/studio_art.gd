extends RefCounted

# Hand-drawn local vector art. Only a fixed set of textures is cached.
const TINT := {
	"CUP": "#eec674", "MEDAL": "#70d9de", "HALL": "#b59bf5",
	"CLUB": "#eec674", "LINK": "#b59bf5", "HQ": "#70d9de",
	"LFG": "#f39b93", "DARK": "#fa6779", "LIVE": "#ff904f"
}
const SHAPE := {
	"CUP": '<path d="M113 30h62v37q0 34-31 34t-31-34z M113 38H92v17q0 28 24 28m59-45h21v17q0 28-24 28M144 101v23m-26 8h52m-43-8h34"/><path d="m144 43 7 15 16 2-12 11 3 16-14-8-14 8 3-16-12-11 16-2z" fill="#HEX" fill-opacity=".26"/>',
	"MEDAL": '<path d="M116 24h21l7 22 7-22h21l-18 42h-20z"/><circle cx="144" cy="93" r="32"/><circle cx="144" cy="93" r="24" stroke-opacity=".5"/><path d="m144 77 5 10 11 2-8 8 2 11-10-6-10 6 2-11-8-8 11-2z" fill="#HEX" fill-opacity=".3"/>',
	"HALL": '<path d="M96 124h96M104 116V59l40-29 40 29v57M116 116V65l28-20 28 20v51M135 116V94q9-14 18 0v22"/><path d="M144 57l5 10 11 1-8 8 2 11-10-6-10 6 2-11-8-8 11-1z" fill="#HEX" fill-opacity=".28"/>',
	"CLUB": '<path d="M144 23l52 24v39q0 29-52 51-52-22-52-51V47z"/><path d="M144 39l37 17v29q0 20-37 37-37-17-37-37V56z" stroke-opacity=".5"/><path d="m119 84 15-15 10 10 10-10 15 15-25 22z" fill="#HEX" fill-opacity=".22"/>',
	"LINK": '<path d="m134 84 20-20m-30 30-7 7a21 21 0 0 1-30-30l25-25a21 21 0 0 1 30 0m22 14 7-7a21 21 0 0 1 30 30l-25 25a21 21 0 0 1-30 0"/><circle cx="90" cy="40" r="5" fill="#HEX"/><circle cx="198" cy="120" r="5" fill="#HEX"/>',
	"HQ": '<path d="m144 41-47 55m47-55 47 55M97 96h94" stroke-opacity=".55"/><g fill="#10212d"><circle cx="144" cy="41" r="19"/><circle cx="97" cy="96" r="19"/><circle cx="144" cy="119" r="14"/><circle cx="191" cy="96" r="19"/></g><path d="M136 41h16m-8-8v16M89 96h16m39 16v14m40-30h14"/>',
	"LFG": '<circle cx="133" cy="69" r="36"/><circle cx="133" cy="69" r="23" stroke-opacity=".45"/><path d="m158 96 35 35M133 53v32m-16-16h32"/><path d="M94 26h-13v13m100-13h13v13M81 105v13h13"/>',
	"DARK": '<path d="M144 23l52 29v53l-52 29-52-29V52zM92 52l52 29 52-29m-52 29v53"/><path d="M116 48l28-15 28 15-28 15z" fill="#HEX" fill-opacity=".22"/><path d="M106 78v17m76-17v17M120 111l12 7m24 0 12-7"/>',
	"LIVE": '<rect x="100" y="46" width="88" height="68" rx="8"/><path d="m133 63 26 17-26 17z" fill="#HEX" fill-opacity=".4"/><path d="M90 35q-30 45 0 90m108-90q30 45 0 90M79 24q-43 56 0 112m130-112q43 56 0 112" stroke-opacity=".55"/>'
}
static var _cache: Dictionary = {}

static func texture(key: String) -> Texture2D:
	if not SHAPE.has(key): key="CLUB"
	if _cache.has(key): return _cache[key]
	var hex: String=TINT[key]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="288" height="156" viewBox="0 0 288 156"><rect width="288" height="156" rx="10" fill="#101722"/><path d="M0 156 78 0h28L28 156zm206 0L284 0h4v52l-52 104z" fill="#HEX" fill-opacity=".05"/><g stroke="#HEX" fill="none" stroke-width="1" stroke-opacity=".14"><path d="M16 40h48m-48 12h26m188 61h42m-24 12h24M16 20h256v116H16z"/><circle cx="144" cy="78" r="68"/><circle cx="144" cy="78" r="58" stroke-dasharray="2 7"/></g><g stroke="#HEX" fill="none" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % SHAPE[key]
	var image := Image.new()
	if image.load_svg_from_string(svg.replace("#HEX",hex))!=OK: return null
	var result := ImageTexture.create_from_image(image)
	_cache[key]=result
	return result

static func art(parent: Control, key: String, extent: Vector2 = Vector2(108,58)) -> TextureRect:
	var picture := TextureRect.new()
	picture.name="StudioArt_"+key
	picture.texture=texture(key)
	picture.custom_minimum_size=extent
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	parent.add_child(picture)
	return picture

static func surface(tint: Color, fill: Color, strong: bool = false) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color=fill
	skin.border_color=Color("#3b4858").lerp(tint,0.15)
	skin.set_border_width_all(1)
	skin.border_width_left=3 if strong else 1
	skin.set_corner_radius_all(2)
	skin.content_margin_left=8
	skin.content_margin_right=8
	skin.content_margin_top=4
	skin.content_margin_bottom=4
	return skin

static func feature(ui, parent: Control, key: String, title: String, subtitle: String, compact: bool=false) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.name="StudioFeature_"+key
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel",surface(Color(str(TINT[key])),Color("#2a3746"),true))
	parent.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	frame.add_child(row)
	art(row,key,Vector2(60,33) if compact else Vector2(82,45))
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	copy.alignment=BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation",3)
	row.add_child(copy)
	var heading: Label=ui._label(title,18 if not compact else 16,Color("#e9edf2"),true)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(heading)
	var note: Label=ui._label(subtitle,12,Color("#a5b8ce"),false)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(note)
	return copy
