extends SceneTree
const Finish = preload("res://scripts/ui_surface_polish.gd")
func _initialize() -> void:
	var source := StyleBoxFlat.new()
	source.bg_color=Color("#1b2735")
	source.border_color=Color("#34485c")
	source.set_border_width_all(1)
	source.set_corner_radius_all(3)
	source.content_margin_left=12
	source.content_margin_top=6
	source.content_margin_right=12
	source.content_margin_bottom=6
	var cyan := Color("#91c6ec")
	var orange := Color("#ff641d")
	var basic := Finish.card(source,cyan)
	var hero := Finish.card(source,cyan,true)
	var stat := Finish.metric(source,orange)
	var tab := Finish.tab(source,orange,true)
	for skin in [basic,hero,stat,tab]:
		assert(skin!=source)
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
			assert(skin.get_content_margin(side)==source.get_content_margin(side))
	assert(source.corner_radius_top_left==3 and source.border_width_top==1)
	assert(hero.border_width_top==2 and stat.border_width_left==3)
	assert(tab.border_color==orange and tab.border_width_bottom==2)
	var implicit := StyleBoxFlat.new()
	implicit.set_border_width_all(1)
	implicit.border_width_left=4
	var polished := Finish.card(implicit,cyan,true)
	assert(polished.get_minimum_size()==implicit.get_minimum_size())
	assert(polished.border_width_left==4)
	var button := Button.new()
	button.add_theme_stylebox_override("normal",source)
	button.add_theme_stylebox_override("disabled",source)
	button.text="Test action"
	button.disabled=true
	Finish.button(button)
	assert(button.disabled and button.text=="Test action")
	assert(button.get_theme_stylebox("normal")!=source)
	button.free()
	print("PASS: shared visual finishes preserve explicit margins, source resources and button state")
	quit()
