extends RefCounted

const Art = preload("res://scripts/visual_assets.gd")

# Art-directed palettes for the current scene's stable club tags.
# These are in-game design choices, not official brand guidelines.
const PALETTES := {
	"POL":["#7dd4ef","#234e72",0], # K27
	"LBC":["#edbd5b","#71512a",1], # 9INE
	"NTH":["#d4dce6","#495566",2], # BIG
	"VRS036":["#7ce4ea","#235b75",3], # ECSTATIC
	"VRS037":["#79a8ed","#324e87",4], # Monte
	"VRS038":["#f0a36e","#763b46",5], # Fluxo
	"VRS039":["#e99b58","#66402d",0], # ENCE
	"VRS040":["#b4b2da","#463858",1], # SINNERS
	"VRS041":["#ea7b8b","#632c46",2], # BESTIA
	"VRS042":["#85d5a5","#285a4c",3], # Alliance
	"VRS043":["#ebc884","#5f503a",4], # Friendly Campers
	"VRS044":["#90b9ef","#35416e",5], # CYBERSHOKE
	"VRS045":["#ef9491","#67364a",0], # Lynn Vision
	"VRS046":["#b6a1e7","#513968",1], # Oramond
	"VRS047":["#c0d8a1","#4a6040",2], # Inner Circle
	"VRS048":["#7db8d8","#274864",3], # Sharks
	"VNT":["#ee818e","#702b42",4], # HEROIC
	"CDF":["#e9c2c7","#693b47",5], # paiN
	"ZHR":["#f0ad72","#6e3d30",0], # FUT
	"VRS020":["#bfde77","#465f34",1], # NIP
	"VRS021":["#f2a0c9","#703958",2], # Passion UA
	"VRS022":["#e9e9ee","#4f5265",3], # SAW
	"VRS023":["#ef826d","#66353c",4], # NRG
	"VRS024":["#76c5f3","#285481",5], # GamerLegion
	"VRS025":["#89d4ae","#275744",0], # Imperial
	"VRS026":["#e8c35f","#68542e",1], # BetBoom
	"VRS027":["#87e1c4","#315f5b",2], # Gentle Mates
	"VRS028":["#edc0a3","#664739",3], # HOTU
	"VRS029":["#9cdaa0","#3e6144",4], # M80
	"VRS030":["#f4ae6a","#79462b",5], # fnatic
	"VRS031":["#c7a6eb","#573d72",0], # EYEBALLERS
	"VRS032":["#82d5ae","#2f5e54",1], # FlyQuest
	"VRS001":["#ecedef","#434a58",2], # FURIA
	"AUR":["#f6d85b","#746022",3], # Vitality
	"VRX":["#99e0a4","#376a43",4], # Falcons
	"NVP":["#a7e8d9","#325d64",5], # Spirit
	"VRS005":["#f5df5a","#6d5f27",0], # NAVI
	"VRS006":["#f28a92","#7b3042",1], # MOUZ
	"VRS007":["#f18485","#78323d",2], # FaZe
	"VRS008":["#e7af86","#654134",3], # The MongolZ
	"VRS009":["#a2b3ff","#3d477f",4], # Aurora
	"VRS010":["#d0a5ed","#5b427d",5], # B8
	"VRS011":["#edc891","#6e5038",0], # Legacy
	"VRS012":["#e8dfe8","#534454",1], # G2
	"VRS013":["#83b9eb","#2a4e7b",2], # Liquid
	"VRS014":["#ea8f77","#693b3b",3], # 3DMAX
	"VRS015":["#f18a95","#733246",4], # Astralis
	"VRS016":["#8bd3f4","#345c78",5], # PARIVISION
}

static func preset(tag: String) -> Dictionary:
	var key := tag.strip_edges().to_upper()
	var seed := posmod(key.hash(),1000003)
	if PALETTES.has(key):
		var p: Array=PALETTES[key]
		return {"accent":Color(p[0]),"shade":Color(p[1]),"pattern":int(p[2]),"seed":seed}
	var hue := float(seed%360)/360.0
	return {"accent":Color.from_hsv(hue,0.42,0.94),"shade":Color.from_hsv(hue,0.58,0.40),"pattern":seed%6,"seed":seed}

static func accent(tag: String) -> Color:
	return preset(tag)["accent"]

# Draw only on resize/initial display; no per-frame processing, textures
# generated for backgrounds, network requests or game RNG.
class BannerArt extends Control:
	var brand: Dictionary={}
	var emblem: Texture2D
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w<=0.0 or h<=0.0 or brand.is_empty(): return
		var tint: Color=brand["accent"]
		var shade: Color=brand["shade"]
		var start := Color("#121b26").lerp(shade,0.16)
		var finish := Color("#121b26").lerp(shade,0.48)
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(0,h)]),PackedColorArray([start,finish,finish.darkened(0.23),start.darkened(0.15)]))
		var ink := Color(tint,0.105)
		var faint := Color(tint,0.055)
		var seed := int(brand["seed"])
		var step := maxf(18.0,minf(w,h)*0.20)
		var offset := float(seed%19)*0.007*w
		match int(brand["pattern"]):
			0: # Racing slashes
				for i in range(5):
					var x := w*0.50+float(i)*w*0.10+offset
					draw_line(Vector2(x,0),Vector2(x-h*0.5,h),ink,2.0,true)
			1: # Nested chevrons
				for i in range(4):
					var x := w*0.52+float(i)*w*0.12+offset
					draw_polyline(PackedVector2Array([Vector2(x-h*0.3,0),Vector2(x,h*0.5),Vector2(x-h*0.3,h)]),ink,2.0,true)
			2: # Tactical grid
				for i in range(7):
					var x := w*0.48+float(i)*step+offset
					draw_line(Vector2(x,0),Vector2(x,h),faint,1.0)
				for i in range(1,5):
					draw_line(Vector2(w*0.48,h*float(i)/5.0),Vector2(w,h*float(i)/5.0),faint,1.0)
			3: # Hex-inspired outlines
				for i in range(3):
					var center := Vector2(w*0.61+float(i)*w*0.16+offset,h*0.48)
					var points := PackedVector2Array()
					for k in range(7):
						points.append(center+Vector2.from_angle(float(k)*TAU/6.0)*h*0.36)
					draw_polyline(points,ink,1.5,true)
			4: # Stadium arcs
				for i in range(4):
					draw_arc(Vector2(w*0.84+offset,h*0.58),h*(0.24+float(i)*0.17),0.0,TAU,32,ink,1.5,true)
			_: # Layered diamonds
				for i in range(3):
					var center := Vector2(w*0.59+float(i)*w*0.17+offset,h*0.5)
					var r := h*0.41
					draw_polyline(PackedVector2Array([center+Vector2(0,-r),center+Vector2(r,0),center+Vector2(0,r),center+Vector2(-r,0),center+Vector2(0,-r)]),ink,1.5,true)
		if emblem!=null and w>=260.0:
			var extent := minf(h*1.35,w*0.34)
			draw_texture_rect(emblem,Rect2(Vector2(w-extent-8.0,(h-extent)*0.5),Vector2(extent,extent)),false,Color(1,1,1,0.085))
		draw_rect(Rect2(Vector2.ZERO,Vector2(w,3)),Color(tint,0.74))
		draw_rect(Rect2(Vector2(0,h-2),Vector2(minf(w*0.22,100.0),2)),Color(tint,0.65))

# Small surfaces retain the existing hierarchy and spacing. Keep semantic
# rating/win/role colors independent from the team's decorative color.
static func surface(parent: Control,tag: String,padding: int=3) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name="TeamBrandSurface"
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var brand := preset(tag)
	var tint: Color=brand["accent"]
	var shade: Color=brand["shade"]
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#151f2b").lerp(shade,0.28)
	style.border_color=tint.darkened(0.58)
	style.set_border_width_all(1)
	style.border_width_top=2
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_content_margin(side,padding)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",3)
	panel.add_child(content)
	return content

# Preserve button padding, focus and disabled styles. Only recolor the
# normal/hover/pressed backgrounds; existing callbacks are untouched.
static func button(control: Button,tag: String) -> void:
	var brand := preset(tag)
	var tint: Color=brand["accent"]
	var shade: Color=brand["shade"]
	for state in ["normal","hover","pressed"]:
		var original := control.get_theme_stylebox(state)
		if not original is StyleBoxFlat: continue
		var style := original.duplicate() as StyleBoxFlat
		style.bg_color=Color("#172432").lerp(shade,0.35 if state=="normal" else 0.60)
		style.border_color=tint.darkened(0.52 if state=="normal" else 0.25)
		control.add_theme_stylebox_override(state,style)

static func banner(parent: Control,tag: String,padding: int=12,watermark: bool=true) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name="TeamBackdrop"
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.clip_contents=true
	var tint := accent(tag)
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#121b26")
	style.border_color=tint.darkened(0.45)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var art := BannerArt.new()
	art.name="ClubBrandArt"
	art.brand=preset(tag)
	if watermark: art.emblem=Art.logo(tag)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(art)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,padding)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",6)
	margin.add_child(content)
	return content
