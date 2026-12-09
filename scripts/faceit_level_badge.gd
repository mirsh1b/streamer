extends RefCounted
const Rules = preload("res://scripts/faceit_rules.gd")
# Official FACEIT CS2 boundaries stay in Rules. Extended ranks are display-only.
const EXTENDED_MAX := [2150,2385,2620,2855,3000,3235,3470,3705,3940,4175]
const ICONS := [
	preload("res://assets/faceit/levels/1.svg"),
	preload("res://assets/faceit/levels/2.svg"),
	preload("res://assets/faceit/levels/3.svg"),
	preload("res://assets/faceit/levels/4.svg"),
	preload("res://assets/faceit/levels/5.svg"),
	preload("res://assets/faceit/levels/6.svg"),
	preload("res://assets/faceit/levels/7.svg"),
	preload("res://assets/faceit/levels/8.svg"),
	preload("res://assets/faceit/levels/9.svg"),
	preload("res://assets/faceit/levels/10.svg"),
	preload("res://assets/faceit/levels/11.svg"),
	preload("res://assets/faceit/levels/12.svg"),
	preload("res://assets/faceit/levels/13.svg"),
	preload("res://assets/faceit/levels/14.svg"),
	preload("res://assets/faceit/levels/15.svg"),
	preload("res://assets/faceit/levels/16.svg"),
	preload("res://assets/faceit/levels/17.svg"),
	preload("res://assets/faceit/levels/18.svg"),
	preload("res://assets/faceit/levels/19.svg"),
	preload("res://assets/faceit/levels/20.svg")
]

static func level(elo: int) -> int:
	if elo<=2000: return Rules.level(elo)
	for i in range(EXTENDED_MAX.size()):
		if elo<=EXTENDED_MAX[i]: return i+10
	return 20

static func texture(elo: int) -> Texture2D:
	return ICONS[level(elo)-1]

static func description(elo: int,ru: bool,rank: int=0) -> String:
	var n := level(elo)
	var text := ("Уровень %d · %d ELO" if ru else "Level %d · %d ELO")%[n,elo]
	if n>10: text+=("\nРасширенный уровень · официальный FACEIT 10" if ru else "\nExtended level · official FACEIT 10")
	if elo>2000 and rank>0 and rank<=1000:
		text+="\nChallenger · #%d"%rank
	return text

static func snapshot(lobby: Dictionary,id: String) -> Dictionary:
	for key in ["ours","theirs"]:
		for p in lobby.get(key,[]):
			if p is Dictionary and str(p.get("id",""))==id: return p
	return {}

static func make(elo: int,ru: bool,size: float=20.0,rank: int=0) -> TextureRect:
	var badge := TextureRect.new()
	badge.name="FaceitLevelBadge"
	badge.texture=texture(elo)
	badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.custom_minimum_size=Vector2(size,size)
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	badge.mouse_filter=Control.MOUSE_FILTER_PASS
	badge.tooltip_text=description(elo,ru,rank)
	badge.set_meta("elo",elo)
	badge.set_meta("level",level(elo))
	return badge

# Keep original column width, click target, avatar and canonical player button.
static func attach(parent: Control,child: Control,elo: int,ru: bool,width: float,size: float=20.0,rank: int=0) -> void:
	if elo<100:
		parent.add_child(child)
		return
	var row := HBoxContainer.new()
	row.name="FaceitLevelName"
	row.add_theme_constant_override("separation",3)
	row.custom_minimum_size.x=width
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	row.add_child(make(elo,ru,size,rank))
	child.custom_minimum_size.x=maxf(0.0,width-size-3.0)
	child.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(child)
