extends RefCounted
# Original local vector artwork for the existing route headers.
# Fixed resource keys, lazy loading, bounded memory and no gameplay access.
const KEYS=["OVERVIEW","TRAINING","CALENDAR","CAREER","ROSTER","SCENE","CLUBS","MARKET","TOURNAMENTS","PRO_STATS","AWARDS","NEWS","SOCIAL","INBOX","MENU","CS_UPDATES","AIM","CYBERSHOKE","SKIN_MARKET","DARKNET","FACEIT","ACADEMY","SCOUTING","PRO_LIVE"]
const TextureCache=preload("res://scripts/texture_cache.gd")
static var _textures:=TextureCache.new(24,6*1024*1024)

static func clear_cache() -> void:
	_textures.clear()

static func cache_metrics() -> Dictionary:
	return _textures.metrics()

static func available(key: String) -> bool:
	return key in KEYS

static func texture(key: String) -> Texture2D:
	if not available(key): return null
	var cached:=_textures.lookup(key)
	if cached!=null: return cached
	return _textures.store(key,load("res://assets/ui/workspaces/"+key.to_lower()+".svg") as Texture2D)

static func place(parent: Control,key: String,extent: Vector2=Vector2(88,58)) -> TextureRect:
	var art:=TextureRect.new()
	art.name="WorkspaceArt_"+key
	art.texture=texture(key)
	art.custom_minimum_size=extent
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	art.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art
