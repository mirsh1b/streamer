extends RefCounted
# Fictional in-game editorial posts, independent of gameplay RNG and rendering.
# A bounded journal freezes each post at the day boundary; old saves start
# publishing prospectively, never receive invented historical activity.
const Special = preload("res://scripts/special_npc.gd")
const LIMIT := 180
const DAILY_LIMIT := 6
const VOICES = [
	[["Без лишних слов.","По делу.","Вот такие мысли.","Спокойно, без суеты."],["No extra words.","Straight to business.","Just some thoughts.","Keeping it calm."]],
	[["Ну что, народ.","Вот это контент.","Чат, как вам такое?","Ладно, погнали дальше."],["Alright, chat.","Now that's content.","Chat, what do you think?","Anyway, on we go."]],
	[["Надо разбирать детали.","Главное — стабильность.","Цифры не всё решают.","Дальше работаем."],["Need to study the details.","Consistency comes first.","Numbers aren't everything.","Back to work."]],
	[["Бывает и такое.","Вот и думайте.","Серьёзно, интересная тема.","Без паники."],["It happens.","Make of that what you will.","Seriously, an interesting topic.","No panic."]]
]
const OPINIONS = [
	[["После двух плохих раундов не обязательно менять всю игру.","Сенса сама по себе матч не выиграет.","Лучше одна катка с нормальными коллами, чем пять на автопилоте.","Хороший размен иногда ценнее красивого хайлайта."],["Two bad rounds don't require changing your entire game.","Sensitivity alone won't win a match.","One game with good calls beats five on autopilot.","A good trade can be worth more than a flashy highlight."]],
	[["Мем про последний матч, который становится ещё четырьмя матчами, слишком жизненный.","Интересно, кто первым придумал пикать мид без флешки.","Самый страшный противник — кнопка «ещё одна».","Пять игроков, пять мнений, одна граната."],["The one-last-game meme is painfully accurate.","Who first thought peeking mid without a flash was a good idea?","The toughest opponent is the one-more-game button.","Five players, five opinions, one grenade."]],
	[["На дистанции важнее качество решений, чем один красивый счёт.","Роли нужно обсуждать до матча, а не после поражения.","В демке полезнее искать ошибку до перестрелки.","Тренировка должна решать конкретную проблему."],["Decision quality matters more than one pretty score over time.","Discuss roles before the match, not after a loss.","Look for the mistake before the gunfight in a demo.","Practice should solve a specific problem."]],
	[["Иногда полезнее закрыть игру и вернуться со свежей головой.","Рейтинг — это дистанция, а не один вечер.","Не все проигранные карты стоит списывать на команду.","Хороший тиммейт не обязательно первый по фрагам."],["Sometimes it's better to close the game and come back fresh.","Rating is a long game, not one evening.","Not every lost map is the team's fault.","A good teammate doesn't have to top frag."]]
]

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _array(value: Variant) -> Array:
	return value if value is Array else []

static func _eligible(p: Dictionary) -> bool:
	return not str(p.get("id","")).is_empty() and not Special.is_identity(str(p["id"])) and not p.has("retired_day") and (bool(p.get("streamer_pack",false)) or p.get("npc_category","")=="STREAMER")

static func _latest_match(p: Dictionary,day: int) -> Dictionary:
	var history := _array(p.get("history"))
	for i in range(history.size()-1,maxi(-1,history.size()-15),-1):
		var m := _dict(history[i])
		if int(m.get("day",0))==day-1 and m.has("kills") and not str(m.get("map","")).is_empty(): return m
	return {}

static func _scene_story(c: Dictionary,day: int) -> Dictionary:
	var maps := _array(_dict(c.get("pro_stats")).get("maps"))
	var best := {}
	for i in range(maps.size()-1,maxi(-1,maps.size()-120),-1):
		var m := _dict(maps[i])
		if int(m.get("day",0))!=day-1: continue
		for p in _array(m.get("rows")):
			if not p is Array or p.size()<11 or float(p[9])<1.6: continue
			if best.is_empty() or float(p[9])>float(best["rating"]):
				best={"name":str(p[1]),"rating":float(p[9]),"map":str(m.get("map",""))}
	return best

static func _post(p: Dictionary,day: int,scene: Dictionary,last_kind: String) -> Dictionary:
	var id := str(p["id"])
	var voice := posmod(id.hash(),VOICES.size())
	var choice := posmod(("%s:%d:topic"%[id,day]).hash(),4)
	var index := posmod(("%s:%d:line"%[id,day]).hash(),4)
	var match_row := _latest_match(p,day)
	var data := {"kind":"OPINION","text":"","text_en":""}
	if choice==0 and not match_row.is_empty() and last_kind!="MATCH_RECAP":
		data["kind"]="MATCH_RECAP"
		data["map"]=str(match_row["map"])
		data["kills"]=int(match_row["kills"])
		data["score"]=str(match_row.get("score",""))
		var reactions := ["Нужно закрепить результат.","Будет что пересмотреть.","На следующей карте снова с нуля.","Счёт сам за себя говорит."]
		var english := ["Need to build on that.","Something to review.","Next map starts from zero again.","The score speaks for itself."]
		data["text"]="Вчера на %s — %d фрагов. %s"%[data["map"],data["kills"],reactions[index]]
		data["text_en"]="Yesterday on %s — %d kills. %s"%[data["map"],data["kills"],english[index]]
	elif choice==1 and not scene.is_empty() and last_kind!="PRO_REACTION":
		data["kind"]="PRO_REACTION"
		data["text"]="%s: %.2f рейтинга на %s. %s"%[scene["name"],scene["rating"],scene["map"],VOICES[voice][0][index]]
		data["text_en"]="%s: %.2f rating on %s. %s"%[scene["name"],scene["rating"],scene["map"],VOICES[voice][1][index]]
	else:
		data["kind"]="MEME" if voice==1 else "OPINION"
		data["text"]=OPINIONS[voice][0][index]
		data["text_en"]=OPINIONS[voice][1][index]
		if choice==3 and last_kind!="PLAN":
			data["kind"]="PLAN"
			var plans := ["Сегодня хочется поработать над первыми дуэлями.","В планах играть с головой, а не просто гриндить.","Хочу уделить внимание позиционке.","Попробую не гнаться за рейтингом в каждой катке."]
			var plans_en := ["Want to work on opening duels today.","Planning to play thoughtfully instead of just grinding.","Want to focus on positioning.","I'll try not to chase rating every game."]
			data["text"]=plans[index]
			data["text_en"]=plans_en[index]
	# Plans are intentions, not scheduled or rewarded gameplay actions.
	return {"key":"stream:%s:%d"%[id,day],"source":"STREAM_POST","category":"SCENE","day":day,"order":0,"priority":2,"id":id,"person":str(p.get("name",id)),"profile":true,"data":data}

static func capture(c: Dictionary,s: Dictionary,day: int) -> void:
	var state := _dict(s.get("stream_journal"))
	if day<1 or int(state.get("last_day",0))>=day: return
	var posts := _array(state.get("posts"))
	var authors := _dict(state.get("authors"))
	var candidates: Array = []
	for raw in _array(c.get("faceit_players")):
		var p := _dict(raw)
		if not _eligible(p): continue
		var id := str(p["id"])
		var author := _dict(authors.get(id))
		if day-int(author.get("day",-100))<3: continue
		# A stable per-author opportunity, not a shared gameplay RNG draw.
		if posmod(("%s:%d:publish"%[id,day]).hash(),7)!=0: continue
		candidates.append(p)
	candidates.sort_custom(func(a,b):
		var aa := int(_dict(authors.get(str(a["id"]))).get("day",-100))
		var bb := int(_dict(authors.get(str(b["id"]))).get("day",-100))
		if aa!=bb: return aa<bb
		return str(a["id"])<str(b["id"]))
	var scene := _scene_story(c,day) if not candidates.is_empty() else {}
	var published := 0
	for p in candidates:
		if published>=DAILY_LIMIT: break
		var id := str(p["id"])
		var author := _dict(authors.get(id))
		var row := _post(p,day,scene,str(author.get("kind","")))
		# Don't publish identical text twice in succession for one author.
		if str(row["data"]["text"])==str(author.get("text","")): continue
		posts.append(row)
		authors[id]={"day":day,"kind":row["data"]["kind"],"text":row["data"]["text"]}
		published+=1
	while posts.size()>LIMIT: posts.pop_front()
	for id in authors.keys():
		if day-int(_dict(authors[id]).get("day",0))>90: authors.erase(id)
	state["last_day"]=day
	state["posts"]=posts
	state["authors"]=authors
	s["stream_journal"]=state

static func rows(s: Dictionary) -> Array:
	return _array(_dict(s.get("stream_journal")).get("posts"))
