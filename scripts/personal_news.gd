extends RefCounted
const Art = preload("res://scripts/visual_assets.gd")
const MailUI = preload("res://scripts/player_mail_ui.gd")
const UI = preload("res://scripts/interface_ui.gd")
const LIMIT := 60
const ORANGE := Color("#ff954c")
const GREEN := Color("#98dd91")

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _array(value: Variant) -> Array:
	return value if value is Array else []

# Read the primary account, never the active smurf's match or relationship data.
# No writes, RNG, clock advancement or simulated opportunities occur here.
static func primary(c: Dictionary) -> Dictionary:
	var accounts := _dict(c.get("faceit_accounts"))
	if str(accounts.get("active", "main")) == "main":
		return c
	return _dict(_dict(_dict(accounts.get("own")).get("main")).get("data"))

static func _known(social: Dictionary, id: String) -> bool:
	return not id.is_empty() and (id in _array(social.get("friends")) or int(_dict(_dict(social.get("shared_matches")).get(id)).get("played", 0)) > 0 or int(_dict(_dict(social.get("rivals")).get(id)).get("played", 0)) > 0 or int(_dict(_dict(social.get("dm_encounters")).get(id)).get("days", 0)) > 0)

static func _add(rows: Array, seen: Dictionary, entry: Dictionary) -> void:
	var key := str(entry["key"])
	if not seen.has(key):
		seen[key] = true
		rows.append(entry)

static func collect(c: Dictionary, category: String = "ALL") -> Array:
	var rows: Array = []
	var seen := {}
	var account := primary(c)
	var social := _dict(account.get("faceit_social"))
	var people := {}
	for raw in _array(c.get("faceit_players")):
		if raw is Dictionary and raw.has("id"):
			people[str(raw["id"])] = str(raw.get("name", raw["id"]))
	people["you"] = str(c.get("player_name","ROOKIE"))
	var archive := _array(account.get("match_archive"))
	var ordinary := 0
	for i in range(archive.size()-1, -1, -1):
		var m := _dict(archive[i])
		if not m.has("number") or not m.has("kills") or not m.has("elo") or not m.has("delta"):
			continue
		var elo := int(m["elo"])
		var old := elo - int(m["delta"])
		var milestone := 0
		for mark in [1000, 1500, 2000, 2500, 3000, 4000]:
			if old < mark and elo >= mark:
				milestone = mark
		var notable := int(m["kills"]) >= 30 or milestone > 0 or int(m["number"]) == 1
		if not notable and ordinary >= 2:
			continue
		ordinary += int(not notable)
		_add(rows,seen,{"key":"match:%d"%int(m["number"]),"source":"MATCH","category":"PERSONAL","day":int(m.get("day",0)),"order":int(m["number"]),"priority":3 if notable else 1,"data":m,"milestone":milestone})
		if rows.size() >= 16:
			break
	for raw in _array(_dict(c.get("player_mail")).get("messages")):
		var m := _dict(raw)
		if not m.has("id") or bool(m.get("archived",false)) or str(m.get("subject","")) in ["WELCOME_MAIL","DM_PRO_ONLINE","EXPIRY_REMINDER"]:
			continue
		var pending := str(m.get("kind","")) in ["TRIAL","OFFER","INTRO","MIX"] and str(m.get("status","")) == "" and int(m.get("expires",0)) > int(c.get("day",1))
		_add(rows,seen,{"key":"mail:%d"%int(m["id"]),"source":"MAIL","category":"PERSONAL","day":int(m.get("day",0)),"order":int(m["id"]),"priority":4 if pending else 2,"data":m})
	var current_day := int(c.get("day",1))
	# Only recent, actually simulated standout performances. Prehistory is excluded.
	for raw in _array(c.get("faceit_players")):
		var p := _dict(raw)
		var id := str(p.get("id",""))
		if id.is_empty(): continue
		var history := _array(p.get("history"))
		for i in range(history.size()-1,maxi(-1,history.size()-7),-1):
			var m := _dict(history[i])
			var day := int(m.get("day",0))
			if day<1 or day>current_day or day<current_day-3 or int(m.get("kills",0))<35: continue
			var group := "CONTACTS" if _known(social,id) else "SCENE"
			_add(rows,seen,{"key":"npc-match:%s:%d:%d"%[id,day,i],"source":"NPC_MATCH","category":group,"day":day,"order":0,"priority":3 if int(m["kills"])>=40 else 2,"id":id,"person":people[id],"profile":true,"data":m})
	var encounters := _dict(social.get("dm_encounters"))
	for id in encounters:
		var m := _dict(encounters[id])
		var day := int(m.get("last_day",0))
		if not people.has(id) or day<1 or day>current_day or day<current_day-7 or int(m.get("wins",0))+int(m.get("losses",0))<8: continue
		_add(rows,seen,{"key":"dm:%s:%d"%[id,day],"source":"DM","category":"CONTACTS","day":day,"order":0,"priority":1,"id":id,"person":people[id],"profile":true,"data":m})
	var transfers := {}
	for raw in _array(_dict(c.get("club_market")).get("news")):
		var m := _dict(raw)
		var id := str(m.get("id",""))
		var kind := str(m.get("kind",""))
		if id.is_empty() or not kind in ["SIGN","TRANSFER","RELEASE","RENEW","RETIREMENT"]:
			continue
		var day := int(m.get("day",0))
		transfers["%d:%s"%[day,id]] = true
		var group := "PERSONAL" if id == "you" else ("CONTACTS" if _known(social,id) else "SCENE")
		_add(rows,seen,{"key":"transfer:%d:%s:%s:%s:%s"%[day,id,kind,m.get("from",""),m.get("to","")],"source":"TRANSFER","category":group,"day":day,"order":0,"priority":3,"id":id,"person":people.get(id,id),"profile":people.has(id) and id!="you","data":m})
	for raw in _array(_dict(c.get("living_world")).get("events")):
		var m := _dict(raw)
		var id := str(m.get("id",""))
		var line := str(m.get("text",""))
		var day := int(m.get("day",0))
		if line.is_empty():
			continue
		# Structured transfers already cover the mirrored world notification.
		if transfers.has("%d:%s"%[day,id]) and line.contains(" → "):
			continue
		var group := "PERSONAL" if id == "you" else ("CONTACTS" if _known(social,id) else "SCENE")
		_add(rows,seen,{"key":"world:%d:%s:%s"%[day,id,line],"source":"WORLD","category":group,"day":day,"order":0,"priority":1,"id":id,"person":people.get(id,id),"profile":people.has(id) and id!="you","data":m})
	# Personal/known players come first; within a group, recent dated events lead.
	# Historical match archives without timestamps keep their match number, not a fabricated date.
	rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var rank := {"PERSONAL":2,"CONTACTS":1,"SCENE":0}
		if rank[a["category"]] != rank[b["category"]]: return rank[a["category"]] > rank[b["category"]]
		if a["day"] != b["day"]: return a["day"] > b["day"]
		if a["priority"] != b["priority"]: return a["priority"] > b["priority"]
		if a["order"] != b["order"]: return a["order"] > b["order"]
		return str(a["key"]) < str(b["key"]))
	var filtered: Array = []
	if category != "ALL":
		for row in rows:
			if row["category"] == category:
				filtered.append(row)
				if filtered.size() >= LIMIT: break
		return filtered
	# Interleave streams so a busy inbox never hides the entire scene.
	var groups := {"PERSONAL":[],"CONTACTS":[],"SCENE":[]}
	for row in rows: groups[row["category"]].append(row)
	while filtered.size()<LIMIT:
		var before := filtered.size()
		for key in ["PERSONAL","CONTACTS","SCENE","PERSONAL"]:
			if not groups[key].is_empty() and filtered.size()<LIMIT:
				filtered.append(groups[key].pop_front())
		if filtered.size()==before: break
	return filtered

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
		"MAIL":
			var detail := UI.event_text(str(m.get("detail","")),ui.ui_language)
			return MailUI.sender(ui,m) + (" · "+detail if not detail.is_empty() else "")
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
	return _t(ui,"ВСЕ","ALL")

static func _open_mail(ui, id: int) -> void:
	if ui.match_busy or ui.activity_busy or ui.planner_running: return
	ui._open_career_page("INBOX")
	if ui.active_page == "INBOX": ui._mail_open(id)

static func _article(ui, parent: Control, row: Dictionary, hero: bool) -> void:
	var box: VBoxContainer = ui._card(parent,"","",0)
	box.name = "NewsHero" if hero else "NewsArticle"
	if hero:
		(box.get_parent().get_parent() as PanelContainer).add_theme_stylebox_override("panel",ui._make_style(Color("#18212b"),ORANGE.darkened(0.35),8))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",12)
	box.add_child(line)
	var size := Vector2(200,120) if hero else Vector2(48,48)
	var tex: Texture2D = null
	if row["source"] == "MATCH": tex = Art.map_art(str(row["data"].get("map","MIRAGE")))
	elif bool(row.get("profile",false)): tex = Art.portrait(str(row["id"]))
	if tex != null:
		var picture := Art.view(tex,size)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		line.add_child(picture)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",4)
	line.add_child(copy)
	var stamp := _t(ui,"День %d","Day %d")%int(row["day"]) if int(row["day"])>0 else (_t(ui,"Матч №%d","Match #%d")%int(row["order"]) if row["source"]=="MATCH" else _t(ui,"Без даты","Undated"))
	var kicker := ui._label(_category(ui,row["category"])+"  ·  "+stamp,11,GREEN if row["category"]!="SCENE" else ORANGE,true) as Label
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
	if row["source"] == "MAIL":
		var button: Button = ui._button(_t(ui,"Открыть письмо","Open mail"),_open_mail.bind(ui,int(row["data"]["id"])),hero)
		button.name = "NewsMail_%d"%int(row["data"]["id"])
		button.custom_minimum_size.x = 110
		if hero: copy.add_child(button)
		else: line.add_child(button)
	elif bool(row.get("profile",false)):
		var button: Button = ui._button(_t(ui,"Профиль →","Profile →"),Callable(ui,"_open_profile").bind(str(row["id"]),"CAREER"),false)
		button.custom_minimum_size.x = 92
		if hero: copy.add_child(button)
		else: line.add_child(button)

static func build(ui, parent: Control) -> void:
	var root := VBoxContainer.new()
	root.name = "PersonalNews"
	root.add_theme_constant_override("separation",8)
	parent.add_child(root)
	root.add_child(ui._label(_t(ui,"Персональная новостная лента","Personal news feed"),27,ui.TEXT,true))
	root.add_child(ui._label(_t(ui,"Твоя карьера, знакомые и события игрового мира","Your career, contacts and simulated world events"),13,ui.MUTED,false))
	var filter := str(ui.get_meta("news_filter","ALL"))
	if not filter in ["ALL","PERSONAL","CONTACTS","SCENE"]: filter = "ALL"
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation",6)
	root.add_child(bar)
	for key in ["ALL","PERSONAL","CONTACTS","SCENE"]:
		var button: Button = ui._button(_category(ui,key),func():
			ui.set_meta("news_filter",key)
			ui._show_page("NEWS"),filter==key)
		button.name = "NewsFilter_"+key
		bar.add_child(button)
	var rows := collect(ui.career,filter)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation",10)
	root.add_child(layout)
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
	side.add_child(ui._button(_t(ui,"Карьерная почта","Career mailbox"),Callable(ui,"_open_career_page").bind("INBOX"),false))
	side.add_child(ui._button(_t(ui,"Профессиональная сцена","Professional scene"),Callable(ui,"_open_career_page").bind("SCENE"),false))
	if rows.is_empty():
		var empty: VBoxContainer = ui._card(feed,_t(ui,"Пока нет событий","No events yet"),"",0)
		empty.add_child(ui._label(_t(ui,"Новости появятся после матчей, трансферов и других реальных событий карьеры.","News appears after matches, transfers and other actual career events."),14,ui.MUTED,false))
		return
	_article(ui,feed,rows[0],true)
	if rows.size()>1:
		var list: VBoxContainer = ui._card(feed,_t(ui,"Другие события","More stories"),"",0)
		var scroll := ScrollContainer.new()
		scroll.name = "PersonalNewsList"
		scroll.custom_minimum_size.y = 260
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.add_child(scroll)
		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation",5)
		scroll.add_child(body)
		for row in rows.slice(1,12): _article(ui,body,row,false)
		if rows.size()>12:
			var more: Button = ui._button(_t(ui,"Показать ещё новости","Show more stories"),func():
				for row in rows.slice(12): _article(ui,body,row,false),false)
			more.pressed.connect(func(): more.hide())
			list.add_child(more)
