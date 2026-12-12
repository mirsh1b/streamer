extends RefCounted
# Current authored input variants, not NPC response banks or keyword fragments.
# TOPICS is read live; explicit command aliases and contextual replies are
# captured from the existing Russian input recognizers at integration.
const Situations = preload("res://scripts/npc_dialogue_situations.gd")
const Attention = preload("res://scripts/npc_chat_attention.gd")
const Connection = preload("res://scripts/link_faceit_connections.gd")
const EXTRA := {"party":["го фейсит","го фэйсит","го faceit","го кат","го одну","го в пати","го пати","го играть","го кс","сыграем","погнали","пойдём играть","пойдем играть","залетай в пати","вступай в пати","давай сыграем","давай катку","давай в пати","го"],"friend":["добавь в друзья","добавь меня в друзья","добавимся в друзья","го в друзья","давай в друзья","будем друзьями"],"link":["скинешь свой профиль link","скинешь свой профиль линк","скинешь свой link","скинешь свой линк","скинешь link","скинешь линк","скинь link","скинь линк","скинь свой link","скинь свой линк","скинь свой профиль link","скинь свой профиль линк","дай свой link","дай свой линк","дай link","дай линк","можно твой link","можно твой линк","можно твой профиль link","можно твой профиль линк","покажи свой профиль link","покажи свой профиль линк","поделись своим link","поделись своим линком"],"faceit":["скинь свой фейсит","скинь свой faceit","покажи свой профиль faceit","покажи свой профиль фейсит","можно твой faceit","можно твой фейсит"],"follow":["а подробнее","можно подробнее","расскажи подробнее","а дальше","почему","подробнее"],"context":["Потихоньку, работаю над стабильностью.","Пока тяжело, но не сдаюсь.","А у тебя как дела с карьерой?","Спасибо, приятно слышать!","Да, хорошая получилась игра.","Что думаешь о нашей командной игре?","Надо разобрать ошибки.","Согласен, есть над чем работать.","Что бы ты изменил в моей игре?","Давай обсудим позиции без споров.","Извини, если не услышал тебя.","Как лучше распределить роли?","Спасибо, ценю это.","Давай оставаться на связи.","Как у тебя дела?","Согласен, надо лучше размениваться.","Давай обсудим гранаты и тайминги.","Какой план ты предлагаешь?","Без проблем, удачи.","Хорошо, спишемся позже.","Отдыхай, не торопись."],"withdraw":["не отвечай на предыдущий вопрос","на предыдущий вопрос отвечать не нужно","отменяю предыдущий вопрос","предыдущий вопрос уже не актуален","предыдущий вопрос неактуален"],"recall":["напомни","что ты говорил","что ты советовал","что ты раньше говорил"],"greetings":["ку","йо"]}
const CATEGORIES := [
	["Знакомство","FRIENDS",["HELLO","FRIEND","SCHEDULE","OTHER"]],
	["Матчи и пати","GROUPS",["PLAY","ROLE","FEEDBACK","COMMUNICATION","ECONOMY","ENTRY","SUPPORT","LURK"]],
	["Тренировки","RIVALS",["TRAIN","AWP","AIM","UTILITY","MOVEMENT","MAP","DEMO","CLUTCH"]],
	["Карьера и цели","TEAM",["EVENT","TEAM","IGL","ELO","RANK","GOALS"]],
	["Отношения","PARTNERS",["PRAISE","APOLOGY","TILT","CELEBRATE","LOSS"]],
	["Личные темы","MESSAGES",["REST","STREAM","WORK","STUDY","EQUIPMENT"]],
	["LINK и контакты","LINK",[]],
	["Ответы и уточнения","MESSAGES",[]]
]
const TITLES := {"HELLO":"Поздороваться","PLAY":"Сыграть вместе","EVENT":"Турнир","TRAIN":"План тренировок","PRAISE":"Похвалить игру","APOLOGY":"Извиниться","TEAM":"Выбор команды","ROLE":"Обсудить роли","AWP":"Советы по AWP","AIM":"Улучшить аим","UTILITY":"Тренировать гранаты","MOVEMENT":"Улучшить мувмент","MAP":"Изучить карты","DEMO":"Разобрать демки","IGL":"Капитан и коллы","ECONOMY":"Экономика раунда","CLUTCH":"Как играть клатчи","TILT":"Поговорить о тильте","ELO":"Обсудить рейтинг","RANK":"Место в ладдере","REST":"Отдых и восстановление","STREAM":"Стримы","SCHEDULE":"Когда удобно поговорить?","WORK":"Работа и игра","STUDY":"Учёба и игра","FRIEND":"Познакомиться поближе","FEEDBACK":"Попросить отзыв об игре","COMMUNICATION":"Командное общение","ENTRY":"Игра первым номером","SUPPORT":"Игра на саппорте","LURK":"Люрк и тайминги","GOALS":"Узнать о целях","CELEBRATE":"Поздравить / поддержать","LOSS":"После поражения","EQUIPMENT":"Девайсы","OTHER":"Начать разговор"}

static func normalize(value: String) -> String:
	var out:=value.strip_edges().to_lower().replace("ё","е")
	for mark in ["?","!",".",",",":",";","…"]: out=out.replace(mark," ")
	return " ".join(out.split(" ",false))

static func _add(rows: Array, seen: Dictionary, title: String, phrase: String) -> void:
	var key:=normalize(phrase)
	if key.is_empty() or seen.has(key): return
	seen[key]=true
	rows.append({"title":title,"text":phrase})

static func groups(suggestions: Array,on_link: bool=false) -> Array:
	var result: Array=[]
	var seen: Dictionary={}
	var mapped: Dictionary={}
	for group in CATEGORIES:
		var rows: Array=[]
		for topic in group[2]:
			mapped[topic]=true
			for phrase in Situations.TOPICS.get(topic,{}).get("ru",[]):
				_add(rows,seen,str(TITLES.get(topic,topic)),str(phrase))
		result.append({"title":group[0],"icon":group[1],"rows":rows})
	# Future authored topics remain accessible even before a custom category exists.
	for topic in Situations.TOPICS:
		if mapped.has(topic): continue
		for phrase in Situations.TOPICS[topic].get("ru",[]): _add(result[7]["rows"],seen,str(TITLES.get(topic,"Другие темы")),str(phrase))
	for phrase in EXTRA["greetings"]: _add(result[0]["rows"],seen,"Поздороваться",phrase)
	_add(result[3]["rows"],seen,"Узнать текущий Elo","Сколько у тебя Elo?")
	_add(result[3]["rows"],seen,"Узнать число матчей","Сколько у тебя матчей?")
	for phrase in EXTRA["party"]: _add(result[1]["rows"],seen,"Обсудить совместную игру" if on_link else "Пригласить в пати",phrase)
	for phrase in EXTRA["friend"]: _add(result[6]["rows"],seen,"Обсудить знакомство" if on_link else "Добавиться в друзья",phrase)
	_add(result[6]["rows"],seen,"Попросить профиль FACEIT" if on_link else "Попросить профиль LINK","Скинь свой фейсит" if on_link else Connection.FACEIT_REQUEST_TEXT)
	for phrase in EXTRA["faceit" if on_link else "link"]: _add(result[6]["rows"],seen,"Попросить профиль FACEIT" if on_link else "Попросить профиль LINK",phrase)
	for phrase in EXTRA["withdraw"]: _add(result[6]["rows"],seen,"Отменить предыдущий вопрос",phrase)
	for phrase in EXTRA["context"]:
		var topic := Situations.classify(phrase)
		_add(result[7]["rows"],seen,str(TITLES.get(topic,"Ответить собеседнику")) if topic!="OTHER" else "Ответить собеседнику",phrase)
	for phrase in EXTRA["follow"]: _add(result[7]["rows"],seen,"Уточнить предыдущий ответ",phrase)
	for phrase in EXTRA["recall"]: _add(result[7]["rows"],seen,"Вспомнить разговор — уточни тему",phrase)
	for phrase in Attention.CLOSINGS:
		if _has_cyrillic(str(phrase)) or phrase=="gg": _add(result[7]["rows"],seen,"Завершить разговор",str(phrase))
	var contextual: Array=[]
	var contextual_seen: Dictionary={}
	for row in suggestions:
		if row is Dictionary: _add(contextual,contextual_seen,str(TITLES.get(str(row.get("topic","")),"По ситуации")),str(row.get("text","")))
	var all: Array=[]
	for group in result: all.append_array(group["rows"])
	for row in contextual: _add(all,seen,row["title"],row["text"])
	result.append({"title":"По ситуации","icon":"MESSAGES","rows":contextual})
	result.append({"title":"Все темы","icon":"MESSAGES","rows":all})
	for group in result: group["rows"]=_compact(group["rows"])
	return result

static func _has_cyrillic(value: String) -> bool:
	for i in range(value.length()):
		var code:=value.unicode_at(i)
		if code>=1024 and code<=1279: return true
	return false

# A topic is one visible action, not one card per spelling. Keep every
# authored phrase available as an alternative and searchable by its text.
static func _compact(rows: Array) -> Array:
	var result: Array=[]
	var by_title: Dictionary={}
	for row in rows:
		var title := str(row.get("title",""))
		var key := normalize(title)
		if key.is_empty(): continue
		if not by_title.has(key):
			var item := {"title":title,"text":str(row.get("text","")),"variants":[]}
			by_title[key]=item
			result.append(item)
		var item: Dictionary=by_title[key]
		var variants: Array=item["variants"]
		var values: Array=row.get("variants",[row.get("text","")])
		for raw in values:
			var phrase := str(raw)
			if not normalize(phrase).is_empty() and not variants.any(func(other): return normalize(str(other))==normalize(phrase)): variants.append(phrase)
		if not variants.is_empty(): item["text"]=str(variants[0])
	return result

static func search_all(data: Array,query: String) -> Array:
	query=normalize(query)
	var matched: Array=[]
	for group in data:
		for row in group["rows"]:
			var title_match := normalize(str(group["title"])+" "+str(row["title"])).contains(query)
			var variants: Array=row.get("variants",[row["text"]])
			if title_match or variants.any(func(phrase): return normalize(str(phrase)).contains(query)):
				matched.append(row)
	var result := _compact(matched)
	# If the user typed a particular wording, preview that wording first.
	for row in result:
		var variants: Array=row["variants"]
		for i in range(variants.size()):
			if normalize(str(variants[i])).contains(query):
				var phrase: String=str(variants.pop_at(i))
				variants.push_front(phrase)
				row["text"]=phrase
				break
	return result
