extends RefCounted

# Original vector art; deterministic across saves and page rebuilds.
const MAPS := ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
const SKINS := ["#f0c4a0", "#d9a77f", "#ba825b", "#9a6447", "#754b39", "#e7b99b"]
const HAIR := ["#25252b", "#55392a", "#8d603b", "#171b23", "#b58b55", "#50383b"]
const COLORS := ["#4cc5dd", "#bde94b", "#f09354", "#a68df7", "#e86c88", "#70b4f1", "#66d0a6"]
const TEAM_COLORS := {"POL":"#79d9ee","LBC":"#f2bb57","NTH":"#b3c9ff","VNT":"#a68cff","CDF":"#80dbe3","ZHR":"#fc7859","NVP":"#c4f447","AUR":"#f595db","VRX":"#e4b66e","MIX":"#a3b4ce"}
static var _cache: Dictionary = {}
static var _order: Array[String] = []

static func _rng(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	return rng

static func _texture(key: String, source: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var image := Image.new()
	if image.load_svg_from_string(source) != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	_order.append(key)
	if _order.size() > 160:
		_cache.erase(_order.pop_front())
	return texture

static func avatar(id: String) -> Texture2D:
	var key := "avatar:" + id
	if _cache.has(key):
		return _cache[key]
	var rng := _rng(id)
	var skin: String = SKINS[rng.randi_range(0, SKINS.size() - 1)]
	var hair: String = HAIR[rng.randi_range(0, HAIR.size() - 1)]
	var accent: String = COLORS[rng.randi_range(0, COLORS.size() - 1)]
	var shape := rng.randi_range(0, 3)
	var beard := rng.randi_range(0, 3)
	var eyes := rng.randi_range(0, 3)
	var jaw := rng.randi_range(31, 37)
	var nose := rng.randi_range(60, 67)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
	svg += '<rect width="128" height="128" rx="14" fill="#192434"/><path d="M0 94L91 0H128V29L28 128H0Z" fill="%s" opacity=".17"/><circle cx="64" cy="59" r="48" fill="none" stroke="%s" stroke-width="1.5" opacity=".45"/>' % [accent, accent]
	svg += '<path d="M14 128V111Q16 101 48 94L51 84H77L80 94Q112 101 114 111V128Z" fill="#252f43"/><path d="M45 95L64 110L83 95L76 85H52Z" fill="%s"/><path d="M24 128L36 103L49 100L64 112L79 100L92 103L104 128" fill="none" stroke="%s" stroke-width="4"/><path d="M54 109L64 116L74 109" stroke="#0e1624" stroke-width="3" fill="none"/>' % [skin, accent]
	# Broad jaw and short male hairstyles, with varied eyebrows, stubble and headsets.
	svg += '<ellipse cx="35" cy="65" rx="6" ry="10" fill="%s"/><ellipse cx="93" cy="65" rx="6" ry="10" fill="%s"/><path d="M35 44Q35 19 64 19Q93 19 93 44L91 72Q88 83 %d 91Q64 103 %d 91Q40 83 37 72Z" fill="%s"/>' % [skin, skin, 128-jaw, jaw, skin]
	var styles := [
		"M34 53L32 36Q34 17 58 16Q85 12 95 35L94 55L85 42L47 39L39 55Z",
		"M34 55L32 35Q40 13 65 15L88 20L98 34L93 55L86 37L74 32L50 43L40 41Z",
		"M34 56L33 32Q39 20 57 19L80 17L94 28L96 55L87 41L41 40Z",
		"M34 53L32 34L40 24L52 20L63 12L75 20L88 22L96 36L92 54L85 42L43 41Z"
	]
	svg += '<path d="%s" fill="%s"/>' % [styles[shape], hair]
	svg += '<path d="M43 54L56 %dM72 %dL85 54" stroke="%s" stroke-width="3.5" stroke-linecap="round"/><ellipse cx="50" cy="61" rx="3" ry="2.3" fill="#20232c"/><ellipse cx="78" cy="61" rx="3" ry="2.3" fill="#20232c"/><path d="M64 60L%d 73L67 75" stroke="#56392d" opacity=".40" stroke-width="2" fill="none"/>' % [52+eyes,52+eyes,hair,nose]
	if beard == 1 or beard == 2:
		svg += '<path d="M39 73Q44 79 53 81L64 78L75 81Q84 79 89 73L87 85L76 92L64 97L52 92L41 85Z" fill="%s" opacity="%s"/>' % [hair, ".68" if beard == 1 else ".35"]
	if beard == 3:
		svg += '<path d="M54 78L64 76L74 78L72 81H56Z" fill="%s" opacity=".8"/>' % hair
	svg += '<path d="M57 83Q64 85 71 83" fill="none" stroke="#5d3b35" stroke-width="2" stroke-linecap="round"/>'
	if rng.randf() < 0.45:
		svg += '<path d="M30 62V43Q30 18 64 18Q98 18 98 43V62" stroke="#101822" stroke-width="7" fill="none"/><rect x="25" y="52" width="12" height="24" rx="5" fill="#101822"/><rect x="91" y="52" width="12" height="24" rx="5" fill="#101822"/><path d="M97 72Q96 88 77 88" stroke="%s" stroke-width="3" fill="none"/>' % accent
	elif rng.randf() < 0.28:
		svg += '<rect x="40" y="55" width="20" height="13" rx="4" stroke="#20252c" stroke-width="2" fill="none"/><rect x="68" y="55" width="20" height="13" rx="4" stroke="#20252c" stroke-width="2" fill="none"/><path d="M60 59H68" stroke="#20252c" stroke-width="2"/>'
	svg += '</svg>'
	return _texture(key, svg)

static func logo(tag: String) -> Texture2D:
	var key := "logo:" + tag
	if _cache.has(key):
		return _cache[key]
	var rng := _rng(tag)
	var color: String = TEAM_COLORS.get(tag, COLORS[rng.randi_range(0, COLORS.size() - 1)])
	var shapes := {
		"POL":"M18 45L40 17L62 45L49 42L40 58L31 42Z",
		"LBC":"M16 27H30V53H60V65H16Z M37 20H61V44H37Z",
		"NTH":"M40 11L48 31L69 40L48 49L40 70L32 49L11 40L32 31Z",
		"VNT":"M13 21H29L40 48L51 21H67L40 67Z",
		"CDF":"M40 13L47 31L65 24L55 40L65 56L47 49L40 67L33 49L15 56L25 40L15 24L33 31Z",
		"ZHR":"M17 20H65L36 48H62L62 60H14L44 32H17Z",
		"NVP":"M14 64V16H27L53 45V16H66V64H53L27 35V64Z",
		"AUR":"M12 61L40 13L68 61H54L40 36L26 61Z M33 54H47L40 66Z",
		"VRX":"M13 17L40 43L67 17V34L49 52L67 69H49L40 60L31 69H13L31 52L13 34Z"
	}
	var shape: String = shapes.get(tag, "M15 22H30L40 39L50 22H65L48 52V67H32V52Z" if rng.randf() < 0.5 else "M13 39L40 13L67 39L40 67Z M28 39L40 51L52 39L40 27Z")
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 80 80"><path d="M40 3L73 15V49Q73 64 40 77Q7 64 7 49V15Z" fill="#111a28" stroke="%s" stroke-width="2"/><path d="%s" fill="%s" fill-rule="evenodd"/><path d="M15 17L40 8L65 17" stroke="#edf4ff" opacity=".38" fill="none"/></svg>' % [color,shape,color]
	return _texture(key, svg)

static func map_art(map_name: String) -> Texture2D:
	var key := "map:" + map_name
	if _cache.has(key):
		return _cache[key]
	var colors := {"MIRAGE":["#be986c","#6d4c37","#e8c69a"],"INFERNO":["#bc7051","#633e39","#f3bb7e"],"ANCIENT":["#6d9d77","#2d554a","#b9bf95"],"NUKE":["#7796ac","#334d64","#c4d6db"],"ANUBIS":["#c8a05d","#7c593d","#f0ce84"]}
	var c: Array = colors.get(map_name, colors["MIRAGE"])
	var scene := ""
	match map_name:
		"MIRAGE":
			scene = '<path d="M0 118V65H35V40H75V62H125V27H183V63H215V118Z" fill="%s"/><path d="M124 118V80Q154 39 184 80V118" fill="#28303b"/><path d="M29 65H81M117 64H192" stroke="%s" stroke-width="5"/><path d="M25 118V86H54V118M74 118V79H96V118" fill="#36303a"/>' % [c[0],c[2]]
		"INFERNO":
			scene = '<path d="M0 118V41L52 17L102 41V118Z M126 118V52L171 29L215 52V118Z" fill="%s"/><path d="M0 44L52 17L102 44M126 54L171 29L215 54" stroke="%s" stroke-width="8" fill="none"/><path d="M42 118V83Q54 66 66 83V118M150 118V77H174V118" fill="#3b2e31"/>' % [c[0],c[2]]
		"ANCIENT":
			scene = '<path d="M0 118V82L33 51H81L98 32H159L188 74L215 84V118Z" fill="%s"/><path d="M94 118V75H149V118M103 75V55H140V75M115 55V40H128V55" fill="%s"/><path d="M18 82H86M157 85H199M101 76H147" stroke="#263c36" stroke-width="5"/><path d="M0 65L21 23L32 66M183 70L204 19L215 68" fill="#35694f"/>' % [c[0],c[2]]
		"NUKE":
			scene = '<path d="M0 118V59H55V42H151V73H215V118Z" fill="%s"/><path d="M76 118V62H130V118M15 83H42V101H15Z" fill="#293d4d"/><path d="M146 118V28H161V118M172 118V16H187V118" fill="%s"/><path d="M55 42H151M0 60H55" stroke="#d7a454" stroke-width="4"/>' % [c[0],c[2]]
		"ANUBIS":
			scene = '<path d="M0 118V57H45V27H78V118M125 118V27H158V57H215V118" fill="%s"/><path d="M72 48H132L142 58H62Z" fill="%s"/><path d="M85 118V69H97V118M109 118V69H121V118" fill="%s"/><path d="M0 110L215 110V118H0Z" fill="#348c9a"/>' % [c[0],c[2],c[2]]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="240" height="132" viewBox="0 0 215 118"><rect width="215" height="118" fill="%s"/><circle cx="164" cy="25" r="18" fill="%s" opacity=".6"/>%s<path d="M0 107H215V118H0Z" fill="#101821" opacity=".35"/><path d="M6 6H209V112H6Z" fill="none" stroke="#ffffff" opacity=".19"/></svg>' % [c[1],c[2],scene]
	return _texture(key, svg)

static func view(texture: Texture2D, dimensions: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.custom_minimum_size = dimensions
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
