extends RefCounted

# Presentation only. Missing historical fields are deliberately neutral.
const WIN := Color("#83d8aa")
const LOSS := Color("#f2949e")
const NEUTRAL := Color("#aab8c7")
const GOLD := Color("#f5cf83")
const ORANGE := Color("#ff9a59")
const SILVER := Color("#cbd9e9")
const BRONZE := Color("#dda988")
const SELF := Color("#a9d8f6")

static func outcome(entry: Dictionary) -> Color:
	var won: Variant=entry.get("won")
	return WIN if won is bool and won else LOSS if won is bool else NEUTRAL

static func rank_tint(rank: int) -> Color:
	match rank:
		1: return GOLD
		2: return SILVER
		3: return BRONZE
	return NEUTRAL

static func numeric_tint(value: String, neutral: Color) -> Color:
	if not value.is_valid_float(): return neutral
	var n := value.to_float()
	return WIN if n>0.0 else LOSS if n<0.0 else neutral

static func row_skin(tint: Color, index: int, hovered: bool=false, selected: bool=false) -> StyleBoxFlat:
	var base := Color("#1b2430") if index%2==0 else Color("#161e29")
	var s := StyleBoxFlat.new()
	s.bg_color=base.lerp(tint,0.12 if hovered or selected else 0.035)
	s.border_color=base.lerp(tint,0.62 if hovered or selected else 0.30)
	s.set_border_width_all(1)
	s.border_width_left=3
	s.set_corner_radius_all(5)
	s.set_content_margin_all(0)
	return s

static func cell(l: Label, tint: Color, index: int, header: bool=false, emphasis: bool=false) -> void:
	var skin := row_skin(tint,index,false,emphasis)
	skin.border_width_left=0
	skin.set_border_width_all(0)
	skin.border_width_bottom=1
	skin.set_corner_radius_all(3)
	skin.bg_color=Color("#293645") if header else skin.bg_color
	skin.border_color=Color("#435364") if header else skin.border_color
	l.add_theme_stylebox_override("normal",skin)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if emphasis: l.add_theme_color_override("font_color",tint)
