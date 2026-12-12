extends Control
# Original FTL loading artwork. Draw once on initial layout / resize only.
# No textures, gameplay RNG, input interception or processing loop.
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	var w:=size.x
	var h:=size.y
	if w<=0.0 or h<=0.0: return
	var hot:=Color("#ff9563")
	var vertices:=PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(0,h)])
	draw_polygon(vertices,PackedColorArray([Color("#090f19"),Color("#142d40"),Color("#101823"),Color("#090f19")]))
	var center:=Vector2(w*0.86,h*0.26)
	var radius:=minf(w,h)*0.46
	for i in range(3):
		draw_arc(center,radius*(0.48+float(i)*0.23),0.0,TAU,64,Color("#34556b",0.30),1.0,true)
	draw_arc(center,radius*0.71,-PI*0.88,-PI*0.43,36,Color(hot,0.42),2.0,true)
	for i in range(7):
		var x:=w*(0.55+float(i)*0.063)
		draw_line(Vector2(x,0),Vector2(maxf(0,x-h*0.38),h),Color("#436278",0.12),1.0,true)
	draw_line(Vector2(w*0.05,h*0.09),Vector2(w*0.23,h*0.09),Color(hot,0.55),2.0,true)
	draw_line(Vector2(w*0.77,h*0.91),Vector2(w*0.95,h*0.91),Color("#416276",0.55),1.0,true)
	for i in range(5):
		var x:=w*0.05+float(i)*10.0
		draw_line(Vector2(x,h*0.91),Vector2(x+5,h*0.91-8),Color(hot,0.38),2.0,true)
