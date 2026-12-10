extends RefCounted

const World = preload("res://scripts/faceit_world.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const Board = preload("res://scripts/news_match_scoreboard.gd")
const UI = preload("res://scripts/interface_ui.gd")
const WHITE := Color("#e8e8eb")
const MUTED := Color("#a1a1a8")
const ORANGE := Color("#ff793c")
const GREEN := Color("#61d66c")
const RED := Color("#f27479")

static func loc(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func number(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))

static func delta(p: Dictionary) -> Variant:
	if number(p.get("elo_delta_actual")): return int(p["elo_delta_actual"])
	if number(p.get("elo_before")) and number(p.get("elo_after")): return int(p["elo_after"])-int(p["elo_before"])
	# A legacy requested reward is not necessarily the actual change at the Elo floor.
	return null

static func signed(value: Variant) -> String:
	return "%+d"%int(value) if number(value) else "—"

static func delta_color(value: Variant) -> Color:
	return MUTED if not number(value) or int(value)==0 else GREEN if int(value)>0 else RED

static func metric(p: Dictionary,key: String,rounds: int) -> Variant:
	if key=="delta": return delta(p)
	if key=="adr": return float(p["damage"])/rounds if rounds>0 and number(p.get("damage")) else null
	if key=="hs": return 100.0*float(p["headshots"])/float(p["kills"]) if number(p.get("headshots")) and number(p.get("kills")) and float(p["kills"])>0 else null
	return p.get(key) if number(p.get(key)) else null

static func sorted(ui,team: Array,key: String,descending: bool,rounds: int) -> Array:
	var rows := team.duplicate()
	rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var av: Variant = a.get("name",a.get("id","")) if key=="name" else Board.rating(ui.career,a)["elo"] if key=="elo" else metric(a,key,rounds)
		var bv: Variant = b.get("name",b.get("id","")) if key=="name" else Board.rating(ui.career,b)["elo"] if key=="elo" else metric(b,key,rounds)
		if key=="elo":
			if int(av)<=0: av=null
			if int(bv)<=0: bv=null
		if av==null or bv==null:
			if av!=bv: return av!=null
		elif av!=bv:
			return av>bv if descending else av<bv
		return str(a.get("id",""))<str(b.get("id","")))
	return rows

static func best(board: Array) -> Dictionary:
	var winner: Dictionary={}
	for p in board:
		if not number(p.get("rating")): continue
		if winner.is_empty() or float(p["rating"])>float(winner["rating"]) or (float(p["rating"])==float(winner["rating"]) and str(p["id"])<str(winner["id"])): winner=p
	return winner

static func label(parent: Control,message: String,px: int=14,tint: Color=WHITE) -> Label:
	var l := Label.new()
	l.text=message
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	l.autowrap_mode=TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l

static func clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

static func selector(ui,parent: Control,board: Array,selected: String,callback: Callable,exclude: String="") -> OptionButton:
	var pick := OptionButton.new()
	pick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(pick)
	for p in board:
		if str(p["id"])==exclude: continue
		pick.add_item(str(p.get("name",p["id"])))
		pick.set_item_metadata(pick.item_count-1,p["id"])
		if str(p["id"])==selected: pick.select(pick.item_count-1)
	pick.item_selected.connect(func(i: int): callback.call(str(pick.get_item_metadata(i))))
	return pick

static func comparison(ui,parent: Control,board: Array,id: String,rounds: int) -> void:
	if board.size()<2:
		label(parent,loc(ui,"Полный состав недоступен.","Full roster unavailable."),14,MUTED)
		return
	var picks := HBoxContainer.new()
	parent.add_child(picks)
	var grid := VBoxContainer.new()
	var chosen := [id,""]
	for p in board:
		if str(p["id"])!=id: chosen[1]=str(p["id"]); break
	var refresh := func():
		clear(grid)
		var chosen_rows: Array=[]
		for who in chosen:
			for candidate in board:
				if str(candidate["id"])==who: chosen_rows.append(candidate); break
		if chosen_rows.size()!=2: return
		var headers := HBoxContainer.new()
		grid.add_child(headers)
		for p in chosen_rows:
			var panel := PanelContainer.new()
			panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			panel.add_theme_stylebox_override("panel",UI.surface(Color("#202226"),Color("#414247"),5))
			headers.add_child(panel)
			var body := HBoxContainer.new()
			body.alignment=BoxContainer.ALIGNMENT_CENTER
			panel.add_child(body)
			var rating := Board.rating(ui.career,p)
			var elo := int(rating["elo"])
			if elo>0: body.add_child(Badge.make(elo,ui.ui_language=="ru",31.0))
			var text := VBoxContainer.new()
			text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			body.add_child(text)
			label(text,str(p.get("name",p["id"])),19,ORANGE)
			label(text,(str(elo)+("*" if rating["current"] else "")+" ELO") if elo>0 else "ELO —",16)
		for pair in [["Δ ELO","delta"],["K","kills"],["D","deaths"],["A","assists"],["ADR","adr"],["HS%","hs"],["Rating","rating"]]:
			var line := PanelContainer.new()
			line.add_theme_stylebox_override("panel",UI.surface(Color("#202226"),Color("#303238"),3))
			grid.add_child(line)
			var row := HBoxContainer.new()
			line.add_child(row)
			var values := [metric(chosen_rows[0],pair[1],rounds),metric(chosen_rows[1],pair[1],rounds)]
			for side in range(2):
				if side==1:
					var caption := label(row,pair[0],14,MUTED)
					caption.custom_minimum_size.x=96
					caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				var v: Variant=values[side]
				var better := number(v) and number(values[1-side]) and (float(v)<float(values[1-side]) if pair[1]=="deaths" else float(v)>float(values[1-side]))
				var message := "—"
				if number(v): message=signed(v) if pair[1]=="delta" else "%.2f"%float(v) if pair[1]=="rating" else "%.1f%%"%float(v) if pair[1]=="hs" else "%.1f"%float(v) if pair[1]=="adr" else str(int(v))
				var val := label(row,message,17,delta_color(v) if pair[1]=="delta" else GREEN if better else WHITE)
				val.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var selectors: Array[OptionButton]=[]
	var change := func(side: int,who: String):
		if who==chosen[1-side]: return
		chosen[side]=who
		for i in range(selectors.size()):
			for j in range(selectors[i].item_count): selectors[i].set_item_disabled(j,str(selectors[i].get_item_metadata(j))==chosen[1-i])
		refresh.call()
	var a := selector(ui,picks,board,chosen[0],func(who): change.call(0,who))
	a.name="MatchCompareA"
	selectors.append(a)
	var b := selector(ui,picks,board,chosen[1],func(who): change.call(1,who))
	b.name="MatchCompareB"
	selectors.append(b)
	parent.add_child(grid)
	change.call(0,chosen[0])

static func rounds_view(ui,parent: Control,card: Dictionary,side: int) -> void:
	var order := str(card.get("round_order",""))
	if order.is_empty():
		var note := label(parent,loc(ui,"Последовательность раундов не сохранена. Известен только итоговый счёт.","Round sequence was not retained. Only the final score is known."),14,MUTED)
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		return
	var flow := HFlowContainer.new()
	parent.add_child(flow)
	var detail := Label.new()
	detail.name="MatchRoundDetail"
	detail.add_theme_font_size_override("font_size",22)
	var group := ButtonGroup.new()
	var a := 0
	var b := 0
	for i in range(order.length()):
		if order[i]==("A" if side==0 else "B"): a+=1
		else: b+=1
		var own := order[i]==("A" if side==0 else "B")
		var caption := loc(ui,"Раунд %d · %d:%d · %s","Round %d · %d:%d · %s")%[i+1,a,b,loc(ui,"Победа","Win") if own else loc(ui,"Поражение","Loss")]
		var btn := Button.new()
		btn.name="MatchRound_%d"%(i+1)
		btn.text=str(i+1)
		btn.custom_minimum_size=Vector2(36,34)
		btn.toggle_mode=true
		btn.button_group=group
		btn.add_theme_color_override("font_color",GREEN if own else RED)
		btn.add_theme_stylebox_override("normal",UI.surface(Color("#203329") if own else Color("#392326"),GREEN.darkened(0.5) if own else RED.darkened(0.5),4))
		btn.add_theme_stylebox_override("pressed",UI.surface(Color("#36291f"),ORANGE,4))
		btn.tooltip_text=caption
		btn.pressed.connect(func(): detail.text=caption)
		flow.add_child(btn)
		if i==0: btn.set_pressed_no_signal(true); detail.text=caption
	parent.add_child(detail)

static func elo_history(ui,parent: Control,board: Array,id: String) -> void:
	if board.is_empty(): return
	var entries := VBoxContainer.new()
	var update := func(who: String):
		clear(entries)
		var profile := World.profile(ui.career,who)
		var h: Array=profile.get("history",[])
		var recent := h.slice(maxi(0,h.size()-20))
		label(entries,loc(ui,"Последние %d матчей аккаунта на текущий игровой день","Last %d account matches as of today")%recent.size(),14,MUTED)
		if recent.is_empty(): label(entries,loc(ui,"История недоступна.","History unavailable."),14,MUTED)
		var known := 0
		var total := 0
		for e in recent:
			var d: Variant=delta(e)
			if number(d): known+=1; total+=int(d)
		label(entries,loc(ui,"Известные изменения: %d/%d · %s ELO","Recorded changes: %d/%d · %s ELO")%[known,recent.size(),signed(total) if known>0 else "—"],16,delta_color(total) if known>0 else MUTED)
		var table := GridContainer.new()
		table.columns=4
		table.add_theme_constant_override("h_separation",10)
		table.add_theme_constant_override("v_separation",4)
		entries.add_child(table)
		for i in range(4):
			var heading := label(table,[loc(ui,"День · Карта · Счёт","Day · Map · Score"),loc(ui,"До","Before"),loc(ui,"После","After"),"Δ ELO"][i],13,MUTED)
			heading.custom_minimum_size.x=80 if i>0 else 240
			heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL if i==0 else Control.SIZE_FILL
			heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if i>0 else HORIZONTAL_ALIGNMENT_LEFT
		for i in range(recent.size()-1,-1,-1):
			var e: Dictionary=recent[i]
			var d: Variant=delta(e)
			var day := str(int(e["day"])) if number(e.get("day")) else "—"
			var before := str(int(e["elo_before"])) if number(e.get("elo_before")) else "—"
			var after := str(int(e["elo_after"])) if number(e.get("elo_after")) else "—"
			var texts := ["%s   ·   %s   ·   %s"%[day,str(e.get("map","—")),str(e.get("score","—"))],before,after,signed(d)]
			for j in range(4):
				var cell := label(table,texts[j],14,delta_color(d) if j==3 else WHITE)
				cell.custom_minimum_size=Vector2(80 if j>0 else 240,23)
				cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL if j==0 else Control.SIZE_FILL
				cell.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if j>0 else HORIZONTAL_ALIGNMENT_LEFT

	var pick := selector(ui,parent,board,id,update)
	pick.name="MatchEloHistoryPlayer"
	parent.add_child(entries)
	update.call(id)
