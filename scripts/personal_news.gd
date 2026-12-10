extends RefCounted
const Art = preload("res://scripts/visual_assets.gd")
const MailUI = preload("res://scripts/player_mail_ui.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Event = preload("res://scripts/news_event_snapshot.gd")
const MatchBoard = preload("res://scripts/news_match_scoreboard.gd")
const LIMIT := 60
const ORANGE := Color("#ff954c")
const GREEN := Color("#98dd91")

const Data = preload("res://scripts/personal_news_data.gd")
const Design = preload("res://scripts/cyber_design.gd")
const PAGE_SIZE := 8

static func _dict(value: Variant) -> Dictionary:
	return Data._dict(value)

static func _array(value: Variant) -> Array:
	return Data._array(value)

static func primary(c: Dictionary) -> Dictionary:
	return Data.primary(c)

static func collect(c: Dictionary, category: String = "ALL") -> Array:
	return Data.collect(c,category)

static func _t(ui, ru: String, en: String) -> String:
	return ru if ui.ui_language == "ru" else en

static func _title(ui, row: Dictionary) -> String:
	var m: Dictionary = row["data"]
	match row["source"]:
		"MATCH":
			if int(row["milestone"]) > 0: return _t(ui,"Рубеж %d ELO преодолён","%d ELO milestone reached")%int(row["milestone"])
			if int(m["kills"]) >= 30: return _t(ui,"%d убийств в матче FACEIT","%d kills in a FACEIT match")%int(m["kills"])
			if int(m["number"]) == 1: return _t(ui,"Первый матч FACEIT","First FACEIT match")
			return _t(ui,"Победа на FACEIT","FACEIT victory") if bool(m.get("won",false)) else _t(ui,"Матч FACEIT завершён","FACEIT match completed")
		"NPC_MATCH": return _t(ui,"%s набил %d убийств на FACEIT","%s dropped %d kills on FACEIT")%[row["person"],int(m["kills"])]
		"DM": return _t(ui,"Встречи на DM: %s","DM encounters: %s")%str(row["person"])
		"MUSEUM":
			var titles := {"FIRST_CONTRACT":["Первый профессиональный контракт","First pro contract"],"FIRST_TROPHY":["Первый командный трофей","First team trophy"],"FIRST_PRO_WIN":["Первая победа над про на FACEIT","First FACEIT win against a pro"],"WORLD_TOP20":["В топ-20 мира","World Top 20"],"MILLION":["Первый миллион заработан","First million earned"],"MAJOR":["Дебют на Major","Major debut"]}
			var pair: Array = titles.get(m.get("kind",""),["Достижение","Achievement"])
			return _t(ui,pair[0],pair[1])
		"RIVAL":
			var titles := {"REVENGE":["Реванш против %s","Revenge against %s"],"RESPECT":["%s отметил твою игру","%s acknowledged your play"],"TEASE":["%s подколол тебя после матча","%s teased you after the match"],"FAMILIAR":["Снова встретились с %s","Another encounter with %s"]}
			var pair: Array = titles.get(m.get("remark",""),["Матч против %s","Match against %s"])
			return _t(ui,pair[0],pair[1])%str(row["person"])
		"YEAR": return _t(ui,"%s — #%d в итогах %d года","%s — #%d in the %d rankings")%[m["name"],int(m["rank"]),int(m["year"])]
		"CUP": return _t(ui,"Твой трофей: %s","Your trophy: %s")%str(m["name"]) if bool(m.get("personal_win",false)) else _t(ui,"%s выиграла %s","%s won %s")%[m["champion"],m["name"]]
		"MAIL": return MailUI.subject(ui,m)
		"TRANSFER":
			var person := str(row["person"])
			match str(m["kind"]):
				"SIGN": return _t(ui,"%s подписал контракт","%s signed a contract")%person
				"TRANSFER": return _t(ui,"%s сменил команду","%s transferred")%person
				"RELEASE": return _t(ui,"%s покинул команду","%s left the team")%person
				"RENEW": return _t(ui,"%s продлил контракт","%s renewed their contract")%person
				"RETIREMENT": return _t(ui,"%s завершил карьеру","%s retired")%person
	return UI.event_text(str(m.get("text","")),ui.ui_language)

static func _detail(ui, row: Dictionary) -> String:
	var m: Dictionary = row["data"]
	match row["source"]:
		"MATCH": return "%s · %s  |  %d/%d/%d  |  %+.0f ELO"%[m.get("map",""),m.get("score",""),int(m["kills"]),int(m.get("deaths",0)),int(m.get("assists",0)),float(m["delta"])]
		"NPC_MATCH": return "%s · %s  |  %d/%d/%d"%[m.get("map",""),m.get("score",""),int(m.get("kills",0)),int(m.get("deaths",0)),int(m.get("assists",0))]
		"DM": return _t(ui,"За все встречи: %d побед / %d поражений в дуэлях","All encounters: %d duel wins / %d losses")%[int(m.get("wins",0)),int(m.get("losses",0))]
		"MUSEUM": return str(m.get("detail",""))
		"RIVAL":
			var detail := "%s · %s"%[m.get("map",""),m.get("score","")]
			if bool(m.get("known",false)): detail += _t(ui," · Личные дуэли %d/%d"," · Head-to-head %d/%d")%[int(m.get("kills",0)),int(m.get("deaths",0))]
			return detail
		"YEAR": return _t(ui,"Средний рейтинг %.2f","Average rating %.2f")%float(m["rating"]) if m.has("rating") else ""
		"CUP":
			var detail := "%s · %s"%[m.get("tier",""),m.get("champion","")]
			if not str(m.get("mvp","")).is_empty(): detail += " · MVP %s (%.2f)"%[m["mvp"],float(m.get("rating",0.0))]
			return detail
		"MAIL":
			var detail := UI.event_text(str(m.get("detail","")),ui.ui_language)
			return MailUI.sender(ui,m) + (" · "+detail if not detail.is_empty() else "") + (_t(ui," · Исходное письмо больше не в ленте"," · Original mail no longer in feed") if bool(row.get("mail_missing",false)) else "")
		"TRANSFER":
			var origin := str(m.get("from",""))
			var destination := str(m.get("to",""))
			return _t(ui,"Бывшая команда: ","Former team: ")+origin if destination.is_empty() else "%s → %s"%[origin,destination]
	return ""

static func _category(ui, key: String) -> String:
	match key:
		"PERSONAL": return _t(ui,"МОЯ КАРЬЕРА","MY CAREER")
		"CONTACTS": return _t(ui,"ЗНАКОМЫЕ","CONTACTS")
		"SCENE": return _t(ui,"ПРО-СЦЕНА","PRO SCENE")
		"SAVED": return _t(ui,"СОХРАНЁННОЕ","SAVED")
		"UNREAD": return _t(ui,"НОВОЕ","UNREAD")
		"ARCHIVE": return _t(ui,"АРХИВ","ARCHIVE")
	return _t(ui,"ВСЕ","ALL")

static func _matches_query(row: Dictionary,ui,query: String) -> bool:
	var haystack := (_title(ui,row)+" "+_detail(ui,row)+" "+str(row.get("person",""))+" "+_category(ui,str(row["category"]))).to_lower()
	for term in query.to_lower().split(" ",false):
		if not haystack.contains(term): return false
	return true

static func _open_match_review(ui,row: Dictionary) -> void:
	if ui.match_busy or ui.activity_busy or ui.planner_running or not Data.can_review_match(ui.career,row): return
	ui._open_previous_room()
	if ui.active_page=="FACEIT" and ui.room_open: ui._select_page_section("ANALYSIS")

static func _open_mail(ui, id: int) -> void:
	if ui.match_busy or ui.activity_busy or ui.planner_running: return
	ui._open_career_page("INBOX")
	if ui.active_page == "INBOX": ui._mail_open(id)

static func _persist(ui) -> void:
	var saves := ui.get_node_or_null("/root/SaveManager") as Node
	var ok := saves != null and bool(saves.call("queue_social_save",ui.career))
	ui.set_meta("news_notice","" if ok else _t(ui,"Не удалось поставить сохранение новостей в очередь.","Could not queue news preferences for saving."))

static func _event_action(ui,row: Dictionary) -> String:
	match str(row["source"]):
		"MATCH","NPC_MATCH","RIVAL": return _t(ui,"Смотреть матч →","View match →")
		"CUP": return _t(ui,"Смотреть турнир →","View tournament →")
		"YEAR": return _t(ui,"Итоги года →","Year results →")
		"MUSEUM": return _t(ui,"Достижение →","Achievement →")
		"TRANSFER": return _t(ui,"Смотреть сделку →","View transfer →")
		"DM": return _t(ui,"История встреч →","View encounters →")
		"MAIL": return _t(ui,"Смотреть событие →","View event →")
	return _t(ui,"Смотреть событие →","View event →")

static func _event_line(ui,parent: Control,value: String,size: int=14) -> void:
	var label := Label.new()
	label.text=value
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",size)
	parent.add_child(label)

static func _event_table(parent: Control,headers: Array,rows: Array,height: int) -> void:
	var tree := Tree.new()
	tree.name="NewsEventTable"
	tree.columns=headers.size()
	tree.hide_root=true
	tree.column_titles_visible=true
	tree.custom_minimum_size.y=height
	for i in range(headers.size()):
		tree.set_column_title(i,str(headers[i]))
		tree.set_column_expand(i,i==0)
		tree.set_column_custom_minimum_width(i,150 if i==0 else 52)
	var head := tree.create_item()
	for values in rows:
		var item := tree.create_item(head)
		for i in range(values.size()): item.set_text(i,str(values[i]))
	parent.add_child(tree)

# Wrapped labels only have their real height after layout. Fit the window
# after two frames; measuring before popup overestimates text height.
static func _fit_match_dialog(dialog: Window,scroll: ScrollContainer,content: Control,max_height: float) -> void:
	var tree := dialog.get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(dialog) or not dialog.visible or not is_instance_valid(scroll) or not is_instance_valid(content): return
	scroll.custom_minimum_size.y=minf(content.get_combined_minimum_size().y+8.0,max_height)
	await tree.process_frame
	if not is_instance_valid(dialog) or not dialog.visible: return
	dialog.reset_size()
	dialog.move_to_center()

static func _read_story(ui,row: Dictionary) -> void:
	if ui.match_busy or ui.activity_busy or ui.planner_running: return
	var role_dialog := ui.get_node_or_null("PlayerRoleChoice") as Window
	if is_instance_valid(role_dialog) and role_dialog.visible: return
	var existing := ui.get_node_or_null("NewsEventDialog") as Window
	if is_instance_valid(existing):
		if existing.visible or not existing.is_queued_for_deletion(): return
		# Closed dialogs can remain children until the end of the frame.
		ui.remove_child(existing)
	Data.mark_read(ui.career,[row])
	_persist(ui)
	var dialog := AcceptDialog.new()
	dialog.name="NewsEventDialog"
	dialog.title=_t(ui,"Событие карьеры","Career event")
	dialog.theme=Design.page_theme()
	dialog.ok_button_text=_t(ui,"Назад к новостям","Back to news")
	var match_event := str(row["source"]) in ["MATCH","NPC_MATCH","RIVAL"]
	var viewport: Vector2=ui.get_viewport_rect().size
	var content_width := maxf(280.0,minf(1120.0 if match_event else 680.0,viewport.x-96.0))
	var scroll := ScrollContainer.new()
	scroll.name="NewsEventScroll"
	scroll.custom_minimum_size=Vector2(content_width,minf(410.0 if match_event and content_width>=800.0 else (560.0 if match_event else 490.0),maxf(220.0,viewport.y-120.0)))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",7)
	scroll.add_child(content)
	_event_line(ui,content,_title(ui,row),22)
	if int(row.get("day",0))>0: _event_line(ui,content,_t(ui,"День %d","Day %d")%int(row["day"]),12)
	_event_line(ui,content,_detail(ui,row),15)
	var m: Dictionary=row["data"]
	var source := str(row["source"])
	if source in ["MATCH","NPC_MATCH","RIVAL"]:
		var card := Event.match_card(_dict(m.get("news_match")))
		if card.is_empty() and Data.can_review_match(ui.career,row): card=Event.match_card(_dict(ui.career.get("last_match")))
		if card.is_empty() and source=="NPC_MATCH": card=Event.legacy_match(ui.career,row)
		if not card.is_empty():
			var focus := str(row.get("id","you")) if source=="NPC_MATCH" else "you"
			MatchBoard.build(ui,dialog,content,card,focus,content_width)
			_event_line(ui,content,_t(ui,"Сохранённая таблица завершённого матча. Журнал раундов доступен только для последнего собственного матча.","Recorded final scoreboard. Round log is available only for the latest personal match."),12)
		else:
			var stats := []
			var names := {"kills":_t(ui,"Убийства","Kills"),"deaths":_t(ui,"Смерти","Deaths"),"assists":_t(ui,"Помощь","Assists"),"rating":_t(ui,"Рейтинг","Rating"),"rounds":_t(ui,"Раунды","Rounds"),"adr":"ADR","headshots":_t(ui,"Хедшоты","Headshots"),"elo_delta":"ELO"}
			for key in names:
				if m.has(key): stats.append([names[key],m[key]])
			if not stats.is_empty(): _event_table(content,[_t(ui,"Показатель","Stat"),_t(ui,"Значение","Value")],stats,mini(220,35+stats.size()*24))
			_event_line(ui,content,_t(ui,"Старое событие: сохранён только индивидуальный результат. Полная таблица недоступна.","Legacy event: only the individual result was retained. Full scoreboard unavailable."),12)
	elif source=="CUP":
		_event_line(ui,content,_t(ui,"Чемпион: %s · Финалист: %s","Champion: %s · Runner-up: %s")%[m.get("champion","—"),m.get("runner_up","—")])
		var series := Event.cup_card({"matches":m.get("series",[])})
		if series.is_empty():
			for raw in _array(_dict(ui.career.get("tournaments")).get("archive")):
				if not raw is Dictionary: continue
				var key := "cup:%s:%d:%d"%[raw.get("tier",""),int(raw.get("edition",-1)),int(raw.get("start",-1))]
				if key==row["key"]: series=Event.cup_card(raw); break
		for e in series:
			_event_line(ui,content,("%s  ·  "%(_t(ui,"Финал","Final") if e["final"] else _t(ui,"Группа","Group")))+"%s %d:%d %s"%[e["a"],e["a_maps"],e["b_maps"],e["b"]],16)
			for map in e["maps"]: _event_line(ui,content,"    %s  %d:%d"%[map["map"],map["a"],map["b"]])
	elif source=="YEAR":
		var top := Event.year_card(m.get("top",[]))
		if top.is_empty():
			var years := _dict(_dict(ui.career.get("annual_awards")).get("years"))
			for raw in years.values():
				if raw is Dictionary and int(raw.get("year",-1))==int(m["year"]): top=Event.year_card(raw.get("top",[])); break
		var rows := []
		for p in top: rows.append(["#%d  %s"%[p["rank"],p["name"]],"%.2f"%float(p["rating"]) if p.has("rating") else "—"])
		if not rows.is_empty(): _event_table(content,[_t(ui,"Игрок","Player"),"RTG"],rows,350)
	elif source=="TRANSFER" and m.has("fee"):
		_event_line(ui,content,_t(ui,"Сумма трансфера: $%d","Transfer fee: $%d")%int(m["fee"]))
	_event_line(ui,content,_t(ui,"Источник: сохранённое событие игрового мира.","Source: recorded simulation event."),12)
	var actions := HFlowContainer.new()
	content.add_child(actions)
	if Data.can_review_match(ui.career,row):
		actions.add_child(ui._button(_t(ui,"Разбор раундов →","Round review →"),func(): dialog.hide(); dialog.queue_free(); _open_match_review(ui,row),true))
	if source=="MAIL" and not bool(row.get("mail_missing",false)):
		actions.add_child(ui._button(_t(ui,"Открыть письмо →","Open mail →"),func(): dialog.hide(); dialog.queue_free(); _open_mail(ui,int(m["id"])),false))
	if source=="MUSEUM":
		actions.add_child(ui._button(_t(ui,"Открыть музей →","Open museum →"),func(): dialog.hide(); dialog.queue_free(); ui.set_meta("cyber_career_tab","MUSEUM"); ui._open_career_page("CAREER"),false))
	if bool(row.get("profile",false)):
		actions.add_child(ui._button(_t(ui,"Профиль →","Profile →"),func(): dialog.hide(); dialog.queue_free(); ui._open_profile(str(row["id"]),"RIVAL" if source=="RIVAL" else "CAREER"),false))
	var close := func():
		dialog.hide()
		dialog.queue_free()
	dialog.confirmed.connect(close)
	dialog.canceled.connect(close)
	dialog.close_requested.connect(close)
	ui.add_child(dialog)
	dialog.popup_centered()
	if match_event:
		_fit_match_dialog(dialog,scroll,content,maxf(200.0,viewport.y-120.0))
	ui._show_page("NEWS")

static func _save_story(ui,row: Dictionary) -> void:
	if ui.match_busy or ui.activity_busy or ui.planner_running: return
	if Data.toggle_saved(ui.career,row): _persist(ui)
	else: ui.set_meta("news_notice",_t(ui,"Лимит сохранённых новостей — 50.","Saved stories limit: 50."))
	ui._show_page("NEWS")

static func _article(ui, parent: Control, row: Dictionary, hero: bool) -> void:
	var box: VBoxContainer = ui._card(parent,"","",0)
	box.name = "NewsHero" if hero else "NewsArticle"
	if hero:
		(box.get_parent().get_parent() as PanelContainer).add_theme_stylebox_override("panel",ui._make_style(Color("#18212b"),ORANGE.darkened(0.35),8))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",12)
	box.add_child(line)
	var size := Vector2(180,108) if hero else Vector2(52,52)
	var tex: Texture2D = null
	var portrait := bool(row.get("profile",false))
	if portrait: tex = Art.portrait(str(row["id"]))
	elif row["source"] in ["MATCH","NPC_MATCH"] and row["data"].has("map"): tex = Art.map_art(str(row["data"].get("map","MIRAGE")))
	if tex != null:
		var picture := Art.view(tex,Vector2(120,108) if hero and portrait else size)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if portrait else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		line.add_child(picture)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",4)
	line.add_child(copy)
	var stamp := _t(ui,"День %d","Day %d")%int(row["day"]) if int(row["day"])>0 else (_t(ui,"Матч №%d","Match #%d")%int(row["order"]) if row["source"]=="MATCH" else (str(row["data"].get("year","")) if row["source"]=="YEAR" else _t(ui,"Без даты","Undated")))
	var kicker := ui._label((_t(ui,"ГЛАВНОЕ  ·  ","FEATURED  ·  ") if hero else "")+("●  " if not Data.read(ui.career,str(row["key"])) else "")+_category(ui,row["category"])+"  ·  "+stamp,11,GREEN if row["category"]!="SCENE" else ORANGE,true) as Label
	kicker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(kicker)
	var title := ui._label(_title(ui,row),23 if hero else 15,ui.TEXT,true) as Label
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if hero: title.add_theme_font_size_override("font_size",24)
	copy.add_child(title)
	var detail := _detail(ui,row)
	if detail.length()>180: detail = detail.left(177)+"…"
	if not detail.is_empty():
		var label := ui._label(detail,13,ui.MUTED,false) as Label
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		copy.add_child(label)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation",5)
	copy.add_child(actions)
	var read_button: Button = ui._button(_event_action(ui,row),_read_story.bind(ui,row),hero)
	read_button.name = "NewsDetails"
	read_button.custom_minimum_size.y = 25
	actions.add_child(read_button)
	var saved := Data.saved(ui.career,str(row["key"]))
	var bookmark: Button = ui._button("★" if saved else "☆",_save_story.bind(ui,row),false)
	bookmark.name = "NewsBookmark"
	bookmark.tooltip_text = _t(ui,"Убрать из сохранённых","Remove from saved") if saved else _t(ui,"Сохранить новость","Save story")
	bookmark.custom_minimum_size = Vector2(32,25)
	actions.add_child(bookmark)
	if row["source"] == "MAIL" and not bool(row.get("mail_missing",false)):
		var button: Button = ui._button(_t(ui,"Открыть письмо","Open mail"),_open_mail.bind(ui,int(row["data"]["id"])),hero)
		button.name = "NewsMail_%d"%int(row["data"]["id"])
		button.custom_minimum_size.x = 110
		button.custom_minimum_size.y = 25
		actions.add_child(button)
	elif Data.can_review_match(ui.career,row):
		var button: Button = ui._button(_t(ui,"Разбор матча","Match review"),_open_match_review.bind(ui,row),hero)
		button.name = "NewsMatchReview"
		button.custom_minimum_size.y = 25
		actions.add_child(button)
	elif bool(row.get("profile",false)):
		var button: Button = ui._button(_t(ui,"Профиль →","Profile →"),Callable(ui,"_open_profile").bind(str(row["id"]),"CAREER"),false)
		button.custom_minimum_size.x = 92
		button.custom_minimum_size.y = 25
		actions.add_child(button)

static func build(ui, parent: Control) -> void:
	var root := VBoxContainer.new()
	root.name = "PersonalNews"
	root.add_theme_constant_override("separation",8)
	parent.add_child(root)
	root.add_child(ui._label(_t(ui,"Персональная новостная лента","Personal news feed"),27,ui.TEXT,true))
	root.add_child(ui._label(_t(ui,"Твоя карьера, знакомые и события игрового мира","Your career, contacts and simulated world events"),13,ui.MUTED,false))
	var filter := str(ui.get_meta("news_filter","ALL"))
	if not filter in ["ALL","PERSONAL","CONTACTS","SCENE","SAVED","UNREAD","ARCHIVE"]: filter = "ALL"
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation",6)
	root.add_child(bar)
	for key in ["ALL","PERSONAL","CONTACTS","SCENE","UNREAD","SAVED","ARCHIVE"]:
		var button: Button = ui._button(_category(ui,key),func():
			ui.set_meta("news_filter",key)
			ui.set_meta("news_page",0)
			ui._show_page("NEWS"),filter==key)
		button.name = "NewsFilter_"+key
		bar.add_child(button)
	var query := str(ui.get_meta("news_query", ""))
	var search := LineEdit.new()
	search.name = "NewsSearch"
	search.placeholder_text = _t(ui,"Поиск по новостям","Search stories")
	search.tooltip_text = _t(ui,"Ищет по всем доступным новостям выбранной категории, включая архив.","Searches all retained stories in the selected category, including archived stories.")
	search.max_length = 80
	search.text = query
	search.custom_minimum_size = Vector2(150,30)
	bar.add_child(search)
	var submit := func(value: String):
		ui.set_meta("news_query",value.strip_edges())
		ui.set_meta("news_page",0)
		ui._show_page("NEWS")
	search.text_submitted.connect(submit)
	var search_button: Button = ui._button(_t(ui,"Найти","Find"),func(): submit.call(search.text),false)
	search_button.name = "NewsSearchSubmit"
	bar.add_child(search_button)
	if not query.is_empty():
		var clear: Button = ui._button("×",func(): submit.call(""),false)
		clear.name = "NewsSearchClear"
		clear.custom_minimum_size.x = 28
		bar.add_child(clear)
	var rows := collect(ui.career,filter) if query.is_empty() else Data.collect(ui.career,filter,_matches_query.bind(ui,query))
	if not query.is_empty():
		root.add_child(ui._label(_t(ui,"Найдено: %d · включая архив выбранной категории","Found: %d · includes retained archive in this category")%rows.size(),12,ui.MUTED,false))
	if filter=="ALL" and query.is_empty() and not rows.is_empty():
		var featured := Data.featured(ui.career,rows)
		if featured>0:
			var headline: Dictionary = rows.pop_at(featured)
			rows.push_front(headline)
	var pages := maxi(1,ceili(float(rows.size())/PAGE_SIZE))
	var page := clampi(int(ui.get_meta("news_page",0)),0,pages-1)
	ui.set_meta("news_page",page)
	var visible := rows.slice(page*PAGE_SIZE,(page+1)*PAGE_SIZE)
	var notice := str(ui.get_meta("news_notice",""))
	if not notice.is_empty(): root.add_child(ui._label(notice,12,ORANGE,false))
	var read_all: Button = ui._button(_t(ui,"Прочитать страницу","Mark page read"),func():
		Data.mark_read(ui.career,visible)
		_persist(ui)
		ui._show_page("NEWS"),false)
	read_all.name = "NewsReadAll"
	read_all.disabled = rows.is_empty() or ui.match_busy or ui.activity_busy or ui.planner_running
	bar.add_child(read_all)
	var layout := Design.row(root,Design.width(ui)>=790.0,10)
	var feed := VBoxContainer.new()
	feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed.add_theme_constant_override("separation",7)
	layout.add_child(feed)
	var side: VBoxContainer = ui._card(layout,_t(ui,"ТВОЯ КАРЬЕРА","YOUR CAREER"),"",0)
	(side.get_parent().get_parent() as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	(side.get_parent().get_parent() as Control).custom_minimum_size.x = 205
	var account := primary(ui.career)
	side.add_child(ui._label("%d ELO"%int(account.get("elo",650)),24,ui.ACCENT,true))
	side.add_child(ui._label(_t(ui,"Матчи: %d","Matches: %d")%int(account.get("matches",0)),14,ui.TEXT,false))
	side.add_child(ui._label(_t(ui,"День %d","Day %d")%int(ui.career.get("day",1)),13,ui.MUTED,false))
	side.add_child(HSeparator.new())
	var archive := _array(account.get("match_archive"))
	if not archive.is_empty() and archive[-1] is Dictionary:
		var latest: Dictionary = archive[-1]
		side.add_child(ui._label(_t(ui,"ПОСЛЕДНИЙ МАТЧ","LAST MATCH"),11,ui.MUTED,true))
		side.add_child(ui._label("%s · %s"%[latest.get("map",""),latest.get("score","—")],17,ui.TEXT,true))
		side.add_child(ui._label("%+d ELO"%int(latest.get("delta",0)),16,GREEN if int(latest.get("delta",0))>=0 else ORANGE,true))
		side.add_child(HSeparator.new())
	side.add_child(ui._label(_t(ui,"В ЭТОЙ ЛЕНТЕ","IN THIS FEED"),11,ui.MUTED,true))
	var unread := 0
	for row in rows: unread += int(not Data.read(ui.career,str(row["key"])))
	side.add_child(ui._label(_t(ui,"Новых: %d / %d","Unread: %d / %d")%[unread,rows.size()],14,ui.TEXT,false))
	var saved_count := Data._dict(Data._state(ui.career).get("saved")).size()
	side.add_child(ui._label(_t(ui,"Сохранено: %d / %d","Saved: %d / %d")%[saved_count,Data.SAVED_LIMIT],14,ui.TEXT,false))
	side.add_child(HSeparator.new())
	side.add_child(ui._button(_t(ui,"Карьерная почта","Career mailbox"),Callable(ui,"_open_career_page").bind("INBOX"),false))
	side.add_child(ui._button(_t(ui,"Профессиональная сцена","Professional scene"),Callable(ui,"_open_career_page").bind("SCENE"),false))
	if rows.is_empty():
		var heading := _t(ui,"Ничего не найдено","No results") if not query.is_empty() else _t(ui,"Пока нет событий","No events yet")
		var empty: VBoxContainer = ui._card(feed,heading,"",0)
		var hint := _t(ui,"Попробуй другой запрос или фильтр.","Try another search or filter.") if not query.is_empty() else _t(ui,"Новости появятся после матчей, трансферов и других реальных событий карьеры.","News appears after matches, transfers and other actual career events.")
		if query.is_empty() and filter=="SAVED": hint = _t(ui,"Нажми звёздочку на новости, чтобы сохранить её.","Use the star on a story to save it.")
		elif query.is_empty() and filter=="UNREAD": hint = _t(ui,"Все новости в этой ленте прочитаны.","You're caught up with this feed.")
		elif query.is_empty() and filter=="ARCHIVE": hint = _t(ui,"Важные события сохраняются после матчей и смены дня.","Major stories are archived after matches and day changes.")
		empty.add_child(ui._label(hint,14,ui.MUTED,false))
		return
	_article(ui,feed,visible[0],true)
	if visible.size()>1:
		var list: VBoxContainer = ui._card(feed,_t(ui,"Другие события","More stories"),"",0)
		var scroll := ScrollContainer.new()
		scroll.name = "PersonalNewsList"
		scroll.custom_minimum_size.y = 330
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.add_child(scroll)
		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation",5)
		scroll.add_child(body)
		for row in visible.slice(1): _article(ui,body,row,false)
	if pages>1:
		var nav := HBoxContainer.new()
		feed.add_child(nav)
		var previous: Button = ui._button("←",func():
			ui.set_meta("news_page",page-1)
			ui._show_page("NEWS"),false)
		previous.name = "NewsPrevious"
		previous.custom_minimum_size = Vector2(48,32)
		previous.disabled = page==0
		nav.add_child(previous)
		var count: Label = ui._label(_t(ui,"Страница %d / %d","Page %d / %d")%[page+1,pages],12,ui.MUTED,true)
		count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nav.add_child(count)
		var next: Button = ui._button("→",func():
			ui.set_meta("news_page",page+1)
			ui._show_page("NEWS"),false)
		next.name = "NewsNext"
		next.custom_minimum_size = Vector2(48,32)
		next.disabled = page+1>=pages
		nav.add_child(next)
