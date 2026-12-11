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
