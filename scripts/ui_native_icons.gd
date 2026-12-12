extends RefCounted

# Small hand-drawn vector glyphs, cached by palette. Keep the native Godot
# dimensions so replacing artwork never changes the minimum control sizes.
const TextureCache=preload("res://scripts/texture_cache.gd")
static var _cache:=TextureCache.new(160,2*1024*1024)

static func cache_metrics() -> Dictionary:
	return _cache.metrics()

static func clear_cache() -> void:
	_cache.clear()


static func _texture(width: int, height: int, paths: String) -> Texture2D:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 %d %d'>%s</svg>" % [width,height,width,height,paths]
	var cached:=_cache.lookup(svg)
	if cached!=null: return cached
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK: return null
	return _cache.store(svg,ImageTexture.create_from_image(image))

static func _hex(color: Color) -> String:
	return "#"+color.to_html(false)

static func _box(on: bool, disabled: bool, radio: bool, bg: Color, raised: Color, edge: Color, accent: Color, ink: Color, muted: Color) -> Texture2D:
	var fill := (raised.lerp(accent,0.18) if disabled else accent) if on else bg
	var border := edge if disabled else (accent if on else edge.lerp(muted,0.55))
	var mark := muted if disabled else ink
	var paths := "<circle cx='8' cy='8' r='6.5' fill='%s' stroke='%s'/>" % [_hex(fill),_hex(border)] if radio else "<rect x='1.5' y='1.5' width='13' height='13' rx='3' fill='%s' stroke='%s'/>" % [_hex(fill),_hex(border)]
	if on:
		paths += "<circle cx='8' cy='8' r='3' fill='%s'/>" % _hex(mark) if radio else "<path d='M4.1 8.2 6.7 10.8 12 5.3' fill='none' stroke='%s' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/>" % _hex(mark)
	return _texture(16,16,paths)

static func _toggle(on: bool, disabled: bool, mirrored: bool, bg: Color, raised: Color, edge: Color, accent: Color, ink: Color, muted: Color) -> Texture2D:
	var fill := (raised.lerp(accent,0.18) if disabled else accent) if on else bg
	var border := edge if disabled else (accent if on else edge.lerp(muted,0.55))
	var thumb := muted.darkened(0.25) if disabled else (ink if on else muted)
	var x := 24 if on != mirrored else 8
	var paths := "<rect x='1' y='1' width='30' height='14' rx='7' fill='%s' stroke='%s'/><circle cx='%d' cy='8' r='5' fill='%s'/>" % [_hex(fill),_hex(border),x,_hex(thumb)]
	return _texture(32,16,paths)

static func _chevron(width: int, height: int, direction: String, tint: Color) -> Texture2D:
	var points: String = {"left":"10 4 6 8 10 12","right":"6 4 10 8 6 12","down":"4 6 8 10 12 6","up":"4 10 8 6 12 10"}.get(direction,"4 6 8 10 12 6")
	var paths := "<g transform='translate(%.3f %.3f) scale(%.3f)'><polyline points='%s' fill='none' stroke='%s' stroke-width='1.7' stroke-linecap='round' stroke-linejoin='round'/></g>" % [float(width)/2.0-float(mini(width,height))/2.0,float(height)/2.0-float(mini(width,height))/2.0,float(mini(width,height))/16.0,points,_hex(tint)]
	return _texture(width,height,paths)

static func apply(theme: Theme, bg: Color, raised: Color, edge: Color, accent: Color, text: Color, muted: Color) -> void:
	var ink := Color("#10151d") if accent.get_luminance()>0.34 else Color.WHITE
	for on in [false,true]:
		for disabled in [false,true]:
			var key := ("checked" if on else "unchecked")+("_disabled" if disabled else "")
			var check := _box(on,disabled,false,bg,raised,edge,accent,ink,muted)
			var radio := _box(on,disabled,true,bg,raised,edge,accent,ink,muted)
			for kind in ["CheckBox","PopupMenu","Tree"]:
				theme.set_icon(key,kind,check)
			for kind in ["CheckBox","PopupMenu"]:
				theme.set_icon("radio_"+key,kind,radio)
			for mirrored in [false,true]:
				theme.set_icon(key+("_mirrored" if mirrored else ""),"CheckButton",_toggle(on,disabled,mirrored,bg,raised,edge,accent,ink,muted))
	for key in ["checkbox_checked_color","checkbox_unchecked_color"]: theme.set_color(key,"CheckBox",Color.WHITE)
	for key in ["button_checked_color","button_unchecked_color"]: theme.set_color(key,"CheckButton",Color.WHITE)
	theme.set_icon("arrow","OptionButton",_chevron(12,12,"down",text))
	theme.set_icon("select_arrow","Tree",_chevron(12,12,"down",text))
	for kind in ["TabBar","TabContainer"]:
		for pair in [["increment","right"],["decrement","left"]]:
			theme.set_icon(pair[0],kind,_chevron(16,16,pair[1],muted))
			theme.set_icon(pair[0]+"_highlight",kind,_chevron(16,16,pair[1],accent))
	for direction in ["up","down"]:
		for state in ["","_hover","_pressed","_disabled"]:
			var key: String = direction+state
			var tint := muted.darkened(0.35) if state=="_disabled" else (accent if state in ["_hover","_pressed"] else text)
			theme.set_icon(key,"SpinBox",_chevron(16,8,direction,tint))
			theme.set_color(direction+state+"_icon_modulate","SpinBox",Color.WHITE)
