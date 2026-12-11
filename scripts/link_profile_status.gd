extends RefCounted

# Fictional, bilingual LINK status writing. Four independent eight-way choices
# per context and voice: 11 * 8 * 8^4 = 360448 full combinations per language.
# Short forms intentionally trade variation count for a more natural profile.
const Identity = preload("res://scripts/identity_link.gd")
const Personality = preload("res://scripts/npc_chat_personality.gd")
const Personas = preload("res://scripts/link_profile_personas.gd")
const Daily = preload("res://scripts/mode_daily_stats.gd")
const Foundation = preload("res://scripts/identity_foundation.gd")
const Connections = preload("res://scripts/link_faceit_connections.gd")
const Contexts := {
	"GENERAL": ["Работаю над собой|Собираю свою игру|Ищу стабильность|Двигаюсь своим темпом|Начинаю с основ|Строю карьеру|Слежу за прогрессом|Проверяю свой уровень","Working on myself|Building my game|Finding consistency|Moving at my pace|Starting with basics|Building a career|Tracking progress|Testing my level","Хочу играть увереннее|Цель — меньше ошибок|Хочу лучше читать игру|Буду учиться на матчах|Хочу прибавить в решениях|Цель — стабильная форма|Пора улучшать дисциплину|Хочу расти без скачков","Want more confidence|Goal: fewer mistakes|Want better reads|Learning from matches|Want better decisions|Goal: consistent form|Time for more discipline|Want steady growth"],
	"PRO": ["Работа в составе|В фокусе командная игра|Готовлюсь к матчам|Цель — сильный сезон|Держу курс на сцену|Работаю над ролью|Командный CS в приоритете|Нужна стабильность на сцене","Working with the roster|Focused on team play|Preparing for matches|Goal: a strong season|Focused on the scene|Working on my role|Team CS comes first|Need consistency on stage","Хочу лучше играть в системе|Буду разбирать демки|Цель — сильные серии|Нужно больше сыгранности|Хочу приносить пользу составу|Пора подтянуть размены|Работаю над решениями|Хочу надёжнее играть под давлением","Want to fit the system|Reviewing demos|Goal: strong series|Need better cohesion|Want to help the roster|Time to improve trades|Working on decisions|Want reliable play under pressure"],
	"FREE": ["Пока без клуба|Свободный агент|Новая глава без команды|В поиске следующего шага|Сейчас строю путь сам|Пока играю без клуба|Открыт к следующей главе|Пока вне клубного состава","No club for now|Free agent|New chapter without a team|Looking for the next step|Building my own path|Playing without a club|Open to the next chapter|Outside a club roster for now","Хочу найти свой состав|Нужна подходящая команда|Буду поддерживать форму|Цель — попасть в систему|Хочу заслужить шанс|Пока работаю над собой|Не хочу спешить с выбором|Буду готовиться к возможностям","Want to find my roster|Need the right team|Keeping in shape|Goal: earn a spot|Want to earn a chance|Working on myself|Not rushing the choice|Preparing for opportunities"],
	"DM": ["На этой неделе был DM|Выделил время на DM|Поработал над стрельбой в DM|Записал тренировку в DM|DM в расписании|Есть время в deathmatch|Неделя с тренировками DM|Отметился в deathmatch","Played DM this week|Made time for DM|Worked on shooting in DM|Logged a DM session|DM on the schedule|Some time in deathmatch|A week with DM practice|Got some deathmatch in","Хочу чище первый выстрел|Цель — контроль спрея|Работаю над точностью|Буду подтягивать реакцию|Хочу лучше держать прицел|Цель — меньше суеты|Нужно отработать позиционирование|Хочу стабильнее стрелять","Want cleaner first shots|Goal: spray control|Working on accuracy|Improving reactions|Want better crosshair placement|Goal: less panic|Need positioning practice|Want more consistent shooting"],
	"AIM": ["Были дуэли на AIM HUB|На неделе сыграл 1×1|Проверил себя в дуэлях|Поиграл AIM HUB|Есть новые дуэли в истории|Отметился в 1×1|Дуэльная неделя|Взялся за дуэли","Played AIM HUB duels|Played 1v1 this week|Tested myself in duels|Got some AIM HUB games in|New duels in the log|Played some 1v1|A duel week|Got into duels","Хочу увереннее играть контакты|Цель — точность в дуэлях|Буду работать над движением|Хочу быстрее адаптироваться|Надо улучшать тайминги|Хочу чище открываться|Цель — стабильность в 1×1|Буду искать свои ошибки","Want more confident fights|Goal: duel accuracy|Working on movement|Want to adapt faster|Need better timings|Want cleaner peeks|Goal: consistent 1v1|Looking for my mistakes"],
	"WIN": ["Забрали турнир|Есть новый трофей|Турнир выигран|Кубок наш|Закрыли турнир победой|Новый титул в коллекции|Дошли до победы|Чемпионский результат","Won the tournament|A new trophy|Tournament won|The cup is ours|Finished with a win|New title in the collection|Made it to victory|A championship result","Теперь можно выдохнуть|Пора немного отдохнуть|Хочу запомнить этот момент|Дальше готовиться заново|Спасибо за поддержку|Нужно закрепить уровень|Следующая цель впереди|Хочу снова пережить такое","Time to breathe|Time for a little rest|Want to remember this|Back to preparation next|Thanks for the support|Need to maintain the level|Next goal ahead|Want to feel this again"],
	"LOSS": ["Турнир без титула|Турнир не забрали|Не получилось выиграть турнир|Закончили без кубка|На турнире не дошли до победы|Не наш турнир|В этот раз без трофея|Турнир завершён, результата не хватило","No title this tournament|Didn't win the tournament|Couldn't win the event|Finished without the cup|Didn't reach victory|Not our tournament|No trophy this time|Event over, fell short","Хочу исправить ошибки|Пора разбирать игру|Буду возвращать форму|Извините, что не дожали|Нужно перезагрузиться|Вернусь к тренировкам|Следующий шанс надо использовать|Пора перестроить подготовку","Want to fix mistakes|Time to review games|Working to regain form|Sorry we fell short|Need a reset|Back to practice|Need to take the next chance|Time to rethink preparation"],
	"MVP": ["Получил MVP турнира|Новая медаль MVP|Есть MVP в коллекции|Турнир принёс MVP|Отметили мою игру наградой MVP|Добавилась награда MVP|MVP этого турнира|Ещё одна индивидуальная награда MVP","Received tournament MVP|A new MVP medal|MVP in the collection|Event brought an MVP|My play earned MVP|Added an MVP award|MVP of this event|Another individual MVP award","Спасибо всем за поддержку|Хочу подтвердить уровень|Приятно видеть результат|Цель — повторить форму|Нужно идти дальше|Не хочу останавливаться|Пора готовиться к следующему|Буду держать планку","Thanks for the support|Want to prove the level|Nice to see results|Goal: repeat the form|Need to keep going|Not stopping here|Time to prepare for the next one|Keeping the standard"],
	"TEAM": ["Новый состав|Перехожу в новую команду|Новая глава в клубе|Теперь в другом составе|Начинаю с новой командой|Новый клубный этап|Смена команды|Впереди работа с новым составом","New roster|Joining a new team|New club chapter|With a different roster now|Starting with a new team|New club stage|Changed teams|Work with a new roster ahead","Хочу вписаться в систему|Буду знакомиться с ролями|Цель — сыгранность|Нужно заслужить доверие|Хочу принести пользу|Буду работать с ребятами|Пора строить коммуникацию|Хочу хороший старт","Want to fit the system|Learning the roles|Goal: cohesion|Need to earn trust|Want to contribute|Working with the team|Time to build comms|Want a good start"],
	"TOP": ["Попал в годовой TOP 20|Есть место в рейтинге HLTV TOP 20|Год принёс TOP 20|Мой результат отмечен в TOP 20|Новая отметка HLTV TOP 20|Вошёл в двадцатку года|Годовой рейтинг — TOP 20|Получил место в годовой двадцатке","Made annual TOP 20|A place in HLTV TOP 20|The year brought TOP 20|Recognized in TOP 20|New HLTV TOP 20 milestone|Made the year's top twenty|Annual ranking: TOP 20|Earned a place in the year's top twenty","Хочу подняться выше|Цель — подтвердить результат|Буду работать над стабильностью|Следующий год важен|Хочу сделать ещё шаг|Спасибо тем, кто верил|Пора ставить новые цели|Хочу сохранить уровень","Want to climb higher|Goal: confirm the result|Working on consistency|Next year matters|Want another step|Thanks to those who believed|Time for new goals|Want to maintain the level"],
	"FACEIT": ["На неделе были матчи FACEIT|Поиграл FACEIT|Есть свежие катки FACEIT|FACEIT в истории этой недели|Сыграл каток FACEIT|Отметился на FACEIT|Неделя с матчами FACEIT|Проверил себя на FACEIT","Played FACEIT this week|Got some FACEIT in|Fresh FACEIT games|FACEIT in this week's history|Played a FACEIT game|Logged FACEIT matches|A week with FACEIT games|Tested myself on FACEIT","Хочу стабильный гринд|Цель — улучшить игру|Буду следить за решениями|Хочу меньше отдавать раунды|Работаю над коммуникацией|Цель — сильнее играть клатчи|Хочу прибавить в рейтинге|Буду разбирать ошибки","Want a steady grind|Goal: improve my game|Watching my decisions|Want to give away fewer rounds|Working on comms|Goal: stronger clutches|Want to climb in rating|Reviewing mistakes"]
}
const Voices := {
	"CALM": ["Без спешки|Спокойно|Шаг за шагом|В своём темпе|Без лишних эмоций|Смотрю на дистанцию|Не тороплю события|С холодной головой","No rush|Staying calm|Step by step|At my pace|No extra emotion|Looking at the long run|Not rushing things|Keeping a cool head"],
	"COMPETITIVE": ["Хочу большего|Не довольствуюсь средним|Моя планка выше|Результат важнее слов|Только вперёд|Надо доказывать игрой|Не собираюсь сдаваться|Мне нужен следующий уровень","Want more|Not settling for average|My standard is higher|Results over words|Only forward|Prove it in game|Not giving up|Need the next level"],
	"WARM": ["Всем добра|Спасибо, что рядом|Всем хороших игр|Увидимся в игре|Берегите себя|Ценю поддержку|Всем удачи|Рад вашим сообщениям","Much love|Thanks for being here|Good games everyone|See you in game|Take care|Appreciate the support|Good luck everyone|Glad to hear from you"],
	"RESERVED": ["Без лишних слов|Пока так|Коротко о главном|Всё по делу|Дальше видно будет|Остальное потом|Без шума|На связи","Few words|That's it for now|Short version|Straight to the point|We'll see|More later|No noise|Around"],
	"ANALYTICAL": ["Сначала факты|Смотрю на детали|Важна дисциплина|Решения важнее эмоций|Работаю системно|Ставлю конкретные цели|Оцениваю дистанцию|Нужен объективный разбор","Facts first|Looking at details|Discipline matters|Decisions over emotion|Working systematically|Setting concrete goals|Evaluating the long run|Need objective review"],
	"IMPULSIVE": ["Ну погнали|Блин, столько работы|Кайф от игры|Не буду сидеть на месте|Эмоций хватает|Пора собраться|Надо же двигаться|Вот такая история","Here we go|Damn, lots of work|Love the game|Not sitting still|Plenty of emotion|Time to focus|Gotta keep moving|That's the story"],
	"LOYAL": ["Уважение к своим|Команда важнее эго|Ценю доверие|Респект тиммейтам|Без поиска виноватых|Вместе сильнее|Держусь своих принципов|Уважение взаимно","Respect my people|Team over ego|Value trust|Respect teammates|No blame games|Stronger together|Sticking to my principles|Mutual respect"],
	"AMBITIOUS": ["Хочу выйти выше|Следующая цель больше|Не вижу потолка|Мечты требуют работы|Это только начало|Целюсь выше|Не стою на месте|Хочу оставить след","Want to rise higher|Next goal is bigger|No ceiling in sight|Dreams take work|Only the beginning|Aiming higher|Not standing still|Want to leave a mark"]
}
const Endings := ["Дальше — больше|Всё впереди|До следующей главы|Работа продолжается|День за днём|Главное — игра|Следующий шаг впереди|Увидимся на сервере","More to come|All ahead|Until the next chapter|Work continues|Day by day|Game comes first|Next step ahead|See you on the server"]
const FULL_VARIANTS := 4096
const FULL_CORPUS := 360448

static func _part(row: Array,column: int,index: int) -> String:
	return str(row[column]).split("|")[index]

static func render(topic: String,voice: String,variant: int,language: String,length: int=4) -> String:
	var row: Array=Contexts.get(topic,Contexts["GENERAL"])
	var tone: Array=Voices.get(voice,Voices["CALM"])
	var lang := 0 if language=="ru" else 1
	var n := posmod(variant,FULL_VARIANTS)
	var first := _part(row,lang,n%8)
	var goal := _part(row,lang+2,(n>>3)%8)
	var sign := _part(tone,lang,(n>>6)%8)
	var end := _part(Endings,lang,(n>>9)%8)
	if length<=1: return first+"."
	if length==2: return first+". "+goal+"."
	if length==3: return first+". "+goal+". "+sign+"."
	return first+". "+goal+". "+sign+". "+end+"."

static func _build(person: Dictionary,topic: String,day: int,detail: String,source: String,attempt: int=0) -> Dictionary:
	var id := str(person.get("id",""))
	var traits := Personality.traits(id)
	var voice := Personas.style(person,str(traits.get("style","CALM")))
	var n := posmod((id+"/bio/"+str(day)+"/"+topic+"/"+source+"/"+str(attempt)).hash(),FULL_VARIANTS)
	var length := 2+posmod((id+"/bio-length/"+str(day)).hash(),3)
	if voice=="RESERVED": length=mini(length,2)
	var ru := render(topic,voice,n,"ru",length)
	var en := render(topic,voice,n,"en",length)
	# Preserve the actual event clause; individual phrases are aspirations or
	# reactions, not imported real-world results. Long forms are kept for
	# occasional updates rather than forcing identical four-sentence bios.
	var personal_ru := Personas.phrase(person,topic,n>>3,"ru")
	var personal_en := Personas.phrase(person,topic,n>>3,"en")
	if not personal_ru.is_empty() and not personal_en.is_empty():
		ru=_part(Contexts.get(topic,Contexts["GENERAL"]),0,n%8)+". "+personal_ru+"."
		en=_part(Contexts.get(topic,Contexts["GENERAL"]),1,n%8)+". "+personal_en+"."
		if length>=3 and voice!="RESERVED":
			ru+=" "+_part(Voices.get(voice,Voices["CALM"]),0,(n>>6)%8)+"."
			en+=" "+_part(Voices.get(voice,Voices["CALM"]),1,(n>>6)%8)+"."
	return {"day":day,"topic":topic,"voice":voice,"ru":ru,"en":en,"detail":detail,"source":source}

static func current(person: Dictionary,id: String,today: int) -> Dictionary:
	if Identity.npc_identity(person,id).is_empty(): return {}
	var row: Variant=person.get(Identity.FIELD,{}).get("profile_status",{})
	if not row is Dictionary or not row.get("ru") is String or not row.get("en") is String: return {}
	if int(row.get("day",0))<1 or int(row.get("day",0))>today: return {}
	return row

static func _write(person: Dictionary,topic: String,day: int,detail: String="",source: String="weekly",recovery_faceit: bool=false) -> void:
	if day<1 or person.is_read_only() or bool(person.get("retired",false)) or person.has("retired_day"): return
	if not Identity.initialize_npc(person): return
	var owner: Dictionary=person[Identity.FIELD]
	if owner.is_read_only(): return
	var raw: Variant=owner.get("profile_status",{})
	if raw is Dictionary and int(raw.get("day",0))>day: return
	var prior := current(person,str(person["id"]),day)
	if not prior.is_empty() and int(prior["day"])==day and prior.get("source")==source: return
	var status := _build(person,topic,day,detail,source)
	# Avoid repeating the last displayed description on consecutive updates.
	for attempt in range(1,5):
		if prior.is_empty() or (status["ru"]!=prior.get("ru") and status["en"]!=prior.get("en")): break
		status=_build(person,topic,day,detail,source,attempt)
	if recovery_faceit:
		var n := posmod((str(person["id"])+"/recover/"+str(day)).hash(),4)
		var ru := ["После неудачного турнира снова играю FACEIT. Надо вернуть форму.","Турнир не забрали. Гринжу FACEIT, хочу исправить ошибки.","Без трофея, извините. Сейчас катки на FACEIT и работа над собой.","Турнир остался позади. Возвращаюсь к форме через FACEIT."]
		var en := ["Playing FACEIT after a disappointing tournament. Need to regain form.","No tournament win. Grinding FACEIT and fixing mistakes.","No trophy, sorry. FACEIT games and working on myself now.","Tournament behind me. Rebuilding form through FACEIT."]
		var personal_ru := Personas.phrase(person,"FACEIT",n,"ru")
		var personal_en := Personas.phrase(person,"FACEIT",n,"en")
		status["ru"]=ru[n]+(" "+personal_ru+"." if not personal_ru.is_empty() else "")
		status["en"]=en[n]+(" "+personal_en+"." if not personal_en.is_empty() else "")
		status["requires_public_faceit"]=true
	owner["profile_status"]=status

# Weekly call is staggered, cheap, and has no simulation RNG. No private
# FACEIT aliases, fatigue, finances, relationships or private chat are read.
static func faceit_snapshot(c: Dictionary) -> Dictionary:
	var service: Variant=c.get("darknet_service",{})
	if not service is Dictionary or not service.get("active",{}) is Dictionary or not service.get("npc_active",{}) is Dictionary: return {}
	for worker in service.get("npc_active",{}).values():
		if not worker is Dictionary: return {}
	return Foundation.snapshot(c)

static func _public_faceit(person: Dictionary,snapshot: Dictionary) -> bool:
	if snapshot.is_empty() or not snapshot.get("issues",[]).is_empty() or not Connections.npc_connected(person): return false
	var id := str(person.get("id",""))
	var uid := Connections.primary_uid(person)
	var entry: Dictionary=snapshot.get("accounts",{}).get(uid,{})
	return not snapshot.get("conflicts",{}).has(uid) and entry.get("owner_id")==id and entry.get("holder_id")==id and entry.get("slot")==id and not bool(entry.get("loan",false))

static func weekly(c: Dictionary,person: Dictionary,day: int,snapshot: Dictionary) -> void:
	var id := str(person.get("id",""))
	var uid := Identity.uid_for(id)
	if uid.is_empty() or id=="you" or posmod(day,7)!=posmod(uid.hash(),7): return
	var old := current(person,id,day)
	if not old.is_empty() and day-int(old["day"])<7: return
	var club := str(person.get("career_life",{}).get("club",""))
	var topic := "PRO" if not club.is_empty() else "GENERAL"
	var choices: Array=[topic]
	if club.is_empty(): choices.append("FREE")
	var dm := Daily.report(c.get("cybershoke",{}),id,day,7)
	for entry in dm["days"].values():
		if entry is Dictionary and not entry.get("weapons",{}).is_empty():
			choices.append("DM")
			break
	var aim := Daily.report(c.get("aim_hub",{}),id,day,7)
	for entry in aim["days"].values():
		if entry is Dictionary and int(entry.get("played",0))>0:
			choices.append("AIM")
			break
	var recovery_faceit := false
	if _public_faceit(person,snapshot):
		var history: Variant=person.get("faceit_account_payload",{}).get("history",person.get("history",[]))
		if history is Array:
			for row in history:
				if not row is Dictionary or not row.get("won") is bool or row.has("prehistory_id") or bool(row.get("generated_history",false)): continue
				var stamp := int(row.get("day",0))
				if stamp>=maxi(1,day-6) and stamp<=day:
					if not "FACEIT" in choices: choices.append("FACEIT")
					if not old.is_empty() and old.get("topic")=="LOSS" and str(old.get("source","")).begins_with("tournament:") and stamp>int(old["day"]) and day-int(old["day"])<=14:
						recovery_faceit=true
	topic=str(choices[posmod((uid+"/weekly/"+str(day)).hash(),choices.size())])
	if recovery_faceit:
		_write(person,"FACEIT",day,"","weekly",true)
	else:
		_write(person,topic,day)

static func tournament(c: Dictionary,event: Dictionary,day: int,event_key: String,mvp_id: String) -> void:
	if bool(c.get("_world_generation_active",false)): return
	var players: Dictionary=event.get("award_players",{})
	var champion := str(event.get("champion",""))
	if champion.is_empty(): return
	for person in c.get("faceit_players",[]):
		if not person is Dictionary: continue
		var id := str(person.get("id",""))
		var entry: Variant=players.get(id)
		if not entry is Dictionary or int(entry.get("maps",0))<=0: continue
		var won := int(entry.get("clubs",{}).get(champion,0))>0
		var topic := "WIN" if won else "MVP" if id==mvp_id else "LOSS"
		_write(person,topic,day,str(event.get("name","")),"tournament:"+event_key)

static func team(person: Dictionary,day: int,tag: String) -> void:
	if tag.is_empty():
		_write(person,"FREE",day,"","team:FREE")
		return
	_write(person,"TEAM",day,tag,"team:"+tag)

static func top20(c: Dictionary,day: int,year: int,top: Array) -> void:
	if bool(c.get("_world_generation_active",false)): return
	var ids := {}
	for row in top:
		if row is Dictionary: ids[str(row.get("id",""))]=int(row.get("rank",0))
	for person in c.get("faceit_players",[]):
		if person is Dictionary and ids.has(str(person.get("id",""))):
			_write(person,"TOP",day,str(year)+" · #"+str(ids[str(person["id"])]),"annual:"+str(year))
