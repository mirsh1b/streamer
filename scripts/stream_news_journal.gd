extends RefCounted
# Fictional in-game editorial posts, independent of gameplay RNG and rendering.
# A bounded journal freezes each post at the day boundary; old saves start
# publishing prospectively, never receive invented historical activity.
const Special = preload("res://scripts/special_npc.gd")
const MatchArchive = preload("res://scripts/profile_match_archive.gd")
const MatchSnapshot = preload("res://scripts/news_event_snapshot.gd")
const LIMIT := 180
const DAILY_LIMIT := 6
const AUTHOR_LIMIT := 8
const COMMENT_DAILY_LIMIT := 4
const THREAD_LIMIT := 3
const COMMENT_AGE := 45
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

const PERSONAL_POSTS = [[["Да блин, опять мид без флешки.","Mid without a flash again, damn it."],["Кнопка мут сегодня мой лучший друг.","Mute is my best friend today."],["Сука, дайте нормально поставить плент.","For fuck's sake, let me plant."],["Чат, не учите меня закупаться.","Chat, stop teaching me how to buy."],["Почему у всех план появляется после смерти?","Why does everyone get a plan after dying?"],["Не трогайте мою сенсу.","Leave my sensitivity alone."],["Я уже с монитором спорю.","I'm arguing with my monitor now."],["Кто придумал эту лестницу?","Who designed these stairs?"],["Хочу один раунд без крика.","I want one round without shouting."],["Гениальный план: сначала подумать.","Brilliant plan: think first."],["На сегодня хватит нервов.","Enough stress for today."],["Не надо пикать втроём по очереди!","Stop peeking one by one!"],["Где кнопка отменить тильт?","Where is the undo tilt button?"],["Я не диспетчер аэропорта, коллы короче.","I'm not air traffic control. Shorter calls."],["Пять минут тишины, пожалуйста.","Five minutes of silence, please."],["Боже, какой же дорогой этот промах.","God, that miss was expensive."],["Не буду менять мышку из-за одного раунда.","Not changing my mouse over one round."],["Чат, дышим. Я тоже попробую.","Chat, breathe. I'll try too."],["Эко не означает выключить мозг.","Eco doesn't mean switching your brain off."],["Всё, сначала кофе, потом рейтинг.","Coffee first, rating later."]],[["Размен начинается до первого контакта.","Trading starts before first contact."],["Хочу проверить новые тайминги на демке.","Want to check new timings in a demo."],["Информация дороже лишнего пика.","Information is worth more than an extra peek."],["Плохая позиция не лечится аимом.","Aim cannot fix bad positioning."],["Смотрю не на фраги, а на пространство.","I'm watching space, not kills."],["Сейв иногда лучший колл.","Saving is sometimes the best call."],["Надо изучить экономику соперника.","Need to study the enemy economy."],["Одна хорошая флешка меняет раунд.","One good flash changes a round."],["Ранний контакт не всегда нужен.","Early contact isn't always necessary."],["Сегодня разберу свои решения на ретейке.","Today I'll review my retake decisions."],["Стабильный первый выстрел важнее скорости.","A consistent first shot matters more than speed."],["Проверю, где теряю инициативу.","I'll check where I lose initiative."],["У каждого выхода должна быть цель.","Every push needs a purpose."],["Не путайте агрессию с суетой.","Don't confuse aggression with panic."],["Дисциплина на антиэко недооценена.","Anti-eco discipline is underrated."],["Хочу меньше лишних перетяжек.","Want fewer unnecessary rotations."],["Хороший колл оставляет варианты.","A good call leaves options."],["Сначала структура, потом импровизация.","Structure first, improvisation second."],["Полезно пересмотреть даже выигранные раунды.","Even won rounds are worth reviewing."],["Сегодня тренирую терпение.","Practicing patience today."]],[["Мой коврик официально министр обороны.","My mousepad is officially defense minister."],["Если голубь на мираже не даёт инфу, зачем он там?","If the Mirage pigeon gives no info, why is it there?"],["Купил дигл морально, денег не хватило.","Bought a Deagle spiritually. Couldn't afford it."],["Чат, у флешки есть диплом по офтальмологии?","Chat, does a flashbang have an ophthalmology degree?"],["Моя сенса сегодня проходит собеседование.","My sensitivity is interviewing for a job today."],["Клавиатура требует отпуск.","My keyboard demands a vacation."],["План на раунд: не стать планом соперника.","Round plan: don't become the enemy's plan."],["Кто поставил холодильник в мою позиционку?","Who put a fridge in my positioning?"],["Мысленно уже на мейджоре, физически на кухне.","Mentally at the Major, physically in the kitchen."],["Мой смок имеет собственную карьеру.","My smoke has its own career."],["Если долго смотреть на радар, радар смотрит на тебя.","Stare at the radar long enough and it stares back."],["Дигл — это лотерея с красивым звуком.","Deagle is a lottery with a nice sound."],["Сегодня мой тренер — бутерброд.","My coach today is a sandwich."],["Предлагаю добавить тактический тапок.","I propose adding a tactical slipper."],["У мышки пять кнопок, у меня семь сомнений.","My mouse has five buttons, I have seven doubts."],["Чат, голосуем: чай или ещё одна ошибка?","Chat, vote: tea or another mistake?"],["Моя экономика держится на вере.","My economy runs on faith."],["Смок улетел получать высшее образование.","My smoke flew off to get a degree."],["Радар красивый, надо иногда смотреть.","Nice radar. Should look at it sometimes."],["Официально объявляю диван тренировочной базой.","I officially declare the couch a training facility."]],[["Пора поднимать планку.","Time to raise the bar."],["Не хочу просто играть, хочу диктовать темп.","I don't just want to play, I want to dictate the pace."],["Скоро покажу, зачем столько тренировался.","Soon I'll show why I practiced so much."],["Соперникам тоже нужна разминка. Мне нет.","Opponents need a warmup too. I don't."],["Хочу быть игроком, которого боятся пикать.","I want to be the player nobody wants to peek."],["Мой следующий рубеж ещё впереди.","My next milestone is still ahead."],["Красивые цифры приятно видеть, но хочется больше.","Nice numbers, but I want more."],["Пусть игра говорит за меня.","Let the game speak for me."],["На сервере титулы не помогают.","Titles don't help on the server."],["Сегодня настрой боевой.","Feeling competitive today."],["Хочу выиграть именно сложную карту.","I want to win the difficult map."],["Слабые места — временное явление.","Weaknesses are temporary."],["Мне интереснее играть против сильных.","I'd rather play against strong opponents."],["Пора перестать довольствоваться средним.","Time to stop settling for average."],["Буду работать, пока не стану неудобным соперником.","I'll work until I'm a nightmare to play against."],["Никакой магии, только часы работы.","No magic, just hours of work."],["Не собираюсь останавливаться на одном уровне.","Not stopping at one level."],["Сегодня проверим пределы.","Let's test the limits today."],["Хочу, чтобы мои решения запоминали.","I want my decisions to be remembered."],["Уверенность надо подтверждать игрой.","Confidence needs to be backed up in game."]],[["Чат, как у вас день?","Chat, how's your day?"],["Сегодня хочется просто хороших каток.","Just want some good games today."],["Не забывайте отдыхать между матчами.","Remember to rest between games."],["Люблю, когда команда нормально общается.","Love it when the team communicates well."],["Кто сегодня тренирует гранаты?","Who's practicing utility today?"],["Хочу попробовать другую карту на разминке.","Want to try a different warmup map."],["Спасибо всем, кто заглядывает на стрим.","Thanks to everyone stopping by the stream."],["Не обязательно каждый день бить рекорды.","You don't need to break records every day."],["Иногда полезно просто послушать тиммейта.","Sometimes it's useful to just listen to a teammate."],["Какой у вас любимый пистолет?","What's your favorite pistol?"],["Сегодня без гонки за цифрами.","No chasing numbers today."],["Хороший настрой тоже часть подготовки.","A good mood is part of preparation too."],["Давайте без токсичности хотя бы сегодня.","Let's keep it non-toxic at least today."],["Хочу найти пару новых раскидок.","Want to find a couple of new lineups."],["После игры надо обязательно размяться.","Remember to stretch after playing."],["Чат, берегите сон.","Chat, protect your sleep."],["Интересно смотреть, как люди учатся играть.","It's interesting watching people learn the game."],["Удачи тем, кто сегодня апает рейтинг.","Good luck to everyone climbing today."],["Планирую спокойный вечер с контрой.","Planning a relaxed CS evening."],["Всем хороших тиммейтов и нормального пинга.","Good teammates and decent ping to everyone."]]]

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

# Frozen official map evidence is deliberately small: ten player rows,
# identifying metadata and final scores. Never include rounds or full ledgers.
static func pro_evidence(raw: Dictionary) -> Dictionary:
	var id := int(raw.get("id",-1))
	var day := int(raw.get("day",0))
	var sa := int(raw.get("score_a",-1))
	var sb := int(raw.get("score_b",-1))
	var map_name := str(raw.get("map","")).left(40)
	if id<0 or day<1 or sa<0 or sb<0 or sa+sb==0 or map_name.is_empty(): return {}
	var rows := _array(raw.get("rows"))
	if rows.size()!=10: return {}
	var seen := {}
	var sides := [0,0]
	var board: Array=[]
	for p in rows:
		if not p is Array or p.size()<11: return {}
		var player := str(p[0]).left(128)
		var side := int(p[2])
		if player.is_empty() or seen.has(player) or side not in [0,1] or not is_finite(float(p[9])): return {}
		seen[player]=true
		sides[side]+=1
		board.append([player,str(p[1]).left(100),side,int(p[3]),int(p[4]),int(p[5]),int(p[6]),int(p[7]),int(p[8]),float(p[9]),str(p[10]).left(40)])
	if sides!=[5,5]: return {}
	return {"id":id,"day":day,"map":map_name,"event":str(raw.get("event","")).left(160),"a":str(raw.get("a","")).left(80),"b":str(raw.get("b","")).left(80),"score_a":sa,"score_b":sb,"rows":board}

static func _scene_story(c: Dictionary,day: int) -> Dictionary:
	var maps := _array(_dict(c.get("pro_stats")).get("maps"))
	var best := {}
	for i in range(maps.size()-1,maxi(-1,maps.size()-120),-1):
		var m := _dict(maps[i])
		if int(m.get("day",0))!=day-1: continue
		for p in _array(m.get("rows")):
			if not p is Array or p.size()<11 or float(p[9])<1.6: continue
			if best.is_empty() or float(p[9])>float(best["rating"]):
				best={"name":str(p[1]),"rating":float(p[9]),"map":str(m.get("map","")),"pro_map_id":int(m.get("id",-1)),"pro_player_id":str(p[0]),"pro_day":int(m["day"]),"evidence":pro_evidence(m)}
	return best

static func _post(p: Dictionary,day: int,scene: Dictionary,last_kind: String,variant: int=0) -> Dictionary:
	var id := str(p["id"])
	var voice := posmod(id.hash(),VOICES.size())
	var persona := posmod(id.hash(),PERSONAL_POSTS.size())
	var choice := posmod(("%s:%d:topic"%[id,day]).hash(),4)
	var index := posmod(("%s:%d:line"%[id,day]).hash()+variant,4)
	var match_row := _latest_match(p,day)
	var data := {"kind":"OPINION","text":"","text_en":""}
	if choice==0 and not match_row.is_empty() and last_kind!="MATCH_RECAP":
		data["kind"]="MATCH_RECAP"
		data["profile_match_id"]=str(match_row.get("profile_match_id",""))
		data["prehistory_id"]=str(match_row.get("prehistory_id",""))
		data["map"]=str(match_row["map"])
		data["kills"]=int(match_row["kills"])
		data["score"]=str(match_row.get("score",""))
		var reactions := ["Нужно закрепить результат.","Будет что пересмотреть.","На следующей карте снова с нуля.","Счёт сам за себя говорит."]
		var english := ["Need to build on that.","Something to review.","Next map starts from zero again.","The score speaks for itself."]
		data["text"]="Вчера на %s — %d фрагов. %s"%[data["map"],data["kills"],reactions[index]]
		data["text_en"]="Yesterday on %s — %d kills. %s"%[data["map"],data["kills"],english[index]]
	elif choice==1 and not scene.is_empty() and last_kind!="PRO_REACTION":
		data["kind"]="PRO_REACTION"
		data["pro_map_id"]=int(scene.get("pro_map_id",-1))
		data["pro_player_id"]=str(scene.get("pro_player_id",""))
		data["pro_day"]=int(scene.get("pro_day",0))
		var evidence := _dict(scene.get("evidence"))
		if not evidence.is_empty(): data["pro_evidence"]=evidence.duplicate(true)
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
	if data["kind"] in ["OPINION","MEME"]:
		var pool: Array=PERSONAL_POSTS[persona]
		var line_index: int=posmod(("%s:%d:personal"%[id,day]).hash()+variant,pool.size())
		var pair: Array=pool[line_index]
		data["kind"]="MEME" if persona==2 else "OPINION"
		data["text"]=pair[0]
		data["text_en"]=pair[1]
	# Plans are intentions, not scheduled or rewarded gameplay actions.
	return {"key":"stream:%s:%d"%[id,day],"source":"STREAM_POST","category":"SCENE","day":day,"order":0,"priority":2,"id":id,"person":str(p.get("name",id)),"profile":true,"data":data}

# Comments have their own bounded, deterministic daily schedule. Neither
# writing nor reading them changes friendships, Elo, activity or gameplay RNG.
const REPLIES = {
	"MATCH_RECAP":[["Сильная карта, но интересно, что было в ключевых раундах.","Главное теперь повторить это на дистанции.","Я бы ещё демку глянул, фраги не всё показывают.","Нормальный результат. Дальше будет интереснее."],["Strong map, but I'd like to see the key rounds.","The next step is repeating that over time.","I'd watch the demo too; kills don't tell the whole story.","Solid result. The next games will be interesting."]],
	"PRO_REACTION":[["На таком уровне даже одна ошибка может перевернуть карту.","Рейтинг впечатляет, но командную работу тоже надо учитывать.","Вот это повод посмотреть запись матча.","Интересно, насколько стабильно он будет так играть."],["At that level even one mistake can flip a map.","Impressive rating, but teamwork matters too.","That's a good reason to watch the replay.","Curious how consistently they can do that."]],
	"MEME":[["Чат оценит.","Слишком знакомая ситуация.","Вот тут спорить сложно.","Пожалуй, это мем дня."],["Chat will appreciate that.","Painfully familiar.","Hard to argue with that.","Might be the meme of the day."]],
	"PLAN":[["Хороший план. Главное, не перегореть.","Я бы начал с короткой разминки.","Лучше выбрать одну задачу и довести её до конца.","Посмотрим, что из этого выйдет."],["Good plan. Just don't burn out.","I'd start with a short warm-up.","Better pick one goal and finish it.","Let's see how it goes."]],
	"OPINION":[["Согласен не со всем. В матче многое зависит от состава.","Спорный момент, но мысль понятна.","Я бы не стал делать из этого универсальное правило.","В этом есть смысл, особенно на длинной дистанции."],["I don't agree with all of it. A lot depends on the lineup.","Debatable, but I get the point.","I wouldn't make that a universal rule.","That makes sense, especially over a long stretch."]],
	"PERSONAL":[["Интересно, как дальше пойдёт карьера.","Посмотрим, что покажут следующие игры.","Буду следить за результатами.","У каждого свой путь в игре."],["Curious how the career develops next.","Let's see what the next games show.","I'll keep an eye on the results.","Everyone has their own path in the game."]]
}

static func _capture_comments(c: Dictionary,state: Dictionary,posts: Array,day: int) -> void:
	var threads := _dict(state.get("threads"))
	var last := _dict(state.get("comment_authors"))
	var targets: Array = []
	var commenters: Array = []
	for raw in _array(c.get("faceit_players")):
		var p := _dict(raw)
		var id := str(p.get("id",""))
		if id.is_empty() or p.has("retired_day"): continue
		if _eligible(p) or Special.is_identity(id):
			if day-int(last.get(id,-100))>=2:
				commenters.append(p)
		if Special.is_identity(id):
			for value in _array(_dict(p.get("arthas_feed")).get("posts")):
				var m := _dict(value)
				var age := day-int(m.get("day",0))
				if age<1 or age>3 or not m.has("serial"): continue
				targets.append({"key":"npc-post:%s:%d"%[id,int(m["serial"])],"id":id,"data":m,"day":int(m["day"])})
	for raw in posts:
		var row := _dict(raw)
		var age := day-int(row.get("day",0))
		if age>=1 and age<=3 and row.has("key"): targets.append(row)
	# Retain a short thread even if the original post has left the live list.
	for key in threads.keys():
		var thread := _array(threads[key])
		if thread.is_empty() or day-int(_dict(thread.back()).get("day",0))>COMMENT_AGE: threads.erase(key)
	for id in last.keys():
		if day-int(last[id])>COMMENT_AGE: last.erase(id)
	targets.sort_custom(func(a,b):
		var aa := int(a.get("day",0))
		var bb := int(b.get("day",0))
		return aa>bb if aa!=bb else str(a.get("key",""))<str(b.get("key","")))
	var count := 0
	for target in targets:
		if count>=COMMENT_DAILY_LIMIT: break
		var key := str(target["key"])
		var thread := _array(threads.get(key))
		if thread.size()>=THREAD_LIMIT or posmod(("%s:%d:discussion"%[key,day]).hash(),3)!=0: continue
		var author := str(target.get("id",""))
		var existing := {}
		for reply in thread:
			if reply is Dictionary: existing[str(reply.get("id",""))]=true
		var chosen: Dictionary = {}
		var best := -1
		for p in commenters:
			var id := str(p["id"])
			if id==author or existing.has(id) or day-int(last.get(id,-100))<2: continue
			var weight := posmod(("%s:%s:%d:reply"%[key,id,day]).hash(),1000)
			# Prefer a variety of actual authors; no invented relationship scores.
			if weight>best:
				best=weight
				chosen=p
		if chosen.is_empty(): continue
		var id := str(chosen["id"])
		var kind := str(_dict(target.get("data")).get("kind","PERSONAL"))
		var pool: Array = REPLIES.get(kind,REPLIES["PERSONAL"])
		var index := posmod(("%s:%s:%d:word"%[id,key,day]).hash(),pool[0].size())
		var ru := str(pool[0][index])
		var en := str(pool[1][index])
		# A reply is allowed to disagree about gameplay, never fabricate a
		# personal accusation, result, chat relationship or financial event.
		var tone := "DISCUSS" if kind=="OPINION" and index<3 else "REPLY"
		var duplicate := false
		for reply in thread:
			if reply is Dictionary and str(reply.get("text",""))==ru:
				duplicate=true
				break
		if duplicate: continue
		thread.append({"id":id,"name":str(chosen.get("name",id)),"day":day,"text":ru,"text_en":en,"kind":tone})
		threads[key]=thread
		last[id]=day
		count+=1
	state["threads"]=threads
	state["comment_authors"]=last

static func comments(s: Dictionary,key: String) -> Array:
	return _array(_dict(_dict(s.get("stream_journal")).get("threads")).get(key))

static func capture(c: Dictionary,s: Dictionary,day: int) -> void:
	var state := _dict(s.get("stream_journal"))
	if day<1 or int(state.get("last_day",0))>=day: return
	var posts := _array(state.get("posts"))
	var authors := _dict(state.get("authors"))
	var by_author := _dict(state.get("by_author"))
	# Migrate retained posts from previous versions without inventing older posts.
	if not state.has("by_author"):
		for raw in posts:
			var prior := _dict(raw)
			_remember(by_author,prior)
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
		var recent := {}
		for prior in _array(by_author.get(id)):
			var text := str(_dict(_dict(prior).get("data")).get("text",""))
			if not text.is_empty(): recent[text]=true
		var row := {}
		# Try alternate existing authored lines, without changing publication
		# frequency, selecting a new event or consuming gameplay RNG.
		for variant in range(8):
			var candidate := _post(p,day,scene,str(author.get("kind","")),variant)
			var text := str(_dict(candidate.get("data")).get("text",""))
			if text.is_empty() or recent.has(text) or text==str(author.get("text","")): continue
			row=candidate
			break
		if row.is_empty(): continue
		var data := _dict(row.get("data"))
		if data.get("kind","")=="MATCH_RECAP" and (not str(data.get("profile_match_id","")).is_empty() or not str(data.get("prehistory_id","")).is_empty()):
			var card := MatchSnapshot.match_card(MatchArchive.resolve(c,id,data))
			if not card.is_empty(): data["news_match"]=card
		posts.append(row)
		_remember(by_author,row)
		authors[id]={"day":day,"kind":row["data"]["kind"],"text":row["data"]["text"]}
		published+=1
	while posts.size()>LIMIT: posts.pop_front()
	for id in authors.keys():
		if day-int(_dict(authors[id]).get("day",0))>90: authors.erase(id)
	_capture_comments(c,state,posts,day)
	state["last_day"]=day
	state["posts"]=posts
	state["authors"]=authors
	state["by_author"]=by_author
	s["stream_journal"]=state

static func _remember(by_author: Dictionary,row: Dictionary) -> void:
	var id := str(row.get("id",""))
	if id.is_empty() or not row.has("key"): return
	var entries := _array(by_author.get(id))
	for prior in entries:
		if prior is Dictionary and prior.get("key","")==row["key"]: return
	entries.append(row.duplicate(true))
	while entries.size()>AUTHOR_LIMIT: entries.pop_front()
	by_author[id]=entries

static func author_rows(s: Dictionary,id: String) -> Array:
	var state := _dict(s.get("stream_journal"))
	return _array(_dict(state.get("by_author")).get(id))

static func rows(s: Dictionary) -> Array:
	return _array(_dict(s.get("stream_journal")).get("posts"))
