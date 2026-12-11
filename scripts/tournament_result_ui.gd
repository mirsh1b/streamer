extends RefCounted
# Historical tournament results. Uses the same club emblems and palette as
# the competition centre. Never runs a match or reads live standings.
const Art = preload("res://scripts/visual_assets.gd")
const Design = preload("res://scripts/cyber_design.gd")
const INK := Color("#eef4fa")
const MUTED := Color("#a5b6c8")
const LINE := Color("#394959")
const CYAN := Color("#8ec9e5")
const GOLD := Color("#edc47b")
const GREEN := Color("#94d8a1")

static func words(ru: bool, a: String, b: String) -> String:
	return a if ru else b

static func text(parent: Control, value: String, px: int=14, ink: Color=INK, wrap: bool=false) -> Label:
	var item := Label.new()
	item.text=value
	item.add_theme_font_size_override("font_size",px)
	item.add_theme_color_override("font_color",ink)
	if wrap: item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item

static func surface(parent: Control, tint: Color=LINE, fill: Color=Color("#1c2733"), padding: int=10) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := Design.panel(tint,true)
	skin.bg_color=fill
	skin.border_color=tint
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		skin.set_content_margin(side,padding)
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",7)
	frame.add_child(body)
	return body

static func horizontal(parent: Control, gap: int=8) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",gap)
	line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(line)
	return line

static func column(parent: Control, ratio: float=1.0) -> VBoxContainer:
	var body := VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.size_flags_stretch_ratio=ratio
	body.add_theme_constant_override("separation",9)
	parent.add_child(body)
	return body

static func team(parent: Control, tag: String, ink: Color, logo_size: int=26) -> HBoxContainer:
	var line := horizontal(parent,7)
	if not tag.is_empty() and tag!="—":
		line.add_child(Art.view(Art.logo(tag),Vector2(logo_size,logo_size)))
	var name_label := text(line,tag if not tag.is_empty() else "—",17,ink)
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_label.clip_text=true
	name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text=tag
	name_label.mouse_filter=Control.MOUSE_FILTER_PASS
	return line

# Reconstruct the group table only when all three unique BO1 fixtures and
# their round scores are present. Old incomplete snapshots remain partial.
static func standings(series: Array) -> Array:
	var clubs := {}
	var pairs := {}
	for raw in series:
		if not raw is Dictionary: return []
		if bool(raw.get("final",false)): continue
		var a := str(raw.get("a",""))
		var b := str(raw.get("b",""))
		if a.is_empty() or b.is_empty() or a==b: return []
		var pair: Array[String]=[a,b]
		pair.sort()
		var key := JSON.stringify(pair)
		if pairs.has(key): return []
		pairs[key]=true
		var aw := int(raw.get("a_maps",-1))
		var bw := int(raw.get("b_maps",-1))
		var maps: Array=raw.get("maps",[])
		if aw+bw!=1 or mini(aw,bw)!=0 or maps.size()!=1: return []
		var m: Dictionary=maps[0]
		var ar := int(m.get("a",-1))
		var br := int(m.get("b",-1))
		if mini(ar,br)<0 or ar==br or (ar>br)!=(aw>bw): return []
		for tag in [a,b]:
			if not clubs.has(tag): clubs[tag]={"tag":tag,"wins":0,"losses":0,"rd":0}
			var row: Dictionary=clubs[tag]
			var won: bool=(tag==a and aw>bw) or (tag==b and bw>aw)
			row["wins"]+=int(won)
			row["losses"]+=int(not won)
			row["rd"]+=ar-br if tag==a else br-ar
	if clubs.size()!=3 or pairs.size()!=3: return []
	var rows: Array=clubs.values()
	rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a["wins"])!=int(b["wins"]): return int(a["wins"])>int(b["wins"])
		if int(a["rd"])!=int(b["rd"]): return int(a["rd"])>int(b["rd"])
		return str(a["tag"])<str(b["tag"]))
	return rows

static func table(parent: Control, series: Array, finalists: Array, ru: bool) -> void:
	var rows := standings(series)
	if rows.is_empty():
		text(parent,words(ru,"Полная таблица группы не сохранилась.","Full group standings were not retained."),12,MUTED,true)
		return
	var body := surface(parent,LINE,Color("#17212b"),8)
	body.name="CupGroupStandings"
	var head := horizontal(body)
	text(head,"#",12,MUTED).custom_minimum_size.x=23
	text(head,words(ru,"КОМАНДА","TEAM"),12,MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for caption in [words(ru,"П–П","W–L"),"RD"]:
		var title := text(head,caption,12,MUTED)
		title.custom_minimum_size.x=54
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in range(rows.size()):
		var entry: Dictionary=rows[i]
		var tag := str(entry["tag"])
		var qualified := finalists.has(tag)
		var line := horizontal(body)
		text(line,str(i+1),14,GREEN if qualified else MUTED).custom_minimum_size.x=23
		team(line,tag,GREEN if qualified else INK,23)
		var record := text(line,"%d–%d"%[entry["wins"],entry["losses"]],14,INK)
		record.custom_minimum_size.x=54
		record.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var diff := text(line,"%+d"%int(entry["rd"]),14,GREEN if int(entry["rd"])>0 else MUTED)
		diff.custom_minimum_size.x=54
		diff.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		if i<rows.size()-1: Design.separator(body)
	if not finalists.is_empty(): text(body,words(ru,"Зелёным отмечены участники финала.","Finalists are highlighted in green."),12,MUTED,true)

static func fixture(parent: Control, match_data: Dictionary, ru: bool, final: bool) -> void:
	var aw := int(match_data.get("a_maps",0))
	var bw := int(match_data.get("b_maps",0))
	var card := surface(parent,GOLD.darkened(0.35) if final else LINE,Color("#262a2e") if final else Color("#1b2733"),12 if final else 8)
	card.name="CupFinalMatch" if final else "CupGroupMatch"
	if final:
		text(card,words(ru,"РЕЗУЛЬТАТ СЕРИИ","SERIES RESULT"),12,GOLD)
	var scores := horizontal(card,8)
	team(scores,str(match_data.get("a","")),GREEN if aw>bw else INK,36 if final else 26)
	var score := text(scores,"%d : %d"%[aw,bw],29 if final else 22,GOLD if final else INK)
	score.custom_minimum_size.x=76 if final else 60
	score.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	team(scores,str(match_data.get("b","")),GREEN if bw>aw else INK,36 if final else 26)
	var maps: Array=match_data.get("maps",[])
	for i in range(maps.size()):
		var record: Dictionary=maps[i]
		var row := horizontal(card,8)
		var map_title := text(row,"%02d  ·  %s"%[i+1,str(record.get("map","—"))],13,MUTED)
		map_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		map_title.clip_text=true
		map_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		map_title.tooltip_text=str(record.get("map",""))
		map_title.mouse_filter=Control.MOUSE_FILTER_PASS
		var a := int(record.get("a",0))
		var b := int(record.get("b",0))
		text(row,str(a),17,GREEN if a>b else MUTED)
		text(row,":",14,MUTED)
		text(row,str(b),17,GREEN if b>a else MUTED)
	if maps.is_empty(): text(card,words(ru,"Счёт карт не сохранился.","Map scores not retained."),12,MUTED,true)

static func build(parent: Control, data: Dictionary, series: Array, day: int, ru: bool, width: float) -> void:
	var header := surface(parent,GOLD.darkened(0.25),Color("#25282e"),14)
	header.name="CupResultHeader"
	text(header,words(ru,"ТУРНИР  /  ИТОГИ","TOURNAMENT  /  RESULTS"),12,GOLD)
	text(header,str(data.get("name",words(ru,"Турнир","Tournament"))),27,INK,true)
	var meta := str(data.get("tier",""))
	if int(data.get("edition",0))>0: meta+="  ·  #"+str(data["edition"])
	if day>0: meta+="  ·  "+words(ru,"День %d","Day %d")%day
	text(header,meta,13,MUTED,true)
	var group_matches: Array=[]
	var finals: Array=[]
	var finalists: Array=[]
	for entry in series:
		if not entry is Dictionary: continue
		if bool(entry.get("final",false)):
			finals.append(entry)
			for tag in [str(entry.get("a","")),str(entry.get("b",""))]:
				if not tag.is_empty() and not finalists.has(tag): finalists.append(tag)
		else: group_matches.append(entry)
	var wide := width>=880.0
	var layout: BoxContainer=HBoxContainer.new() if wide else VBoxContainer.new()
	layout.name="CupResultBracket"
	layout.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation",12)
	parent.add_child(layout)
	var group := column(layout,1.15)
	text(group,words(ru,"01  /  ГРУППА · BO1","01  /  GROUP · BO1"),17,CYAN)
	table(group,series,finalists,ru)
	for match_data in group_matches: fixture(group,match_data,ru,false)
	if group_matches.is_empty(): text(group,words(ru,"Результаты групповых матчей недоступны.","Group fixtures unavailable."),13,MUTED,true)
	var route := VBoxContainer.new()
	route.alignment=BoxContainer.ALIGNMENT_CENTER
	layout.add_child(route)
	var arrow := text(route,"→" if wide else "↓",28,CYAN)
	arrow.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	arrow.tooltip_text=words(ru,"Две лучшие команды выходят в финал.","Top two teams reach the final.")
	arrow.mouse_filter=Control.MOUSE_FILTER_PASS
	var final_col := column(layout,1.0)
	text(final_col,words(ru,"02  /  ФИНАЛ · BO3","02  /  FINAL · BO3"),17,GOLD)
	for match_data in finals: fixture(final_col,match_data,ru,true)
	if finals.is_empty(): text(final_col,words(ru,"Подробности финала не сохранились.","Final details not retained."),13,MUTED,true)
	var down := text(final_col,"↓",20,GOLD)
	down.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var winner := surface(final_col,GOLD,Color("#302c25"),13)
	winner.name="CupChampion"
	text(winner,words(ru,"ЧЕМПИОН ТУРНИРА","TOURNAMENT CHAMPION"),13,GOLD)
	team(winner,str(data.get("champion","")),GOLD,50)
	var runner := str(data.get("runner_up",""))
	if not runner.is_empty():
		Design.separator(winner)
		text(winner,words(ru,"2 МЕСТО","RUNNER-UP"),12,MUTED)
		team(winner,runner,INK,30)
	var mvp := str(data.get("mvp",""))
	if not mvp.is_empty():
		var award := surface(final_col,LINE,Color("#1e2935"),10)
		text(award,"MVP",12,GOLD)
		text(award,mvp,21,INK,true)
		if data.has("rating"): text(award,"%.2f RTG"%float(data["rating"]),17,GOLD)
