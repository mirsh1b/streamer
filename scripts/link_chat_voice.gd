extends RefCounted

# Bilingual authored clauses, not a stored list of near-identical messages.
# Full variants contain four independent semantic choices. Short variants are
# deliberately preferred for laconic NPCs. No RNG used by the world simulator.
const Personality = preload("res://scripts/npc_chat_personality.gd")
const VOICES := {
	"CALM": ["если коротко|без спешки|по ощущениям|пока так вижу|скажу как есть|если без эмоций|не буду торопиться с выводами|пока думаю так", "In short|No hurry|My impression|As I see it so far|I'll say it as it is|Putting feelings aside|Not jumping to conclusions|For now I think this", "на дистанции виднее|один день ничего не решает|без крайностей|время всё расставит|главное не накручивать себя|лучше сохранить концентрацию|не стоит дёргаться|сначала надо выдохнуть", "The long run tells more|One day settles nothing|No extremes|Time will tell|No point winding myself up|Better stay focused|No need to panic|First, breathe"],
	"COMPETITIVE": ["смотри|вот что важно|по игре|если по факту|скажу прямо|на мой взгляд|по результату|вот мой вывод", "Look|Here's what matters|Game-wise|Fact is|I'll be direct|In my view|Going by the result|Here's my takeaway", "планку надо держать|расслабляться рано|сравнивать надо с сильными|результат надо подтверждать|важна стабильность под давлением|на словах ничего не выиграть|не хочу довольствоваться средним|проверка будет в следующей игре", "Keep the standard up|Too early to relax|Measure against strong players|Back results up|Consistency under pressure matters|Talk wins nothing|Average isn't enough for me|The next game is the test"],
	"WARM": ["слушай|бро|если интересно|кстати|хочу тебе сказать|между нами|если по-дружески|рад пообщаться", "Hey|Mate|If you're curious|By the way|Wanted to tell you|Between us|As a friend|Good to talk", "удачи тебе дальше|береги себя|без обид|приятнее играть с нормальными людьми|надеюсь у тебя всё хорошо|не забывай отдыхать|давай общаться нормально|спасибо что выслушал", "Good luck to you|Take care|No hard feelings|Good people make games better|Hope you're doing well|Remember to rest|Let's keep things friendly|Thanks for listening"],
	"RESERVED": ["короче|пару слов|без подробностей|если вкратце|просто скажу|без длинных речей|между делом|так вот", "Briefly|A few words|Without details|Short version|Just saying|No long speeches|In passing|So", "на этом всё|лишнего не скажу|без длинных обсуждений|остальное потом|это всё что хотел сказать|не вижу смысла раздувать|оставлю это здесь|дальше по ситуации", "That's all|Nothing extra to add|No long discussion|The rest later|That's what I wanted to say|No point making it bigger|Leaving it here|We'll see"],
	"ANALYTICAL": ["если разобрать|по моим наблюдениям|судя по игре|если смотреть на детали|с учётом контекста|по ходу матча|если отделить эмоции|вот что заметил", "Breaking it down|From what I observed|Judging by the game|Looking at the details|Given the context|During the match|Putting emotions aside|Here's what I noticed", "надо отделять причину от следствия|лучше проверить по демке|сначала факты потом выводы|интересны повторяющиеся ошибки|одна цифра не описывает всю игру|важна воспроизводимость решений|проверю на следующих матчах|стоит сравнить с обычным уровнем", "Separate cause and effect|Better check the demo|Facts before conclusions|Recurring mistakes matter|One number cannot describe a game|Repeatable decisions matter|Check against later games|Compare with the usual level"],
	"IMPULSIVE": ["блин|ё-моё|ну и дела|честно|вот это да|капец|ух|не могу промолчать", "Damn|Man|What a thing|Seriously|Well then|Jeez|Whew|Had to say it", "эмоции потом отпустят|сейчас бы не наломать дров|лучше без лишнего кипиша|пойду переварю это|не хочу залипать на этом|надо переключиться|не буду заводиться дальше|главное не сорваться на людей", "The feeling will pass|Don't make it worse now|No need for more drama|Need to digest this|Don't want to dwell on it|Time to reset|Not getting more wound up|Don't take it out on people"],
	"LOYAL": ["если говорить за себя|по поводу команды|как тиммейт скажу|между своими|с учётом ребят|думаю о составе|если говорить о нас|вот что меня волнует", "Speaking for myself|About the team|As a teammate|Among friends|Thinking of the guys|Considering the roster|Speaking about us|Here's what concerns me", "своих бросать не надо|доверие важнее одной карты|не стоит валить всё на одного|вместе проще исправить ошибки|отношения надо беречь|нужна взаимная поддержка|уважение должно быть обоюдным|договорённости надо соблюдать", "Don't abandon your people|Trust beats one map|Don't pin everything on one person|Fixing things together is easier|Protect relationships|We need mutual support|Respect goes both ways|Keep agreements"],
	"AMBITIOUS": ["если смотреть вперёд|по поводу прогресса|вот о чём думаю|с прицелом на будущее|по своим целям|хочу обсудить|смотрю дальше|для себя решил", "Looking ahead|About progress|Here's what I'm thinking|Thinking about the future|Regarding my goals|Wanted to discuss this|Looking beyond this|I've decided for myself", "хочу выйти на новый уровень|надо строить стабильность|это часть пути|следующая цель выше|важно не стоять на месте|прогресс требует времени|не буду ограничиваться этим|надо заслужить следующий шаг", "I want the next level|Build consistency|Part of the journey|The next goal is higher|Don't stand still|Progress takes time|Won't stop here|Earn the next step"]
}
const EVENTS := {
	"WIN": ["победа в копилку|приятно забрать карту|матч закончился в нашу пользу|результатом доволен", "A win in the bank|Nice to take the map|Match went our way|Happy with the result", "хочется закрепить результат|победу тоже полезно разобрать|не стоит переоценивать одну игру|следующую надо начинать с нуля", "Want to build on it|Wins are worth reviewing too|Don't overrate one game|Start the next one from scratch"],
	"LOSS": ["проиграли эту карту|не наш результат|матч остался за соперником|не удалось взять победу", "Lost this map|Not our result|Opponent took the match|Couldn't get the win", "не хочется отыгрываться на эмоциях|стоит понять что можно улучшить|одна потеря очков не конец|лучше вернуть концентрацию", "Don't chase it emotionally|Find something to improve|One loss of points isn't the end|Better regain focus"],
	"CLOSE_WIN": ["вытащили близкую карту|взяли матч с минимальным запасом|победа на тоненького|закрыли очень плотный счёт", "Pulled out a close map|Won with little margin|Narrow victory|Closed a very tight score", "такие концовки надо отрабатывать|в близких играх важна дисциплина|пара раундов могла всё перевернуть|с таким запасом нельзя терять внимание", "Practice those finishes|Close games need discipline|A couple of rounds could flip it|Can't lose focus with that margin"],
	"CLOSE_LOSS": ["чуть не дожали|отдали близкую карту|совсем немного не хватило до победы|обидно проиграть с таким счётом", "Just couldn't close it|Lost a close map|Very little separated us from a win|Tough score to lose by", "плотная игра не повод всё ломать|надо разобрать решающие раунды|в следующий раз нужен запас|важно не делать поспешных выводов", "A close game isn't reason to rebuild everything|Review the deciding rounds|Need a margin next time|Avoid hasty conclusions"],
	"BIG_WIN": ["забрали карту с хорошим запасом|уверенно победили по счёту|сегодня разница в раундах большая|закрыли с заметным преимуществом", "Took the map with a good margin|Clear win on the scoreboard|Big round difference today|Closed with a sizeable lead", "важно не зазнаться|сильнее соперник проверит этот уровень|не все карты будут такими|хочу сохранить качество и дальше", "Don't get cocky|A stronger opponent will test this level|Not every map will look like this|Want to keep the quality up"],
	"BIG_LOSS": ["тяжёлая карта по счёту|соперник забрал намного больше раундов|проигрыш с большим разрывом|результат совсем не тот что хотелось", "Rough map on the scoreboard|Opponents took far more rounds|Lost by a big margin|Far from the result I wanted", "надо разобрать игру без истерики|такой разрыв стоит изучить|не хочу переносить это настроение на следующий матч|лучше искать решение чем виноватого", "Review without losing it|That margin deserves study|Don't carry the mood into the next game|Find solutions rather than blame"],
	"CARRY": ["у тебя получилась сильная карта|твоя личная статистика выделялась|хороший индивидуальный результат|по рейтингу ты сыграл заметно выше обычной планки", "Strong map from you|Your individual stats stood out|Good individual result|Your rating was well above a normal benchmark", "такой уровень стоит закрепить|результат важнее красивых слов|не надо пытаться повторить это любой ценой|интересно увидеть стабильность дальше", "Build on that level|Results matter more than nice words|Don't force a repeat at any cost|Interesting to see consistency"],
	"STRUGGLE": ["непростая карта у тебя вышла|по рейтингу игра не задалась|тяжёлый личный результат|сегодня по цифрам было сложнее", "A difficult map for you|Rating didn't go your way|Tough individual result|Harder today by the numbers", "не суди себя по одной карте|полезно разобрать что можно поменять|не стоит давить на себя сильнее|следующая игра начинается с нуля", "Don't judge yourself on one map|Review what could change|No need to put more pressure on yourself|Next game starts fresh"],
	"CONFLICT": ["спор за роли получился напряжённый|по позициям мы не совпали|неприятный разговор о ролях|надо вернуться к вопросу распределения позиций", "Role discussion got tense|We disagreed about positions|Unpleasant role discussion|Need to revisit who plays where", "лучше договориться до игры|не хочу продолжать спор на эмоциях|надо выслушать друг друга|позиции стоит обсуждать конкретно", "Agree before playing|Don't want to argue emotionally|Hear each other out|Discuss positions concretely"],
	"ADD": ["рад новому контакту|теперь можем оставаться на связи|спасибо за знакомство|хорошо что добавились", "Glad to have a new contact|We can stay in touch now|Thanks for connecting|Good to have added each other", "посмотрим как пойдёт общение|не будем торопить события|дальше всё покажет время|можно узнавать друг друга постепенно", "See how communication goes|No need to rush|Time will tell|Get to know each other gradually"],
	"PRAISE": ["спасибо за добрые слова|ценю что заметил мою игру|приятно такое услышать|поддержку услышал", "Thanks for the kind words|Appreciate you noticing my play|Nice to hear that|Heard your support", "хочется держать уровень|не буду зацикливаться на похвале|ещё есть над чем работать|постараюсь оправдать оценку", "Want to maintain the level|Won't dwell on praise|Still things to work on|Try to live up to that assessment"],
	"APOLOGY": ["услышал извинение|спасибо что поднял этот вопрос|понял твою позицию|вижу что хочешь исправить разговор", "Heard your apology|Thanks for raising it|I understand your position|I see you want to make things right", "доверие вернётся с поступками|лучше дальше общаться спокойно|посмотрим как будет дальше|не хочу повторять этот спор", "Trust comes back through actions|Talk calmly going forward|We'll see how it goes|Don't want to repeat that argument"],
	"TACTICS": ["хочу обсудить размены|есть мысль по коммуникации|стоит заранее проговорить роли|можно улучшить взаимодействие", "Want to discuss trading|A thought about communication|Discuss roles beforehand|We can improve coordination", "лучше начать с простого плана|важно не перегружать коллы|надо учитывать позиции всех|стоит проверить это в игре", "Start with a simple plan|Don't overload calls|Consider everyone's positions|Test it in game"],
	"CHECKIN": ["как у тебя дела с игрой|как в последнее время идёт карьера|как настроение после каток|что нового в тренировках", "How is your game going|How's your career lately|How are you feeling after games|Anything new in practice", "интересно как у тебя получается|можешь ответить когда будет время|хочется узнать как идёт прогресс|не обязательно отвечать прямо сейчас", "Interested in how it's going|Reply when you have time|Curious about your progress|No need to reply immediately"]
}
# Hand-written short match reactions: the scoreboard already supplies the fact,
# so quiet and busy people need not repeat it or start with a stock preamble.
const MATCH_ANGLE := {
	"CALM": ["хороший результат, без эйфории|спокойно, дальше по плану", "Good result, no euphoria|Stay calm and follow the plan", "неприятно, но одна карта не решает сезон|выдохнуть и спокойно разобрать", "Unpleasant, but one map doesn't decide a season|Breathe and review calmly"],
	"COMPETITIVE": ["результат есть, теперь держать планку|забрали, но расслабляться рано", "Result is there, now maintain the standard|Took it, too early to relax", "такой счёт меня не устраивает|надо возвращать уровень, а не искать оправдания", "That score isn't good enough for me|Get the level back, not excuses"],
	"WARM": ["приятно, когда получается. всем хороших каток|кайф, теперь можно выдохнуть", "Nice when it works out. Good games everyone|Feels good, can breathe now", "обидно, конечно. но без негатива к своим|бывает, не вешаем нос", "Hurts, sure. No negativity toward teammates|It happens, keep your head up"],
	"RESERVED": ["забрали|норм карта", "Took it|Decent map", "не дожали|не наш матч", "Couldn't close it|Not our match"],
	"ANALYTICAL": ["по счёту хорошо, но важнее какие решения сработали|победу тоже надо разобрать, не только ошибки после луза", "Good score, but which decisions worked matters more|Review wins too, not just mistakes after losses", "счёт сам по себе не объясняет ошибки. нужен разбор|посмотрю где можно было принять решение лучше", "Score alone doesn't explain mistakes. Need a review|I'll look for better decisions"],
	"IMPULSIVE": ["ух, вот это приятно|блин, наконец хороший результат", "Whew, that feels good|Damn, finally a good result", "блин, неприятно такое отдавать|капец, надо остыть перед следующей", "Damn, hurts to lose that|Jeez, need to cool down before the next one"],
	"LOYAL": ["респект своим. дальше вместе|приятно брать карты с командой", "Respect to the team. Keep going together|Nice to take maps with the team", "не будем валить всё на одного человека|разберём вместе, своих не бросаем", "Don't pin everything on one person|Review together, don't abandon teammates"],
	"AMBITIOUS": ["ещё один шаг. хочу закрепить этот уровень|не остановлюсь на одном хорошем матче", "Another step. Want to make this level stick|Won't stop at one good match", "надо расти, такой результат не финал|пора понять что мешает выйти на следующий уровень", "Need to grow, this result isn't the end|Time to identify what's holding me back"]
}
const VARIANTS_PER_PAIR := 1024

static func part(row: Array, column: int, index: int) -> String:
	return str(row[column]).split("|")[index]

static func render(event: String, tone: String, variant: int, language: String, length: int=4) -> String:
	var voice: Array=VOICES.get(tone,VOICES["CALM"])
	var topic: Array=EVENTS.get(event,EVENTS["CHECKIN"])
	var lang := 0 if language=="ru" else 1
	var n := posmod(variant,VARIANTS_PER_PAIR)
	var a := part(voice,lang,n%8)
	var b := part(topic,lang,(n>>3)%4)
	var c := part(topic,lang+2,(n>>5)%4)
	var d := part(voice,lang+2,(n>>7)%8)
	var punctuation := "?" if event=="CHECKIN" else "."
	# Short private questions invite an answer, without broadcast filler.
	if event=="CHECKIN" and length<=3:
		if length<=2: return b+punctuation
		return b+punctuation+" "+c+"."
	if length==1: return b+punctuation
	if length==2: return b+punctuation+" "+c+"."
	if length==3: return b+punctuation+" "+c+". "+d+"."
	# Full variants retain all four independent authored choices. Dropping
	# either voice clause collapses eight variants into the same message.
	return a+", "+b+punctuation+" "+c+". "+d+"."

static func compose(id: String,event: String,seed_key: String,trust: int=40,tension: int=0) -> Dictionary:
	var traits := Personality.traits(id)
	var tone := str(traits["style"])
	var variant := posmod((id+"/"+event+"/"+seed_key).hash(),VARIANTS_PER_PAIR)
	var sociability := int(traits["sociability"])
	var roll := posmod((id+seed_key+"/length").hash(),100)
	var detail := clampi(sociability+(trust>>2)-(tension>>1)+roundi((int(traits["patience"])-50)/5.0),10,95)
	if tone=="RESERVED": detail=mini(detail,30)
	var length := 4 if roll<(detail>>2) else (2 if roll<detail else 1)
	if length==2 and posmod(variant,3)==0: length=3
	# Live check-ins remain brief and conversational, even though the full
	# authored corpus also has longer distinct variants.
	if event=="CHECKIN": length=mini(length,3)
	return {"ru":render(event,tone,variant,"ru",length),"en":render(event,tone,variant,"en",length),"style":tone,"event":event,"length":length}

static func match_message(id: String,match_id: String,row: Dictionary,result: Dictionary) -> Dictionary:
	var a := int(row["team"])==0
	var own := int(result.get("our_score",0)) if a else int(result.get("enemy_score",0))
	var enemy := int(result.get("enemy_score",0)) if a else int(result.get("our_score",0))
	var won := bool(result.get("won",false))==a
	var margin := absi(own-enemy)
	var event := ("CLOSE_" if margin<=2 else "BIG_" if margin>=7 else "")+("WIN" if won else "LOSS")
	var line := compose(id,event,match_id)
	if int(line["length"])<=2:
		var angle: Array=MATCH_ANGLE[str(line["style"])]
		var choice := posmod((id+match_id+"/angle").hash(),2)
		line["ru"]=part(angle,0 if won else 2,choice)+"."
		line["en"]=part(angle,1 if won else 3,choice)+"."
	var score := "%s %d:%d · "%[str(result.get("map","")),own,enemy]
	line["ru"]=score+line["ru"]
	line["en"]=score+line["en"]
	return line

# Talkative personalities win more of the rare opportunities; a quiet NPC
# still participates when they are the only eligible member.
static func select_author(rows: Array,seed_key: String) -> Dictionary:
	var chosen: Dictionary=rows[0]
	var best := -10000
	for row in rows:
		var id := str(row["id"])
		var traits := Personality.traits(id)
		var score := posmod((id+seed_key+"/author").hash(),100)+int(traits["sociability"])/2.0
		if traits["style"]=="RESERVED": score-=20
		if traits["style"] in ["WARM","IMPULSIVE"]: score+=10
		if score>best:
			chosen=row
			best=roundi(score)
	return chosen
