extends SceneTree
const Detail = preload("res://scripts/ui_surface_details.gd")
var colors := [Color("#8cb3d7"),Color("#ff7800"),Color("#c4f447"),Color("#a994f5"),Color("#ff514b"),Color("#51d9a5")]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var bg := Color("#171e27")
	var raised := Color("#2a3746")
	var edge := Color("#3b4858")
	var text := Color("#e9edf2")
	var muted := Color("#a4b1bf")
	var source := ThemeDB.get_default_theme()
	for accent in colors:
		var theme := Theme.new()
		var before: Dictionary = {}
		for kind in ["VScrollBar","HScrollBar","Tree","ItemList","CheckBox","CheckButton","HSeparator","VSeparator","ProgressBar"]:
			var keys: Array = ["scroll","grabber","grabber_highlight","grabber_pressed"] if kind.ends_with("ScrollBar") else (["selected","selected_focus"] if kind in ["Tree","ItemList"] else (["focus"] if kind.begins_with("Check") else (["separator"] if kind.ends_with("Separator") else ["fill"])))
			for key in keys:
				before[[kind,key]] = source.get_stylebox(key,kind).get_minimum_size()
		Detail.polish(theme,bg,raised,edge,accent,text,muted)
		for pair in before:
			assert(theme.get_stylebox(pair[1],pair[0]).get_minimum_size()==before[pair],str(pair))
			assert(source.get_stylebox(pair[1],pair[0]).get_minimum_size()==before[pair],"mutated default")
		assert((theme.get_stylebox("selected_focus","Tree") as StyleBoxFlat).border_color==accent)
		assert((theme.get_stylebox("fill","ProgressBar") as StyleBoxFlat).bg_color==accent)
		assert((theme.get_stylebox("focus","CheckBox") as StyleBoxFlat).draw_center==false)
		assert((theme.get_stylebox("separator","VSeparator") as StyleBoxLine).vertical)
		var box := StyleBoxFlat.new()
		box.set_content_margin_all(0)
		assert(Detail.card(box,edge,accent,true).get_minimum_size()==Vector2.ZERO)
		assert(box.border_width_top==2)
		var button := Button.new()
		var normal := StyleBoxFlat.new()
		normal.bg_color=raised
		normal.set_content_margin_all(4)
		for key in ["normal","hover","pressed"]: button.add_theme_stylebox_override(key,normal)
		Detail.action(button,accent)
		assert(button.get_theme_stylebox("normal").get_minimum_size()==Vector2(8,8))
		assert((button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color==raised)
		assert(button.get_theme_stylebox("hover_pressed")!=normal)
		assert((button.get_theme_stylebox("focus") as StyleBoxFlat).draw_center==false)
		assert(normal.border_width_bottom==0)
		button.free()
	print("PASS: six palettes, original margins, selection, focus, progress and card style")
	quit()
