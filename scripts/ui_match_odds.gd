extends RefCounted

# A presentation-only view of the existing pre-match Elo estimate.
# Fixed position palette: odds are not CT/T colors and must not flip at halftime.
# Round once so the two displayed percentages always total exactly 100.
const LEFT := Color("#c4a5ff")
const RIGHT := Color("#a5b0bd")
const INK := Color("#e8edf4")
static func estimate(a: float,b: float) -> float:
	return 100.0/(1.0+pow(10.0,(b-a)/2000.0))

static func style(fill: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=fill
	s.set_corner_radius_all(3)
	s.set_content_margin_all(0)
	return s

static func caption(text: String,tint: Color) -> Label:
	var l := Label.new()
	l.text=text
	l.add_theme_color_override("font_color",tint)
	l.add_theme_font_size_override("font_size",11)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

static func add(parent: Control,a: float,b: float,ru: bool) -> VBoxContainer:
	var body := VBoxContainer.new()
	body.name="MatchroomEloEstimate"
	body.add_theme_constant_override("separation",2)
	body.tooltip_text="Предматчевая оценка по ELO левой и правой команды. Не зависит от счёта или смены CT/T и не гарантирует результат." if ru else "Pre-match Elo estimate for the left and right teams. Independent of the score and CT/T swaps; not a guaranteed result."
	parent.add_child(body)
	var probability := estimate(a,b)
	var rounded := clampi(roundi(probability),0,100)
	var line := HBoxContainer.new()
	body.add_child(line)
	var left := caption("%d%%"%rounded,LEFT)
	left.name="MatchroomOddsLeft"
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(left)
	var middle := caption("ШАНС ПО ELO ДО МАТЧА" if ru else "PRE-MATCH ELO ESTIMATE",INK)
	middle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(middle)
	var right := caption("%d%%"%(100-rounded),RIGHT)
	right.name="MatchroomOddsRight"
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	right.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(right)
	var bar := ProgressBar.new()
	bar.name="MatchroomOddsBar"
	bar.custom_minimum_size.y=7
	bar.show_percentage=false
	bar.value=probability
	bar.add_theme_stylebox_override("background",style(RIGHT))
	bar.add_theme_stylebox_override("fill",style(LEFT))
	body.add_child(bar)
	return body
