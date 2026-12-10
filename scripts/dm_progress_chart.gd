extends Control
# Daily measurements; missing rates are gaps, not zeros or interpolations.
var points: Array=[]
var metric := 0
var unit := ""
var studio_mode := false
const INK := Color("#a0abc1")
const ACCENT := Color("#b39aff")
var hover_index := -1
var empty_message := ""

func _ready() -> void:
	mouse_exited.connect(func():
		hover_index=-1
		queue_redraw())

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var area := _plot()
		var next := clampi(floori((event.position.x-area.position.x)/area.size.x*points.size()),0,points.size()-1) if not points.is_empty() and area.has_point(event.position) else -1
		if next!=hover_index:
			hover_index=next
			queue_redraw()

func configure(data: Array,kind: int,suffix: String) -> void:
	points=data
	hover_index=-1
	metric=kind
	unit=suffix
	custom_minimum_size.y=148
	mouse_filter=Control.MOUSE_FILTER_PASS
	queue_redraw()

func _value(p: Dictionary) -> float:
	if not bool(p.get("known",false)): return -1.0
	var minutes := int(p.get("minutes",0))
	var kills := int(p.get("k",0))
	match metric:
		0: return float(minutes)
		1: return float(kills)/minutes if minutes>0 else -1.0
		2: return 100.0*float(p.get("hs",0))/kills if kills>0 else -1.0
		3:
			var gain := 0.0
			for v in p.get("gain",{}).values(): gain+=float(v)
			return gain
	return -1.0

func _format(v: float) -> String:
	return ("%.0f" if metric in [0,2] else ("%.3f" if metric==3 else "%.2f"))%v+unit

func _plot() -> Rect2:
	return Rect2(48,9,maxf(1.0,size.x-59),maxf(1.0,size.y-32))

func _draw() -> void:
	var area := _plot()
	var font := get_theme_default_font()
	var accent := Color("#b39aff") if studio_mode else ACCENT
	var axis_size := 12 if studio_mode else 10
	var peak := 100.0 if metric==2 else (0.01 if metric==3 else 1.0)
	var has_data := false
	for p in points:
		var value := _value(p)
		peak=maxf(peak,value)
		has_data=has_data or value>0.0 or (value==0.0 and metric in [1,2])
	for i in range(3):
		var y := area.end.y-area.size.y*float(i)/2.0
		draw_line(Vector2(area.position.x,y),Vector2(area.end.x,y),Color("#30384a"))
		draw_string(font,Vector2(0,y+4),_format(peak*float(i)/2.0),HORIZONTAL_ALIGNMENT_LEFT,46,axis_size,INK)
	if points.is_empty(): return
	if not has_data and not empty_message.is_empty():
		draw_string(font,Vector2(area.position.x,area.get_center().y+4),empty_message,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,14,INK)
	var step := area.size.x/maxi(1,points.size())
	if hover_index>=0 and hover_index<points.size():
		var hover_x := area.position.x+step*(float(hover_index)+0.5)
		draw_line(Vector2(hover_x,area.position.y),Vector2(hover_x,area.end.y),Color("#59718d"),1.0,true)
	var prev := Vector2.ZERO
	var has_prev := false
	for i in range(points.size()):
		var v := _value(points[i])
		var x := area.position.x+step*(float(i)+0.5)
		if v<0:
			has_prev=false
			continue
		var y := area.end.y-area.size.y*v/peak
		if metric in [0,3]:
			if v>0: draw_rect(Rect2(x-step*0.34,y,maxf(1.0,step*0.68),maxf(1.0,area.end.y-y)),ACCENT)
		else:
			if has_prev:
				if studio_mode: draw_colored_polygon(PackedVector2Array([prev,Vector2(x,y),Vector2(x,area.end.y),Vector2(prev.x,area.end.y)]),Color(0.55,0.42,0.9,0.16))
				draw_line(prev,Vector2(x,y),accent,3.0 if studio_mode else 2.0,true)
			draw_circle(Vector2(x,y),minf(3.7,maxf(1.5,step*0.28)) if studio_mode else 2.6,accent)
		if i==hover_index:
			draw_circle(Vector2(x,y),4.0,Color("#f1f3fa"))
		prev=Vector2(x,y)
		has_prev=true
	var first := str(points.front().get("label",points.front()["day"]))
	var last := str(points.back().get("label",points.back()["day"]))
	draw_string(font,Vector2(area.position.x,size.y-4),first,HORIZONTAL_ALIGNMENT_LEFT,-1,11,INK)
	draw_string(font,Vector2(area.end.x-40,size.y-4),last,HORIZONTAL_ALIGNMENT_RIGHT,40,11,INK)
	if studio_mode and points.size()>=7 and area.size.x>=240:
		var middle: Dictionary=points[floori(float(points.size())/2.0)]
		draw_string(font,Vector2(area.get_center().x-25,size.y-4),str(middle.get("label",middle["day"])),HORIZONTAL_ALIGNMENT_CENTER,50,11,INK)

func _get_tooltip(at_position: Vector2) -> String:
	if points.is_empty(): return ""
	var area := _plot()
	if not area.has_point(at_position): return ""
	var i := clampi(floori((at_position.x-area.position.x)/area.size.x*points.size()),0,points.size()-1)
	var p: Dictionary=points[i]
	var v := _value(p)
	return "%s · %s"%[str(p.get("label",p["day"])),_format(v) if v>=0 else "—"]
