extends Control

const Art = preload("res://scripts/visual_assets.gd")
const World = preload("res://scripts/faceit_world.gd")
const Finish = preload("res://scripts/faceit_profile_finish.gd")
const INK := Color("#eef2f6")
const MUTED := Color("#a8b4c3")
const CYAN := Color("#55d8e8")
const GREEN := Color("#78dc9c")
const RED := Color("#f18b91")
var samples: Array = []
var russian := true
var high := 2.0

static func sample_history(profile: Dictionary) -> Array:
	var history: Variant = profile.get("history",[])
	return history.slice(maxi(0,history.size()-20)) if history is Array else []

static func rating_of(entry: Variant) -> float:
	if not entry is Dictionary: return -1.0
	var value: Variant = entry.get("rating")
	return float(value) if (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0 else -1.0

static func maps(profile: Dictionary) -> Array:
	var grouped := {}
	for entry in sample_history(profile):
		if not entry is Dictionary: continue
		var name := str(entry.get("map","")).to_upper()
		if not name in Art.MAPS: continue
		if not grouped.has(name): grouped[name]=[]
		grouped[name].append(entry)
	var result: Array = []
	for name in grouped:
		var stats := World.stats({"history":grouped[name]})
		if int(stats["count"])>0: result.append({"map":name,"stats":stats})
	result.sort_custom(func(a: Dictionary,b: Dictionary):
		var ac:=int(a["stats"]["count"])
		var bc:=int(b["stats"]["count"])
		return ac>bc if ac!=bc else str(a["map"])<str(b["map"]))
	return result

func configure(profile: Dictionary,ru: bool) -> void:
	samples=sample_history(profile)
	russian=ru
	high=2.0
	for entry in samples:
		var rating:=rating_of(entry)
		if rating>=0: high=maxf(high,ceilf(rating*2.0)/2.0)
	custom_minimum_size.y=112
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mouse_filter=Control.MOUSE_FILTER_PASS
	tooltip_text=" "
	queue_redraw()

func _ready() -> void:
	resized.connect(queue_redraw)

func plot() -> Rect2:
	return Rect2(31,9,maxf(1.0,size.x-44),maxf(1.0,size.y-32))

func position_for(i: int,rating: float) -> Vector2:
	var rect:=plot()
	var x:=rect.get_center().x if samples.size()==1 else rect.position.x+rect.size.x*float(i)/maxi(1,samples.size()-1)
	return Vector2(x,rect.end.y-rect.size.y*rating/high)

func _draw() -> void:
	if size.x<60 or size.y<45: return
	var rect:=plot()
	var font:=get_theme_default_font()
	for tick in range(3):
		var value:=high*float(tick)/2.0
		var y:=rect.end.y-rect.size.y*value/high
		draw_line(Vector2(rect.position.x,y),Vector2(rect.end.x,y),Color("#303c48"),1.0)
		draw_string(font,Vector2(1,y+4),"%.1f"%value,HORIZONTAL_ALIGNMENT_LEFT,-1,10,MUTED)
	var baseline:=rect.end.y-rect.size.y/high
	for x in range(int(rect.position.x),int(rect.end.x),9):
		draw_line(Vector2(x,baseline),Vector2(minf(x+4,rect.end.x),baseline),Color("#61717c"),1.0)
	var previous:=Vector2.ZERO
	var connected:=false
	var found:=false
	for i in range(samples.size()):
		var rating:=rating_of(samples[i])
		if rating<0:
			connected=false
			continue
		found=true
		var point:=position_for(i,rating)
		if connected:
			var polygon:=PackedVector2Array([previous,point])
			if point.y<rect.end.y-0.01: polygon.append(Vector2(point.x,rect.end.y))
			if previous.y<rect.end.y-0.01: polygon.append(Vector2(previous.x,rect.end.y))
			if polygon.size()>=3: draw_colored_polygon(polygon,Color(0.22,0.68,0.75,0.10))
			draw_line(previous,point,CYAN,2.0,true)
		var tint:=GREEN if samples[i].get("won")==true else RED if samples[i].get("won")==false else MUTED
		draw_circle(point,3.0,tint,true,-1,true)
		if i==samples.size()-1: draw_arc(point,6,0,TAU,24,CYAN,1.3,true)
		previous=point
		connected=true
	if not found:
		draw_string(font,Vector2(rect.position.x+8,rect.get_center().y),"Нет данных рейтинга" if russian else "No rating data",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)
	else:
		draw_string(font,Vector2(rect.position.x,rect.end.y+17),"Раньше" if russian else "Earlier",HORIZONTAL_ALIGNMENT_LEFT,-1,10,MUTED)
		var last: String="Последний матч" if russian else "Latest match"
		draw_string(font,Vector2(rect.end.x-font.get_string_size(last,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x,rect.end.y+17),last,HORIZONTAL_ALIGNMENT_LEFT,-1,10,MUTED)

func _get_tooltip(at_position: Vector2) -> String:
	if samples.is_empty(): return ""
	var rect:=plot()
	var i:=clampi(roundi((at_position.x-rect.position.x)/rect.size.x*maxi(0,samples.size()-1)),0,samples.size()-1)
	var entry: Variant=samples[i]
	if not entry is Dictionary: return ""
	var rating:=rating_of(entry)
	var score:=str(entry.get("score",""))
	if score.is_empty() and entry.has("our_score") and entry.has("enemy_score"):
		score="%d:%d"%[int(entry["our_score"]),int(entry["enemy_score"])]
	return "%s · %s\nRating: %s"%[str(entry.get("map","")),score,"%.2f"%rating if rating>=0 else "—"]

static func map_cards(parent: Control,profile: Dictionary,ru: bool) -> void:
	var data:=maps(profile)
	if data.is_empty():
		Finish.small_label(parent,"Нет записанных карт" if ru else "No recorded maps")
		return
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",6)
	flow.add_theme_constant_override("v_separation",6)
	parent.add_child(flow)
	for item in data:
		var stats: Dictionary=item["stats"]
		var card:=PanelContainer.new()
		card.custom_minimum_size.x=168
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var skin:=Finish.style(Color("#1b232b"),Color("#35414a"),6)
		skin.set_content_margin_all(7)
		card.add_theme_stylebox_override("panel",skin)
		flow.add_child(card)
		var body:=VBoxContainer.new()
		body.add_theme_constant_override("separation",4)
		card.add_child(body)
		var row:=HBoxContainer.new()
		body.add_child(row)
		row.add_child(Art.view(Art.map_art(str(item["map"])),Vector2(46,32)))
		var info:=VBoxContainer.new()
		info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation",0)
		row.add_child(info)
		Finish.small_label(info,str(item["map"]).capitalize(),INK,13)
		Finish.small_label(info,("Матчей: %d" if ru else "Matches: %d")%int(stats["count"]))
		var bottom:=HBoxContainer.new()
		body.add_child(bottom)
		var wr:=float(stats["winrate"])
		Finish.small_label(bottom,"%.0f%% WR"%wr,GREEN if wr>=50.0 else RED,12).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var rating:=float(stats["rating"])
		Finish.small_label(bottom,"%.2f RTG"%rating if rating>=0 else "— RTG",INK,12)
		Finish.percent_meter(body,wr,GREEN if wr>=50.0 else RED)
