extends RefCounted
const SurfacePolish = preload("res://scripts/ui_surface_polish.gd")
const EditorialArt = preload("res://scripts/ui_editorial_art.gd")
const WorkspaceArt = preload("res://scripts/ui_workspace_art.gd")

# Original vector artwork, rendered once per category and size. No gameplay or external assets.
const TextureCache=preload("res://scripts/texture_cache.gd")
static var _textures:=TextureCache.new(96,24*1024*1024)

static func cache_metrics() -> Dictionary:
	var result:=_textures.metrics()
	var art:=WorkspaceArt.cache_metrics()
	for key in ["entries","estimated_bytes","limit_bytes","limit_entries"]:
		result[key]=int(result[key])+int(art[key])
	return result

static func clear_cache() -> void:
	_textures.clear()
	WorkspaceArt.clear_cache()

const TINTS := {
	"AIM":"#64d9e3", "UTILITY":"#a994f5", "MOVEMENT":"#51d9a5",
	"GAME SENSE":"#7faaff", "CLUTCH":"#ffb16d", "TEAM PLAY":"#f08db6",
	"PROFILE":"#64d9e3", "CALENDAR":"#7faaff", "CAREER":"#ffd073",
	"ROSTER":"#ffd073", "SCENE":"#ffd073", "CLUBS":"#ffd073",
	"TOURNAMENTS":"#ffd073", "AWARDS":"#ffd073", "INBOX":"#a994f5",
	"NEWS":"#7faaff", "STATS":"#51d9a5", "LADDER":"#51d9a5",
	"MARKET":"#e6c27b", "OVERVIEW":"#64d9e3",
	"FACEIT":"#ff8b52", "FACEIT_SEASON":"#ff8b52", "PRO_STATS":"#51d9a5",
	"SOCIAL":"#a994f5", "LINK":"#a994f5", "LIVE":"#e18486",
	"DARKNET":"#e18486", "CYBERSHOKE":"#a994f5", "SKINS":"#ffb16d",
	"ACADEMY":"#8ce5b0", "SCOUTING":"#91d5ff", "FINANCE":"#e6c27b",
	"TRAINING":"#79bdff", "PRO_LIVE":"#ff9f91", "CS_UPDATES":"#d7dd92", "MENU":"#a8c1de"}

static func tint(kind: String) -> Color:
	return Color(str(TINTS.get(kind, "#64d9e3")))

static func motif(kind: String) -> String:
	return EditorialArt.motif(kind)

static func texture(kind: String, compact: bool = false) -> Texture2D:
	if compact and WorkspaceArt.available(kind):
		var original:=WorkspaceArt.texture(kind)
		if original!=null: return original
	# Unknown page/category names may grow over a long career. Cache by
	# actual artwork identity, not the caller's arbitrary name.
	var hex := tint(kind).to_html(false)
	var key := hex+":"+motif(kind)+("/compact" if compact else "/wide")
	var cached:=_textures.lookup(key)
	if cached!=null: return cached
	var svg := EditorialArt.compact_svg(kind,hex) if compact else EditorialArt.svg(kind,hex)
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	var result := ImageTexture.create_from_image(image)
	return _textures.store(key,result)

static func banner(parent: Control, kind: String, height: float = 86.0) -> TextureRect:
	var art := TextureRect.new()
	art.name = "CustomArtwork"
	art.texture = texture(kind,height<=40.0)
	art.custom_minimum_size.y = height
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if height<=40.0 else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art

static func metric(ui, parent: Control, heading: String, value: String, accent: Color) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#192632").lerp(accent,0.12)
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
	style.bg_color = Color("#1c222c").lerp(tint(kind),0.14)
	style.set_corner_radius_all(1)
	frame.add_theme_stylebox_override("panel",style)
	parent.add_child(frame)
	var art := banner(frame,kind,36)
	art.custom_minimum_size.x = 48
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
