extends VBoxContainer
const BG:=Color("#100f19")
const CARD:=Color("#1b1929")
const EDGE:=Color("#3c3852")
const INK:=Color("#eef0f5")
const DIM:=Color("#b5b2ca")
const GREEN:=Color("#63e4bf")
const AMBER:=Color("#eab875")
const RED:=Color("#ff7d98")
var ru:=true

static func snapshot(s: Dictionary,day: int) -> Dictionary:
	var done:=maxi(0,int(s.get("completed",0)))+maxi(0,int(s.get("npc_completed",0)))
	var failed:=maxi(0,int(s.get("cancelled",0)))+maxi(0,int(s.get("npc_failed",0)))
	var diag: Dictionary=s.get("outcome_diagnostics",{})
	for bucket in ["player","npc"]:
		failed=maxi(0,failed-int(diag.get(bucket,{}).get("reasons",{}).get("SERVICE_REMOVED",0)))
	var pending:=0
	var priority:=0
	for order in s.get("posted",{}).values():
		if str(order.get("kind",""))!="BOOST" or int(order.get("search_deadline",order.get("deadline",0)))<day: continue
		pending+=1
		if str(order.get("preferred_worker",""))=="you" and day<int(order.get("preferred_until",0)): priority+=1
	var active: int=int(s.get("npc_active",{}).size())+int(not s.get("active",{}).is_empty())
	var total:=done+failed
	return {"done":done,"failed":failed,"closed":total,"percent":roundi(100.0*done/total) if total>0 else -1,"pending":pending,"priority":priority,"active":active}

func _t(a: String,b: String) -> String:
	return a if ru else b

func _label(parent: Control,content: String,points: int,ink: Color=INK) -> Label:
	var node:=Label.new()
	node.text=content
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",ink)
	parent.add_child(node)
	return node

func _style(bg: Color,stroke: Color,radius: int=8) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

func _cell(parent: Control,title: String,value: String,description: String,ink: Color) -> void:
	var panel:=PanelContainer.new()
	panel.custom_minimum_size.x=140
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",_style(CARD,EDGE))
	parent.add_child(panel)
	var margin:=MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,12)
	panel.add_child(margin)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",4)
	margin.add_child(v)
	_label(v,title,11,DIM)
	_label(v,value,26,ink)
	_label(v,description,11,DIM)

func setup(s: Dictionary,day: int,language: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	name="DarknetMarketStatus"
	ru=language=="ru"
	add_theme_constant_override("separation",8)
	var m:=snapshot(s,day)
	_label(self,_t("СОСТОЯНИЕ РЫНКА","MARKET STATUS"),12,DIM)
	var cards:=GridContainer.new()
	cards.name="DarknetMarketGrid"
	cards.add_theme_constant_override("h_separation",8)
	cards.add_theme_constant_override("v_separation",8)
	add_child(cards)
	var resize_grid:=func():
		if is_instance_valid(cards) and cards.get_parent()==self:
			cards.columns=4 if size.x>=760.0 else (2 if size.x>=320.0 else 1)
	resized.connect(resize_grid)
	cards.tree_exiting.connect(func():
		if resized.is_connected(resize_grid): resized.disconnect(resize_grid))
	resize_grid.call()
	_cell(cards,_t("УСПЕШНОСТЬ","COMPLETION"),"%d%%"%int(m["percent"]) if int(m["percent"])>=0 else "—",_t("по закрытым заказам","closed contracts"),GREEN if int(m["percent"])>=50 else AMBER)
	_cell(cards,_t("В РАБОТЕ","IN PROGRESS"),str(m["active"]),_t("действующих договоров","active contracts"),INK)
	_cell(cards,_t("НА БИРЖЕ","OPEN ORDERS"),str(m["pending"]),_t("ожидают исполнителя","awaiting executor"),INK)
	_cell(cards,_t("ЛИЧНЫЕ ЗАЯВКИ","PRIORITY OFFERS"),str(m["priority"]),_t("для твоего профиля","for your profile"),GREEN if int(m["priority"])>0 else DIM)
	if int(m["closed"])>0:
		var bar:=ProgressBar.new()
		bar.name="DarknetActualCompletion"
		bar.max_value=int(m["closed"])
		bar.value=int(m["done"])
		bar.show_percentage=false
		bar.custom_minimum_size.y=10
		bar.add_theme_stylebox_override("background",_style(RED,RED,4))
		bar.add_theme_stylebox_override("fill",_style(GREEN,GREEN,4))
		add_child(bar)
		_label(self,_t("Выполнено %d · сорвано %d · игрок и NPC","Completed %d · failed %d · player and NPCs")%[m["done"],m["failed"]],12,DIM)
	else:
		_label(self,_t("Пока нет закрытых договоров. Статистика появится после первых сделок.","No closed contracts yet. Statistics appear after the first settlements."),12,DIM)
	_label(self,_t("Это фактические результаты рынка, не прогноз. Незакрытые заявки не входят в процент.","Actual market outcomes, not a forecast. Open orders are excluded from the rate."),11,DIM)
