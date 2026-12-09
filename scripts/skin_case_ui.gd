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
	add_theme_constant_override("separation",10)
	add_child(_label(loc("КЕЙСЫ / КОЛЛЕКЦИИ","CASES / COLLECTIONS"),23,ACCENT))
	add_child(_label(loc("Только игровые доллары. Цена выше среднего выпадения; прибыль не гарантирована.","Career money only. Price exceeds average drop value; no guaranteed profit."),13))
	picker=OptionButton.new()
	picker.name="SkinCasePicker"
	for i in range(3): picker.add_item(Cases.LABELS[i] if host.ui_language=="ru" else Cases.LABELS_EN[i])
	picker.item_selected.connect(_select)
	add_child(picker)
	cost_label=_label("",16,ACCENT)
	add_child(cost_label)
	add_child(_label(loc("Обычный 80% · Запрещённый 16% · Засекреченный 3,2% · Тайный 0,6% · Особый 0,2%","Common 80% · Restricted 16% · Classified 3.2% · Covert 0.6% · Special 0.2%"),12,Color("#a5b5c5")))
	add_child(_label(loc("Дубликат автоматически продаётся рынку по 95% текущей цены. Нельзя вывести деньги из игры.","Duplicates are sold to the exchange for 95% of the current quote. No cash-out."),12,Color("#a5b5c5")))
	reel=Control.new()
	reel.custom_minimum_size=Vector2(0,142)
	reel.clip_contents=true
	reel.resized.connect(_center_last)
	add_child(reel)
	var bg := ColorRect.new()
	bg.color=Color("#151a23")
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	reel.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip=HBoxContainer.new()
	strip.add_theme_constant_override("separation",8)
	reel.add_child(strip)
	var marker := ColorRect.new()
	marker.color=ACCENT
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	reel.add_child(marker)
	marker.anchor_left=0.5
	marker.anchor_right=0.5
	marker.anchor_bottom=1.0
	marker.offset_left=-1
	marker.offset_right=1
	result_label=_label("",16)
	add_child(result_label)
	var actions := HFlowContainer.new()
	add_child(actions)
	open_button=Button.new()
	open_button.name="SkinCaseOpen"
	open_button.custom_minimum_size=Vector2(220,40)
	open_button.pressed.connect(_confirm)
	actions.add_child(open_button)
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
	last=host.career.get("skin_market",{}).get("case_last",{}).duplicate(true)
	if not last.is_empty():
		winning_card=_card(str(last["id"]),true)
		strip.add_child(winning_card)
		_center_last.call_deferred()
	_update()
	_preview()
	_show_last()

func _center_last() -> void:
	if not busy and is_instance_valid(winning_card):
		strip.position.x=_target()

func _target() -> float:
	if not is_instance_valid(winning_card): return 0.0
	return reel.size.x*0.5-winning_card.position.x-winning_card.size.x*0.5

func _select(index: int) -> void:
	if busy: return
	choice=index
	_update()
	_preview()

func _update() -> void:
	var s: Dictionary=host.career.get("skin_market",{})
	var price := Cases.price(s,choice)
	cost_label.text=loc("Цена $%d · Осталось открытий сегодня: %d / %d · NPC открыли: %d","Price $%d · Openings left today: %d / %d · NPC openings: %d")%[price,Cases.remaining(host.career),Cases.MAX_DAILY,int(s.get("case_npc",0))]
	open_button.text=loc("Открыть за $%d","Open for $%d")%price
	open_button.disabled=busy or not page_ui.owns() or not page_ui._peer_allowed() or Cases.remaining(host.career)<=0 or Market.wallet(host.career)<price or s.get("own",[]).size()>=Cases.MAX_ITEMS or price<=0
	picker.disabled=busy
	skip_button.visible=busy

func _card(id: String,wide: bool = false) -> PanelContainer:
	var row := Market.item(id)
	var panel := PanelContainer.new()
	panel.custom_minimum_size=Vector2(140 if wide else 105,128 if wide else 110)
	panel.add_theme_stylebox_override("panel",SharedUI.surface(Color("#222937"),Color(str(row.get("color","#64748b"))),6))
	var col := VBoxContainer.new()
	panel.add_child(col)
	var image := TextureRect.new()
	image.texture=page_ui._skin_texture(id)
	image.custom_minimum_size=Vector2(0,70 if wide else 50)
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
	var id := str(last["id"])
	var name_label := str(Market.item(id).get("name",id))
	result_label.text=loc("Выпало: %s · Стоимость на момент открытия $%d · Цена кейса $%d","Received: %s · Value at opening $%d · Case price $%d")%[name_label,int(last.get("value",0)),int(last["cost"])]
	if bool(last.get("duplicate",false)):
		result_label.text+=loc(" · Дубликат продан за $%d"," · Duplicate sold for $%d")%int(last["payout"])
	else: result_label.text+=loc(" · Получен в инвентарь"," · Added to inventory")

func _confirm() -> void:
	if busy or not page_ui.owns() or not page_ui._peer_allowed(): return
	host._pause_clock(false)
	confirmed_index=choice
	confirmed_price=Cases.price(host.career.get("skin_market",{}),choice)
	confirmation.dialog_text=loc("Потратить $%d игровых денег на одно открытие? Результат случайный.","Spend $%d of career money on one random opening?")%confirmed_price
	confirmation.popup_centered()

func _cancel_confirmation() -> void:
	confirmed_index=-1
	confirmed_price=0

func _open() -> void:
	if busy or confirmed_index<0 or confirmed_price<=0: return
	var index := confirmed_index
	var expected := confirmed_price
	_cancel_confirmation()
	if not page_ui.owns() or not page_ui._peer_allowed(): return
	var market := Market.state(host.career)
	var before := {}
	for key in ["own","stock","flow","case_minted","case_last","player_history"]: before[key]=market[key].duplicate(true)
	for key in ["treasury","case_total","case_npc","case_spent","case_player_day","case_player_count","case_player_total","case_player_spent"]: before[key]=market[key]
	var cash := Market.wallet(host.career)
	var result := Cases.open_player(host.career,index,expected)
	if result.is_empty():
		result_label.text=loc("Открытие недоступно. Проверь баланс, цену и дневной лимит.","Opening unavailable. Check balance, price and daily limit.")
		_update()
		return
	if not host.get_node("/root/SaveManager").save_career(host.career):
		for key in before: market[key]=before[key]
		host.career["pro_career"]["balance"]=cash
		result_label.text=loc("Не удалось сохранить. Деньги возвращены.","Save failed. Money restored.")
		_update()
		return
	last=result
	if is_instance_valid(host.browser_shell): host.browser_shell.refresh_status()
	busy=true
	_update()
	result_label.text=loc("Результат сохранён. Открытие…","Result saved. Revealing…")
	_animate()

func _animate() -> void:
	for child in strip.get_children():
		strip.remove_child(child)
		child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Decorative tiles use the same distribution as actual drops; they never
	# influence the recorded outcome or imply an increased chance of rare loot.
	winning_card=null
	for i in range(17):
		var id := str(last["id"]) if i==12 else str(Cases._roll(int(last["case"]),rng)["id"])
		var card := _card(id,true)
		strip.add_child(card)
		if i==12: winning_card=card
	strip.position=Vector2.ZERO
	await get_tree().process_frame
	if not is_inside_tree() or not busy: return
	reveal_target=_target()
	animation=create_tween()
	animation.tween_property(strip,"position:x",reveal_target,2.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.finished.connect(_finish)

func _finish() -> void:
	if not busy: return
	if animation!=null and animation.is_valid(): animation.kill()
	strip.position.x=_target()
	busy=false
	_show_last()
	_update()
	if page_ui.embedded and is_instance_valid(page_ui.wallet_value):
		page_ui.wallet_value.text="$%d"%Market.wallet(host.career)
		page_ui.collection_value.text="$%d"%Market.value(Market.inventory(host.career,page_ui.person),host.career)
