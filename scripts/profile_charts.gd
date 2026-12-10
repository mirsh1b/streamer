extends Control

# Small profile-only charts. No textures, fabricated samples or per-frame animation.
const INK := Color("#dbe6f2")
const MUTED := Color("#8593a6")
const GRID := Color("#344253")
const CYAN := Color("#44d4de")
const LIME := Color("#b9f447")
var mode := "RADAR"
var values: Array[float] = []
var captions := PackedStringArray()
var gauge_color := LIME

func configure(kind: String, data: Array, names: PackedStringArray = PackedStringArray(), tint: Color = LIME) -> void:
	mode = kind
	values.clear()
	for value in data:
		values.append(float(value))
	captions = names
	gauge_color = tint
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 174 if mode == "RADAR" else (104 if mode == "TREND" else 102))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	queue_redraw()

func _ready() -> void:
	resized.connect(queue_redraw)

func _center_text(value: String, point: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, point - Vector2(width * 0.5, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	if mode == "RADAR":
		_radar()
	elif mode == "TREND":
		_trend()
	elif mode == "RATING_TREND":
		_rating_trend()
	else:
		_gauge()

func _radar() -> void:
	if values.size() != 5:
		return
	var center := Vector2(size.x * 0.5, size.y * 0.50)
	var radius := maxf(10.0, minf(size.x * 0.30, size.y * 0.34))
	var axes := PackedVector2Array()
	for i in range(5):
		var angle := -PI * 0.5 + TAU * float(i) / 5.0
		axes.append(Vector2(cos(angle), sin(angle)))
	for level in [0.25, 0.5, 0.75, 1.0]:
		var ring := PackedVector2Array()
		for axis in axes:
			ring.append(center + axis * radius * float(level))
		ring.append(ring[0])
		draw_polyline(ring, GRID, 1.0, true)
	var polygon := PackedVector2Array()
	for i in range(5):
		draw_line(center, center + axes[i] * radius, GRID, 1.0, true)
		polygon.append(center + axes[i] * radius * clampf(values[i] / 100.0, 0.0, 1.0))
		var label := captions[i] if i < captions.size() else ""
		_center_text(label, center + axes[i] * (radius + 18.0) + Vector2(0, 4), 10, MUTED)
	# Zero-valued or collinear samples cannot form a triangulable area.
	var area := 0.0
	for i in range(polygon.size()):
		area += polygon[i].cross(polygon[(i+1)%polygon.size()])
	if absf(area) > 0.01:
		draw_colored_polygon(polygon, Color(CYAN, 0.18))
	polygon.append(polygon[0])
	draw_polyline(polygon, CYAN, 2.0, true)
	for i in range(5):
		draw_circle(polygon[i], 3.2, CYAN, true, -1.0, true)

func _gauge() -> void:
	var value := clampf(values[0] if not values.is_empty() else 0.0, 0.0, 100.0)
	var center := Vector2(size.x * 0.5, 40.0)
	var radius := maxf(5.0, minf(34.0, (size.x - 12.0) * 0.5))
	var thickness := minf(5.0, radius * 0.2)
	var start := PI * 0.70
	var sweep := PI * 1.60
	var track := Color("#35414e")
	# Fine inner scale and rounded progress arc; the arc always encodes the real value.
	draw_arc(center,maxf(1.0,radius-thickness-3.0),start,start+sweep,64,Color("#35414e"),1.0,true)
	draw_arc(center,radius,start,start+sweep,80,track,thickness,true)
	for angle in [start,start+sweep]:
		draw_circle(center+Vector2.from_angle(angle)*radius,thickness*0.5,track,true,-1.0,true)
	if value>0.0:
		var end := start+sweep*value/100.0
		draw_arc(center,radius,start,end,80,gauge_color,thickness,true)
		for angle in [start,end]:
			draw_circle(center+Vector2.from_angle(angle)*radius,thickness*0.5,gauge_color,true,-1.0,true)
	var font := ThemeDB.fallback_font
	var number := str(roundi(value))
	var font_size := clampi(roundi(radius*0.82),9,26)
	while font_size>8 and font.get_string_size("100",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>(radius-thickness-3.0)*2.0:
		font_size-=1
	var baseline := center.y+font.get_ascent(font_size)*0.35
	_center_text(number,Vector2(center.x,baseline),font_size,INK)
	_center_text("%",Vector2(center.x,center.y+19.0),9,Color("#9aa9bb"))
	var caption := captions[0] if not captions.is_empty() else ""
	var caption_size := 11
	while caption_size>8 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size).x>size.x-4.0:
		caption_size-=1
	_center_text(caption,Vector2(center.x,91.0),caption_size,Color("#aebdcb"))

func _trend() -> void:
	if values.is_empty():
		_center_text(captions[0] if not captions.is_empty() else "NO DATA", size * 0.5, 10, MUTED)
		return
	var left := 34.0
	var right := maxf(left + 1.0, size.x - 12.0)
	var top := 10.0
	var bottom := maxf(top + 1.0, size.y - 20.0)
	var high := 2.0
	for value in values:
		high = maxf(high, ceilf(value * 2.0) / 2.0)
	for i in range(3):
		var y := lerpf(bottom, top, float(i) / 2.0)
		draw_line(Vector2(left, y), Vector2(right, y), GRID, 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(0, y + 4), "%.1f" % (high * float(i) / 2.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
	var points := PackedVector2Array()
	for i in range(values.size()):
		var x := lerpf(left, right, float(i) / maxf(1.0, values.size() - 1))
		if values.size() == 1:
			x = (left + right) * 0.5
		points.append(Vector2(x, lerpf(bottom, top, clampf(values[i] / high, 0.0, 1.0))))
	if points.size() > 1:
		var area := points.duplicate()
		area.append(Vector2(points[-1].x, bottom))
		area.append(Vector2(points[0].x, bottom))
		var extent := 0.0
		for point in points:
			extent = maxf(extent,bottom-point.y)
		if extent > 0.01:
			draw_colored_polygon(area, Color(CYAN, 0.12))
		draw_polyline(points, CYAN, 2.0, true)
	for point in points:
		draw_circle(point, 2.3, CYAN, true, -1.0, true)
	_center_text(captions[1] if captions.size() > 1 else "RECENT MATCHES", Vector2((left + right) * 0.5, size.y - 3), 10, MUTED)

# Rating-only chart uses an explicit labelled local scale; other modes are unchanged.
func _rating_trend() -> void:
	if values.is_empty():
		_center_text(captions[0] if not captions.is_empty() else "NO DATA",size*0.5,12,MUTED)
		return
	var left:=44.0
	var right:=maxf(left+1.0,size.x-13.0)
	var top:=10.0
	var bottom:=maxf(top+1.0,size.y-24.0)
	var low:=0.75
	var high:=1.25
	for value in values:
		low=minf(low,floorf(value*4.0)/4.0)
		high=maxf(high,ceilf(value*4.0)/4.0)
	var span:=high-low
	for i in range(5):
		var ratio:=float(i)/4.0
		var y:=lerpf(bottom,top,ratio)
		draw_line(Vector2(left,y),Vector2(right,y),Color("#354758"),1.0,true)
		draw_string(ThemeDB.fallback_font,Vector2(3,y+4.0),"%.2f"%lerpf(low,high,ratio),HORIZONTAL_ALIGNMENT_LEFT,-1,10,MUTED)
	var reference:=lerpf(bottom,top,(1.0-low)/span)
	for x in range(int(left),int(right),10):
		draw_line(Vector2(x,reference),Vector2(minf(x+5.0,right),reference),Color("#718599"),1.0,true)
	var points:=PackedVector2Array()
	for i in range(values.size()):
		var x: float=(left+right)*0.5 if values.size()==1 else lerpf(left,right,float(i)/float(values.size()-1))
		points.append(Vector2(x,lerpf(bottom,top,(values[i]-low)/span)))
	var tint:=Color("#8cb3d7")
	if points.size()>1:
		draw_polyline(points,tint,2.4,true)
	for point in points:
		draw_circle(point,4.0,Color("#182431"),true,-1.0,true)
		draw_circle(point,2.6,tint,true,-1.0,true)
	_center_text(captions[1] if captions.size()>1 else "RECENT MATCHES",Vector2((left+right)*0.5,size.y-5.0),11,MUTED)
