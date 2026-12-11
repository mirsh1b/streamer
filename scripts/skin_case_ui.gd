extends VBoxContainer
# The reel is only a cosmetic presentation of a saved result. No second draw.
const Cases = preload("res://scripts/skin_cases.gd")
const Market = preload("res://scripts/skin_market.gd")
const SharedUI = preload("res://scripts/interface_ui.gd")
const ACCENT := Color("#b9f447")
var host
var page_ui
var choice := 0
var reel: Control
var strip: HBoxContainer
var result_label: Label
var cost_label: Label
var open_button: Button
var picker: OptionButton
var skip_button: Button
var animation: Tween
var busy := false
var last: Dictionary = {}
var confirmation: ConfirmationDialog
var confirmed_price := 0
var confirmed_index := -1
var winning_card: Control
var reveal_target := 0.0
var preview_list: HFlowContainer
var triple_button: Button
var odds_label: Label
var case_cards: Array[Button]=[]
var case_prices: Array[Label]=[]
var batch: Array=[]
var confirmed_count := 0
var confirmed_uid := ""
var extra_box: HBoxContainer
var reels_box: HBoxContainer
var reel_marker: ColorRect
var extra_tracks: Array=[]
const ART_PATH := "res://assets/cases/case_art.webp"

func loc(ru: String,en: String) -> String:
	return page_ui.loc(ru,en)

func _label(text: String,font_size: int,color: Color = Color("#e5edf6")) -> Label:
	var l := Label.new()
	l.text=text
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	return l

func setup(ui: Control,page: Control) -> void:
	host=ui
	page_ui=page
	name="SkinCasesPanel"
	add_theme_constant_override("separation",7)
	add_child(_label(loc("Только игровые доллары. Цена выше среднего выпадения; прибыль не гарантирована.","Career money only. Price exceeds average drop value; no guaranteed profit."),13))
	picker=OptionButton.new()
	picker.name="SkinCasePicker"
	for i in range(3): picker.add_item(Cases.LABELS[i] if host.ui_language=="ru" else Cases.LABELS_EN[i])
	picker.item_selected.connect(_select)
	add_child(picker)
	picker.hide()
	_build_cases()
	cost_label=_label("",16,ACCENT)
	add_child(cost_label)
	odds_label=_label("",12,Color("#a5b5c5"))
	add_child(odds_label)
	add_child(_label(loc("Дубликат автоматически продаётся рынку по 95% текущей цены. Нельзя вывести деньги из игры.","Duplicates are sold to the exchange for 95% of the current quote. No cash-out."),12,Color("#a5b5c5")))
	reels_box=HBoxContainer.new()
	reels_box.add_theme_constant_override("separation",8)
	reels_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_child(reels_box)
	reel=Control.new()
	reel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	reel.custom_minimum_size=Vector2(0,126)
	reel.clip_contents=true
	reel.resized.connect(_center_last)
	reels_box.add_child(reel)
	var bg := ColorRect.new()
	bg.color=Color("#151a23")
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	reel.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip=HBoxContainer.new()
	strip.add_theme_constant_override("separation",8)
	reel.add_child(strip)
	_add_edge_fade(reel)
	var marker := ColorRect.new()
	reel_marker=marker
	marker.color=Color(Cases.COLORS[choice])
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	reel.add_child(marker)
	marker.anchor_left=0.5
	marker.anchor_right=0.5
	marker.anchor_bottom=1.0
	marker.offset_left=-1
	marker.offset_right=1
	extra_box=HBoxContainer.new()
	extra_box.add_theme_constant_override("separation",8)
	extra_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	extra_box.size_flags_stretch_ratio=2.0
	reels_box.add_child(extra_box)
	extra_box.hide()
	result_label=_label("",16)
	add_child(result_label)
	var actions := HFlowContainer.new()
	add_child(actions)
	open_button=Button.new()
	open_button.name="SkinCaseOpen"
	open_button.custom_minimum_size=Vector2(176,36)
	page_ui._style_market_action(open_button,true,6,7)
	open_button.pressed.connect(_confirm.bind(1))
	actions.add_child(open_button)
	triple_button=Button.new()
	triple_button.name="SkinCaseOpenTriple"
	triple_button.custom_minimum_size=Vector2(176,36)
	triple_button.pressed.connect(_confirm.bind(3))
	actions.add_child(triple_button)
	move_child(actions,reels_box.get_index())
	skip_button=Button.new()
	skip_button.text=loc("Пропустить анимацию","Skip animation")
	skip_button.pressed.connect(_finish)
	actions.add_child(skip_button)
	add_child(_label(loc("Примеры содержимого по редкости","Example contents by rarity"),14))
	preview_list=HFlowContainer.new()
	preview_list.add_theme_constant_override("h_separation",6)
	preview_list.add_theme_constant_override("v_separation",6)
	add_child(preview_list)
	confirmation=ConfirmationDialog.new()
	confirmation.title=loc("Подтверждение открытия","Confirm opening")
	confirmation.ok_button_text=loc("Открыть","Open")
	confirmation.cancel_button_text=loc("Отмена","Cancel")
	confirmation.confirmed.connect(_open)
	confirmation.canceled.connect(_cancel_confirmation)
	add_child(confirmation)
	batch=Cases.account_results(host.career).duplicate(true)
	last=batch[-1] if not batch.is_empty() else {}
	if batch.is_empty() and not last.is_empty(): batch=[last]
	if not batch.is_empty(): _populate_tracks(false)
	_update()
	_preview()
	_show_last()

func _center_last() -> void:
	if busy: return
	if is_instance_valid(winning_card): strip.position.x=_target()
	for track in extra_tracks:
		var lane: Control=track["reel"]
		var belt: HBoxContainer=track["strip"]
		var winner: Control=track["winner"]
		if is_instance_valid(winner): belt.position.x=lane.size.x*0.5-winner.position.x-winner.size.x*0.5

func _target() -> float:
	if not is_instance_valid(winning_card): return 0.0
	return reel.size.x*0.5-winning_card.position.x-winning_card.size.x*0.5

func _select(index: int) -> void:
	if busy: return
	choice=index
	picker.select(index)
	_update()
	_preview()

func _update() -> void:
	var s: Dictionary=host.career.get("skin_market",{})
	var price := Cases.price(s,choice)
	cost_label.text=loc("Цена $%d · Осталось открытий сегодня: %d / %d · NPC открыли: %d","Price $%d · Openings left today: %d / %d · NPC openings: %d")%[price,Cases.remaining(host.career),Cases.MAX_DAILY,int(s.get("case_npc",0))]
	open_button.text=loc("Открыть ×1 · $%d","Open ×1 · $%d")%price
	open_button.tooltip_text=open_button.text
	triple_button.text=loc("Открыть ×3 · $%d","Open ×3 · $%d")%(price*3)
	var odds: Array=Cases.ODDS[choice]
	odds_label.text=loc("Обычный %.2f%% · Запрещённый %.2f%% · Засекреченный %.2f%% · Тайный %.2f%% · Особый %.2f%%","Common %.2f%% · Restricted %.2f%% · Classified %.2f%% · Covert %.2f%% · Special %.2f%%")%[float(odds[0])/100.0,float(odds[1])/100.0,float(odds[2])/100.0,float(odds[3])/100.0,float(odds[4])/100.0]
	odds_label.text+="\n"+loc("Средняя стоимость предмета: $%d · Шанс получить предмет дешевле кейса: %.1f%%","Average drop value $%d · Chance of drop worth less than case %.1f%%")%[roundi(Cases.expected_value(s,choice)),Cases.loss_probability(s,choice)*100.0]
	for i in range(case_cards.size()):
		case_prices[i].text="$%d"%Cases.price(s,i)
		case_cards[i].disabled=busy
		var tint := Color(Cases.COLORS[i])
		var skin := SharedUI.surface(Color("#151b24").lerp(tint,0.12 if i==choice else 0.03),tint if i==choice else Color("#344051"),8)
		skin.border_width_top=3 if i==choice else 1
		case_cards[i].add_theme_stylebox_override("normal",skin)
		case_cards[i].add_theme_stylebox_override("hover",SharedUI.surface(Color("#242b38"),tint,8))
	open_button.disabled=busy or not page_ui._cases_allowed() or Cases.remaining(host.career)<=0 or Market.wallet(host.career)<price or Cases.account_inventory(host.career).size()>=Cases.MAX_ITEMS or price<=0
	triple_button.disabled=open_button.disabled or Cases.remaining(host.career)<3 or Market.wallet(host.career)<price*3 or Cases.account_inventory(host.career).size()+3>Cases.MAX_ITEMS
	picker.disabled=busy
	skip_button.visible=busy

func _card(id: String,wide: bool = false) -> PanelContainer:
	var row := Market.item(id)
	var panel := PanelContainer.new()
	panel.custom_minimum_size=Vector2(126 if wide else 106,110 if wide else 96)
	panel.add_theme_stylebox_override("panel",SharedUI.surface(Color("#222937"),Color(str(row.get("color","#64748b"))),6))
	var col := VBoxContainer.new()
	panel.add_child(col)
	var image := TextureRect.new()
	image.texture=page_ui._skin_texture(id)
	image.custom_minimum_size=Vector2(0,58 if wide else 42)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(image)
	var name_label := _label(str(row.get("name",id)),11)
	name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	col.add_child(name_label)
	col.add_child(_label("$%d"%Market.price(host.career,id),13,ACCENT))
	return panel

func _preview() -> void:
	for child in preview_list.get_children():
		preview_list.remove_child(child)
		child.queue_free()
	for tier in range(5):
		var ids := Cases.pool(choice,tier)
		if ids.is_empty(): continue
		var panel := _card(str(ids[floori(float(ids.size())/2.0)]))
		panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		preview_list.add_child(panel)

func _show_last() -> void:
	if last.is_empty():
		result_label.text=loc("Предмет появится здесь после открытия.","Your item will appear here after opening.")
		return
	var lines: PackedStringArray=[]
	var spent := 0
	var returned := 0
	for result in batch:
		var id := str(result["id"])
		var value := int(result.get("payout",0)) if bool(result.get("duplicate",false)) else int(result.get("value",0))
		spent+=int(result["cost"])
		returned+=value
		lines.append(loc("Выпало: %s · $%d","Received: %s · $%d")%[str(Market.item(id).get("name",id)),value]+(loc(" · Дубликат продан"," · Duplicate sold") if bool(result.get("duplicate",false)) else loc(" · В инвентарь"," · To inventory")))
	lines.append(loc("Потрачено: $%d · Получено деньгами и предметами: $%d · Разница: %+d $","Spent $%d · Cash and item value $%d · Estimated difference %+d $")%[spent,returned,returned-spent])
	result_label.text="\n".join(lines)
	result_label.add_theme_color_override("font_color",ACCENT if returned>=spent else Color("#e5edf6"))

func _confirm(count: int = 1) -> void:
	if busy or not page_ui._cases_allowed() or count not in [1,3]: return
	if Cases.remaining(host.career)<count: return
	host._pause_clock(false)
	confirmed_uid=Cases.account_uid(host.career)
	confirmed_index=choice
	confirmed_count=count
	confirmed_price=Cases.price(host.career.get("skin_market",{}),choice)*count
	confirmation.dialog_text=loc("Открыть %d × %s за $%d игровых денег? Результаты случайные.","Open %d × %s for $%d career money? Results are random.")%[count,Cases.LABELS[choice],confirmed_price]
	confirmation.popup_centered()

func _cancel_confirmation() -> void:
	confirmed_index=-1
	confirmed_price=0
	confirmed_count=0
	confirmed_uid=""

func _open() -> void:
	if busy or confirmed_index<0 or confirmed_price<=0: return
	var index := confirmed_index
	var expected := confirmed_price
	var count := confirmed_count
	var uid := confirmed_uid
	_cancel_confirmation()
	if uid!=Cases.account_uid(host.career): return
	if not page_ui._cases_allowed(): return
	var market := Market.state(host.career)
	Cases.account_inventory(host.career)
	var before := {}
	for key in ["own","stock","flow","case_minted","case_last","case_last_batch","player_history"]: before[key]=market[key].duplicate(true)
	for key in ["treasury","case_total","case_npc","case_spent","case_player_day","case_player_count","case_player_total","case_player_spent"]: before[key]=market[key]
	for key in ["account_items","account_case_results"]: before[key]=market.get(key,{}).duplicate(true)
	var cash := Market.wallet(host.career)
	var results := Cases.open_batch(host.career,index,count,expected)
	if results.is_empty():
		result_label.text=loc("Открытие недоступно. Проверь баланс, цену и дневной лимит.","Opening unavailable. Check balance, price and daily limit.")
		_update()
		return
	if not host.get_node("/root/SaveManager").stage_career(host.career):
		for key in before: market[key]=before[key]
		host.career["pro_career"]["balance"]=cash
		result_label.text=loc("Не удалось сохранить. Деньги возвращены.","Save failed. Money restored.")
		_update()
		return
	batch=results
	last=results[-1]
	if is_instance_valid(host.browser_shell): host.browser_shell.refresh_status()
	busy=true
	_update()
	result_label.text=loc("Результат получен. Открытие…","Result received. Revealing…")
	_animate()


func _build_cases() -> void:
	var cards := HFlowContainer.new()
	cards.add_theme_constant_override("h_separation",10)
	cards.add_theme_constant_override("v_separation",8)
	add_child(cards)
	var art: Texture2D=load(ART_PATH) as Texture2D if ResourceLoader.exists(ART_PATH) else null
	for i in range(3):
		var button := Button.new()
		button.name="SkinCaseCard_%d"%i
		button.custom_minimum_size=Vector2(156,139)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select.bind(i))
		cards.add_child(button)
		case_cards.append(button)
		var col := VBoxContainer.new()
		col.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(col)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.offset_left=8
		col.offset_right=-8
		col.offset_top=5
		col.offset_bottom=-5
		var picture := TextureRect.new()
		picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
		picture.custom_minimum_size.y=84
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if art!=null:
			var atlas := AtlasTexture.new()
			atlas.atlas=art
			atlas.region=Rect2(float(art.get_width())*i/3.0,art.get_height()*0.13,float(art.get_width())/3.0,art.get_height()*0.75)
			atlas.filter_clip=true
			picture.texture=atlas
		col.add_child(picture)
		var title := _label(Cases.LABELS[i] if host.ui_language=="ru" else Cases.LABELS_EN[i],14,Color(Cases.COLORS[i]))
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.mouse_filter=Control.MOUSE_FILTER_IGNORE
		col.add_child(title)
		var amount := _label("",16,Color("#e5edf6"))
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		amount.mouse_filter=Control.MOUSE_FILTER_IGNORE
		col.add_child(amount)
		case_prices.append(amount)

func _new_lane(case_index: int) -> Dictionary:
	var lane := Control.new()
	lane.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lane.custom_minimum_size=Vector2(0,126)
	lane.clip_contents=true
	extra_box.add_child(lane)
	var bg := ColorRect.new()
	bg.color=Color("#151a23")
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lane.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var belt := HBoxContainer.new()
	belt.add_theme_constant_override("separation",8)
	lane.add_child(belt)
	_add_edge_fade(lane)
	var marker := ColorRect.new()
	marker.color=Color(Cases.COLORS[case_index])
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lane.add_child(marker)
	marker.anchor_left=0.5
	marker.anchor_right=0.5
	marker.anchor_bottom=1.0
	marker.offset_left=-1
	marker.offset_right=1
	lane.resized.connect(_center_last)
	return {"reel":lane,"strip":belt,"winner":null}

func _populate_tracks(animated: bool) -> void:
	for child in strip.get_children():
		strip.remove_child(child)
		child.queue_free()
	for child in extra_box.get_children():
		extra_box.remove_child(child)
		child.queue_free()
	extra_tracks.clear()
	extra_box.visible=batch.size()>1
	winning_card=null
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(batch.size()):
		var result: Dictionary=batch[i]
		var track: Dictionary={"reel":reel,"strip":strip,"winner":null} if i==0 else _new_lane(int(result["case"]))
		if i==0: reel_marker.color=Color(Cases.COLORS[int(result["case"])])
		var belt: HBoxContainer=track["strip"]
		belt.position=Vector2.ZERO
		for j in range(17 if animated else 1):
			var is_winner := j==12 or not animated
			var id := str(result["id"]) if is_winner else str(Cases._roll(int(result["case"]),rng)["id"])
			var card := _card(id,true)
			belt.add_child(card)
			if is_winner:
				track["winner"]=card
				card.name="CaseResult_%d"%i
				var emphasis := SharedUI.surface(Color("#293241"),Color(str(Market.item(id).get("color","#64748b"))),6)
				emphasis.set_border_width_all(2)
				card.add_theme_stylebox_override("panel",emphasis)
		if i==0: winning_card=track["winner"]
		else: extra_tracks.append(track)
	_center_last.call_deferred()

func _animate() -> void:
	_populate_tracks(true)
	await get_tree().process_frame
	if not is_inside_tree() or not busy: return
	await get_tree().process_frame
	if not is_inside_tree() or not busy: return
	_scroll_to(reels_box)
	reveal_target=_target()
	animation=create_tween().set_parallel(true)
	animation.tween_property(strip,"position:x",reveal_target,2.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in range(extra_tracks.size()):
		var track: Dictionary=extra_tracks[i]
		var lane: Control=track["reel"]
		var belt: HBoxContainer=track["strip"]
		var winner: Control=track["winner"]
		var target := lane.size.x*0.5-winner.position.x-winner.size.x*0.5
		animation.tween_property(belt,"position:x",target,2.4+0.25*float(i+1)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.finished.connect(_finish)

func _finish() -> void:
	if not busy: return
	if animation!=null and animation.is_valid(): animation.kill()
	busy=false
	_center_last()
	_center_last.call_deferred()
	_show_last()
	_update()
	_scroll_to(result_label)
	if page_ui.embedded and is_instance_valid(page_ui.wallet_value):
		page_ui.wallet_value.text="$%d"%Market.wallet(host.career)
		page_ui.collection_value.text="$%d"%Market.value(Market.inventory(host.career,page_ui.person),host.career)

func _scroll_to(target: Control) -> void:
	var ancestor := get_parent()
	while ancestor!=null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible.call_deferred(target)
			return
		ancestor=ancestor.get_parent()

func _add_edge_fade(lane: Control) -> void:
	var gradient := Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.12,0.88,1.0])
	gradient.colors=PackedColorArray([Color("#151a23"),Color(0.08,0.10,0.14,0),Color(0.08,0.10,0.14,0),Color("#151a23")])
	var texture := GradientTexture2D.new()
	texture.gradient=gradient
	texture.width=256
	texture.height=4
	var edge := TextureRect.new()
	edge.texture=texture
	edge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lane.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
