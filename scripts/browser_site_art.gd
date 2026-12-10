extends RefCounted

# Hand-drawn local site badges; one small cached texture per site.
static var _cache: Dictionary = {}
const COLORS := {"home":"#64d9e3","faceit":"#ff782f","aim":"#ffab69","cybershoke":"#b69aff","cs-updates":"#ffb16d","messages":"#a994f5","mail":"#64d9e3","team":"#ffd073","market":"#51d9a5","skins":"#b9f447","darknet":"#f08db6","scene":"#ffd073","settings":"#a5b8ce"}
const SHAPES := {
	"home":"<path d='M4 13 12 5l8 8v7h-5v-6H9v6H4z'/>",
	"faceit":"<path d='m5 5 15 7-15 7 4-7z' fill='currentColor' stroke='none'/>",
	"aim":"<circle cx='12' cy='12' r='6'/><circle cx='12' cy='12' r='2'/><path d='M12 2v5m0 10v5M2 12h5m10 0h5'/>",
	"cybershoke":"<path d='m13 3-9 11h7l-1 7 10-12h-7z'/>",
	"cs-updates":"<path d='M5 4h11l3 3v13H5zM15 4v5h4M8 12h8m-8 4h8'/>",
	"messages":"<path d='M4 5h16v12h-7l-5 4v-4H4zM8 11h8'/>",
	"mail":"<rect x='3' y='6' width='18' height='13' rx='2'/><path d='m4 8 8 6 8-6'/>",
	"team":"<circle cx='12' cy='7' r='3'/><path d='M6 20v-3q0-5 6-5t6 5v3M5 7a2 2 0 0 0 0 4m14-4a2 2 0 0 1 0 4M2 19v-3q0-3 3-3m17 6v-3q0-3-3-3'/>",
	"market":"<path d='M4 7h15m-4-4 4 4-4 4M20 17H5m4-4-4 4 4 4'/>",
	"skins":"<path d='m12 3 8 4v10l-8 4-8-4V7zM4 7l8 5 8-5m-8 5v9'/>",
	"darknet":"<path d='M12 3 20 7v7l-8 7-8-7V7zM8 10h8m-5 0v5h3'/>",
	"scene":"<path d='M8 4h8v8q0 4-4 4t-4-4zM8 6H4v3q0 4 4 4m8-7h4v3q0 4-4 4m-4 3v4m-4 0h8'/>",
	"settings":"<circle cx='12' cy='12' r='3'/><path d='M10 3h4l1 3 3 1 2-1 2 4-2 2v2l2 2-2 4-3-1-2 1-1 2h-4l-1-2-2-1-3 1-2-4 2-2v-2l-2-2 2-4 2 1 3-1z'/>"}

static func accent(site: String) -> Color:
	return Color(str(COLORS.get(site,"#64d9e3")))

static func icon(site: String) -> Texture2D:
	if not SHAPES.has(site): site="home"
	if _cache.has(site): return _cache[site]
	var hex := accent(site).to_html(false)
	var shape: String = SHAPES[site].replace("currentColor","#"+hex)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24'><rect x='0' y='0' width='24' height='24' rx='6' fill='#%s' fill-opacity='.10'/><g stroke='#%s' stroke-width='1.5' fill='none' stroke-linejoin='round' stroke-linecap='round'>%s</g></svg>" % [hex,hex,shape]
	var image := Image.new()
	if image.load_svg_from_string(svg)!=OK: return null
	var texture := ImageTexture.create_from_image(image)
	_cache[site]=texture
	return texture
