extends SceneTree
const Finish = preload("res://scripts/ui_control_finish.gd")

func _initialize() -> void:
	var source := StyleBoxFlat.new()
	source.set_content_margin(SIDE_LEFT,13)
	source.set_content_margin(SIDE_RIGHT,7)
	source.set_content_margin(SIDE_TOP,3)
	source.set_content_margin(SIDE_BOTTOM,5)
	var palettes := ["#8cb3d7","#ff641d","#a994f5","#ff514b","#c4f447"]
	for hex in palettes:
		var accent := Color(hex)
		var theme := Theme.new()
		theme.set_stylebox("normal","Button",source)
		Finish.polish(theme,Color("#10151d"),Color("#232e3b"),Color("#3b4858"),accent,Color("#eef3fa"),Color("#a4b1bf"))
		var normal := theme.get_stylebox("normal","Button") as StyleBoxFlat
		assert(normal.get_minimum_size()==source.get_minimum_size())
		assert(normal != source)
		assert((theme.get_stylebox("hover_pressed","MenuButton") as StyleBoxFlat).border_color==accent)
		assert((theme.get_stylebox("focus","Button") as StyleBoxFlat).draw_center==false)
		assert((theme.get_stylebox("selected_focus","Tree") as StyleBoxFlat).border_width_left==3)
		assert((theme.get_stylebox("tab_selected","TabBar") as StyleBoxFlat).border_width_bottom==2)
		assert((theme.get_stylebox("fill","ProgressBar") as StyleBoxFlat).bg_color==accent)
		assert(theme.get_color("font_color","Button")==Color("#eef3fa"))
	assert(source.get_margin(SIDE_LEFT)==13 and source.get_margin(SIDE_RIGHT)==7)
	print("PASS: five workspace palettes, unchanged button metrics, independent resources, selected and focus states")
	quit()
