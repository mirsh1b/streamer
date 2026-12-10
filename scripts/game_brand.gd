extends RefCounted
## The approved artwork is shared by every game-owned brand surface.
## Never use it for an NPC avatar, team logo, or FACEIT platform badge.
const FULL: Texture2D = preload("res://assets/brand/ftl-brand.webp")
const COMPACT: Texture2D = preload("res://assets/brand/ftl-brand-compact.webp")

static func view(bounds: Vector2, full: bool = false, node_name: String = "GameBrand") -> TextureRect:
	var image := TextureRect.new()
	image.name = node_name
	image.texture = FULL if full else COMPACT
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = bounds
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.tooltip_text = "From FACEIT to Legend"
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return image
