extends Control
# A read-only daily timeline. Layout is derived from actual planner windows.
const TRACK:=Color("#26313e")
const GRID:=Color("#495566")
const AVAILABLE:=Color("#83d3a3")
const NOW:=Color("#eab875")
const MUTED:=Color("#a6adbb")
var windows: Array=[]
var current_minute: int=-1

func setup(ranges: Array,minute: int=-1) -> void:
	name="DarknetDuoTimeline"
	windows=ranges.duplicate(true)
	current_minute=minute
	custom_minimum_size.y=42
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	if size.x<50: return
	var width:=size.x-32.0
	var left:=16.0
	var y:=8.0
	draw_rect(Rect2(left,y,width,12.0),TRACK)
	for row in windows:
		if not row is Dictionary: continue
		var a:=clampi(int(row.get("start",0)),0,1440)
		var b:=clampi(int(row.get("end",0)),a,1440)
		if b>a:
			draw_rect(Rect2(left+width*float(a)/1440.0,y,width*float(b-a)/1440.0,12.0),AVAILABLE)
	var font:=get_theme_default_font()
	for hour in [0,6,12,18,24]:
		var x:=left+width*float(hour)/24.0
		draw_line(Vector2(x,y+13),Vector2(x,y+17),GRID,1)
		var label:="%02d:00"%hour
		var length:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		draw_string(font,Vector2(clampf(x-length/2.0,0.0,size.x-length),35),label,HORIZONTAL_ALIGNMENT_LEFT,-1,10,MUTED)
	if current_minute>=0 and current_minute<1440:
		var x:=left+width*float(current_minute)/1440.0
		draw_line(Vector2(x,y-4),Vector2(x,y+15),NOW,2.0)
