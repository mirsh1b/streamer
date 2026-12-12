extends RefCounted
const Rules = preload("res://scripts/faceit_rules.gd")
# Official FACEIT CS2 boundaries stay in Rules. Extended ranks are display-only.
const EXTENDED_MAX := [2150,2385,2620,2855,3000,3235,3470,3705,3940,4175]
const MIN_DISPLAY_SIZE := 31.0
const COMPACT_MATCH_SIZE := 22.0
const ASSET_SIZE := 144
const PROFILE_SIZE := 36.0
const MARKET_SIZE := 38.0
const DM_SIZE := 24
static var _icons: Dictionary = {}
const DIGITS := ["abcdef","bc","abged","abgcd","fgbc","afgcd","afgecd","abc","abcdefg","abfgcd"]

static func level(elo: int) -> int:
	if elo<=2000: return Rules.level(elo)
	for i in range(EXTENDED_MAX.size()):
		if elo<=EXTENDED_MAX[i]: return i+10
	return 20

static func texture(elo: int) -> Texture2D:
	var n := level(elo)
	if _icons.has(n):
		return _icons[n] as Texture2D
	var path := "res://assets/faceit/levels/%d.svg" % n
	var icon: Texture2D
	if ResourceLoader.exists(path,"Texture2D"):
		icon = ResourceLoader.load(path,"Texture2D") as Texture2D
	if icon==null and FileAccess.file_exists(path):
		var raw := Image.new()
		if raw.load_svg_from_string(FileAccess.get_file_as_string(path))==OK and not raw.is_empty():
			icon=ImageTexture.create_from_image(raw)
	if icon==null:
		icon=_fallback(n)
	# Cache a single high-resolution texture per rank with mipmaps for small UI sizes.
	var pixels := icon.get_image()
	if pixels!=null and not pixels.is_empty():
		if pixels.is_compressed(): pixels.decompress()
		if not pixels.is_compressed():
			if pixels.get_width()!=ASSET_SIZE or pixels.get_height()!=ASSET_SIZE:
				pixels.resize(ASSET_SIZE,ASSET_SIZE,Image.INTERPOLATE_LANCZOS)
			if not pixels.has_mipmaps(): pixels.generate_mipmaps()
			icon = ImageTexture.create_from_image(pixels)
	_icons[n]=icon
	return icon

static func _fallback(n: int) -> Texture2D:
	# Keep a legible numeric level even if optional artwork is missing.
	var image := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var ink := Color("#ff4655") if n>=10 else Color("#f0ba52") if n>=4 else Color("#69d788")
	for y in range(32):
		for x in range(32):
			var distance := Vector2(x-15.5,y-15.5).length()
			if distance<=15.0:
				image.set_pixel(x,y,ink if distance>=13.0 else Color("#202126"))
	var segments := {"a":Rect2i(1,0,6,2),"b":Rect2i(6,1,2,6),"c":Rect2i(6,7,2,6),"d":Rect2i(1,12,6,2),"e":Rect2i(0,7,2,6),"f":Rect2i(0,1,2,6),"g":Rect2i(1,6,6,2)}
	var digits := str(n)
	var offset := 12 if digits.length()==1 else 7
	for i in range(digits.length()):
		var mask: String = DIGITS[int(digits.substr(i,1))]
		for segment in mask:
			var rect: Rect2i = segments[segment]
			rect.position+=Vector2i(offset+i*10,9)
			image.fill_rect(rect,ink)
	return ImageTexture.create_from_image(image)

static func description(elo: int,ru: bool,rank: int=0) -> String:
	var n := level(elo)
	var text := ("Уровень %d · %d ELO" if ru else "Level %d · %d ELO")%[n,elo]
	if n>10: text+=("\nРасширенный уровень · официальный FACEIT 10" if ru else "\nExtended level · official FACEIT 10")
	if elo>2000 and rank>0 and rank<=1000:
		text+="\nChallenger · #%d"%rank
	return text

static func snapshot(lobby: Dictionary,id: String) -> Dictionary:
	for key in ["ours","theirs"]:
		for p in lobby.get(key,[]):
			if p is Dictionary and str(p.get("id",""))==id: return p
	return {}

static func refresh_rating(badge: TextureRect, elo: int) -> void:
	if badge.get_meta("elo",null) == elo: return
	badge.texture = texture(elo)
	badge.tooltip_text = description(elo,true)
	badge.set_meta("elo",elo)
	badge.set_meta("level",level(elo))

static func make(elo: int,ru: bool,size: float=20.0,rank: int=0,min_display_size: float=MIN_DISPLAY_SIZE) -> TextureRect:
	var badge := TextureRect.new()
	badge.name="FaceitLevelBadge"
	badge.texture=texture(elo)
	badge.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var display_size := maxf(size,min_display_size)
	badge.custom_minimum_size=Vector2(display_size,display_size)
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	badge.mouse_filter=Control.MOUSE_FILTER_PASS
	badge.tooltip_text=description(elo,ru,rank)
	badge.set_meta("elo",elo)
	badge.set_meta("level",level(elo))
	return badge

# Keep original column width, click target, avatar and canonical player button.
static func attach(parent: Control,child: Control,elo: int,ru: bool,width: float,size: float=20.0,rank: int=0,min_display_size: float=MIN_DISPLAY_SIZE) -> void:
	if elo<100:
		parent.add_child(child)
		return
	var row := HBoxContainer.new()
	row.name="FaceitLevelName"
	row.add_theme_constant_override("separation",3)
	row.custom_minimum_size.x=width
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	row.add_child(make(elo,ru,size,rank,min_display_size))
	child.custom_minimum_size.x=maxf(0.0,width-maxf(size,min_display_size)-3.0)
	child.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(child)
