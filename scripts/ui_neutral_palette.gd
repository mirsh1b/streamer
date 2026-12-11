extends RefCounted
# Presentation only. Dark neutral UI surfaces become navy; never recolor
# light text, rarity/rank accents, warm brand colors or translucent overlays.
static func surface(value: Color) -> Color:
	if value.a<0.95: return value
	var high := maxf(value.r,maxf(value.g,value.b))
	var low := minf(value.r,minf(value.g,value.b))
	if high>0.38 or high-low>0.028: return value
	var navy := Color("#090e17").lerp(Color("#304b68"),clampf(high/0.38,0.0,1.0))
	navy.a=value.a
	return navy

# Recolor only explicit flat UI surfaces. Do not mutate shared engine styles.
static func recolored(source: StyleBoxFlat) -> StyleBoxFlat:
	var fill := surface(source.bg_color)
	var edge := surface(source.border_color)
	if fill==source.bg_color and edge==source.border_color: return source
	var copy := source.duplicate() as StyleBoxFlat
	copy.bg_color=fill
	copy.border_color=edge
	return copy

# Applied only at theme construction, never as a per-frame tree walk.
static func finish_theme(theme: Theme) -> void:
	for kind in theme.get_type_list():
		for key in theme.get_stylebox_list(kind):
			var source := theme.get_stylebox(key,kind) as StyleBoxFlat
			if source==null: continue
			var copy := recolored(source)
			if copy!=source: theme.set_stylebox(key,kind,copy)
