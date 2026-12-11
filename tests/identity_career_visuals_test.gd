extends SceneTree
const V = preload("res://scripts/identity_career_visuals.gd")
var checks:=0
var failures:=0
func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var page := VBoxContainer.new()
	root.add_child(page)
	var flow := V.flow(page)
	for i in range(6):
		V.tile(flow,"Подтверждённые карты" if i==0 else "Рейтинг",str(128+i),V.INK)
	var bar := V.meter(page,115,100,V.INK)
	check(bar.value==100 and not bar.show_percentage,"meter clamped")
	var band := V.segments(page,[[3,Color.GREEN],[0,Color.RED],[1,Color.BLUE]])
	check(band.get_child_count()==2,"zero segment skipped")
	var empty := V.segments(page,[])
	check(empty.get_child_count()==1,"empty track")
	for width in [320.0,720.0,1180.0]:
		page.size=Vector2(width,720)
		await process_frame
		await process_frame
		check(flow.size.x<=width+1,"flow fits width %s"%width)
		for item in flow.get_children():
			check(item.position.x>=0 and item.position.x+item.size.x<=flow.size.x+1,"tile fits width %s"%width)
		check(flow.get_line_count()>=1,"valid flow")
	check(is_equal_approx(band.get_child(0).size_flags_stretch_ratio,3.0),"segment ratios")
	print("IDENTITY CAREER VISUALS: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
