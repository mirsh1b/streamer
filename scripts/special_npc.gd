extends RefCounted
# Fictional gameplay interpretation, not a biography or a statement about
# any real person's current skill, behavior, health, age or FACEIT account.
const ID := "npc_900130"
const NAME := "EvilArthas"
const START_ELO := 650
const AGE := 30
const POTENTIAL := 94.0
const START := [94.0,92.0,91.0,90.0,94.0,95.0,93.0,85.0,62.0,94.0]
const CAPS := [95.0,94.0,93.0,91.0,95.0,96.0,95.0,88.0,66.0,95.0]
const REMARK := "EVILARTHAS_WIN"
const AIM_POWER_BONUS := 2.5
const CUP_INTEREST := 0.80
const DM_DAY_CHANCE := 3
const MATCH_MESSAGE_COOLDOWN := 3
# Fictional game lines, not attributed real quotes.
const MATCH_VOICE = {"ENEMY_WIN":[["Чета изи не почувствовал","А я думал, будет сложнее.","Ладно, следующую попробуй.","Ну, этот матч был короткий.","Неплохо размялся, спасибо.","Сегодня раунды быстро закончились."],["Kinda easy, didn't even feel it.","Thought it would be harder.","Try again next game.","Well, that was a short match.","Decent warmup, thanks.","Those rounds went by quickly."]],"ENEMY_LOSS":[["Ладно, эту забрал. Следующую посмотрим.","Сегодня твоя катка, засчитано.","Ну, бывает. Не привыкай.","Вот это уже интереснее.","В этот раз я не дожал.","Ладно, зачёт по игре."],["Fine, you took this one. We'll see next time.","Your game today, credit given.","It happens. Don't get used to it.","Now that's interesting.","Didn't close it out this time.","Fine, credit for the game."]],"RESPECT":[["Стреляешь нормально. Без лишних слов.","По тебе было не так просто попасть.","Твой ник на табло заметил, если что.","Вот такие катки хотя бы интересные.","Сильная игра. Только не расслабляйся.","Нормально отыграл, признаю."],["You shoot well. No extra words needed.","You weren't easy to hit.","I noticed your name on the scoreboard.","At least games like this are interesting.","Strong game. Don't get comfortable.","You played well, I'll admit it."]],"ALLY_WIN":[["Ну вот, когда по делу играют, всё нормально.","Неплохая катка. Без лишней суеты.","Хорошо закрыли, можно дальше играть.","Вот так и надо, без споров по полматча.","Сегодня получилось.","Неплохо сыгрались на этой карте."],["See, when people focus, it works.","Decent game. No unnecessary fuss.","Closed it well. On to the next.","That's how it should be, no midgame arguments.","It worked out today.","We worked together well on that map."]],"ALLY_LOSS":[["Ладно, надо было дожимать.","В следующий раз ближе для размена.","Ну, эту карту разобрать бы.","Не та катка. Дальше посмотрим.","Пару раундов отдали просто так.","Счёт уже не изменить. Разберём ошибки."],["Fine, should have closed it.","Next time stay closer for trades.","We should review that map.","Not our game. We'll see next time.","Gave away a couple of rounds.","Can't change the score now. Review the mistakes."]],"DUEL":[["Го один на один, посмотрим без команды.","Ну что, чистый аим до 13?","На AIM проверим, если свободен.","Давай дуэль. Без рейтинга, по делу.","В 1×1 тоже так стреляешь?","Попробуем на дуэльной карте."],["One on one, let's see without the team.","Pure aim to 13?","Let's test it on AIM if you're free.","Duel, unranked, keep it focused.","Can you shoot like that in 1v1 too?","Let's try a duel map."]]}

static func wants_cup(day: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed=day*7919+619337
	return rng.randf()<CUP_INTEREST

static func duel_power(id: String,base: float) -> float:
	return minf(100.0,base+AIM_POWER_BONUS) if is_identity(id) else base

static func match_voice(topic: String,seed: int) -> Dictionary:
	var lines: Array=MATCH_VOICE.get(topic,MATCH_VOICE["RESPECT"])
	var index:=posmod(seed,lines[0].size())
	return {"ru":str(lines[0][index]),"en":str(lines[1][index])}


# Original game dialogue, not quotations attributed to a real streamer.
const VOICE = {"HELLO":[["Ну, здарова. Что по игре?","Привет. Только кратко, пожалуйста.","На связи. Чего хотел?","Здарова, есть дело?","Ну привет, слушаю.","Привет. Сегодня без лишней суеты."],["Hey. What's up with the game?","Hi. Keep it short, please.","I'm here. What's up?","Hey, got something?","Hello, I'm listening.","Hi. Keeping it simple today."]],"HELLO_WARM":[["Здарова. Нормально с тобой играть.","О, знакомый ник. Как форма?","Привет. Ну что, в форме сегодня?","Здарова. По делу общаешься, это хорошо.","О, давно не пересекались?","Привет. Что нового по каткам?"],["Hey. You're good to play with.","Oh, a familiar name. How's your form?","Hi. In good form today?","Hey. I like how you keep it focused.","Oh, been a while?","Hi. What's new in your games?"]],"PLAY":[["Я пока соло. По игре посмотрим.","Не люблю лишнюю суету в пати.","Соло проще. Роли не надо делить заранее.","Я бы лучше одну сам сыграл.","Не торопись с инвайтом. Сначала по игре посмотрим.","В пати не рвусь, если что."],["Solo for now. We'll see.","I don't like unnecessary party noise.","Solo is simpler. No roles to argue over beforehand.","I'd rather play one alone.","Don't rush the invite. Let's see how we play.","Not in a hurry to party."]],"PLAY_WARM":[["С тобой можно обсудить одну. Проверь рейтинг.","Если роли сходятся, можно попробовать.","Нормально сыгрались. Но сначала глянь, свободен ли слот.","Сильная игра важнее разговоров. Если подходим по рейтингу, обсудим.","Одну можно рассмотреть. Без лишних коллов.","Не обещаю, но с тобой вариант есть."],["We can discuss one game. Check our rating gap.","If the roles fit, we can try.","We played well. Check if there's a slot first.","Good play matters more than talk. If ratings fit, we can discuss.","Could consider one game. Keep calls short.","No promise, but it's an option with you."]],"TRAIN":[["Не надо три часа стрелять в стену. Разминка и в игру.","Тренируй то, что реально мешает выигрывать.","Если устал, ещё час тренировки не спасёт.","Посмотри свои ошибки, а не только счёт.","Короткая разминка. Потом проверка в матче.","Стабильность нужна, а не красивые цифры на тренировке."],["No need to shoot a wall for three hours. Warm up and play.","Practice what actually costs you wins.","Another hour won't fix exhaustion.","Review mistakes, not just the score.","Short warmup. Then test it in a match.","Consistency matters more than pretty practice numbers."]],"AIM":[["Сначала остановись, потом стреляй. В обратном порядке не работает.","Не меняй сенсу после каждого промаха.","Прицел должен быть там, где ждёшь голову.","Лучше одна точная пуля, чем паника на весь магазин.","Разбери, почему промахнулся, а не сколько.","Стрельба начинается до выхода из-за угла."],["Stop first, shoot second. Not the other way round.","Don't change sensitivity after every miss.","Place your crosshair where you expect the head.","One accurate shot beats a panicked magazine.","Review why you missed, not just how many.","Aim starts before you peek."]],"PRAISE":[["Ну, нормально. Главное, результат.","Спасибо. Теперь главное повторить.","Не хвали раньше времени, дальше посмотрим.","Ладно, приятно. Но катки ещё впереди.","Да обычная игра, без лишних разговоров.","Оценивай по серии матчей, не по одному."],["Not bad. Results matter.","Thanks. Now repeat it.","Don't praise too early. We'll see.","Nice to hear. More games ahead.","Just a normal game. No extra talk.","Judge a series, not one match."]],"APOLOGY":[["Ладно, забыли. Главное без повторов.","Окей. Дальше по делу.","Принял. Не будем опять спорить.","Ну бывает. Давай нормально общаться.","Хорошо. Посмотрим по игре.","Вопрос закрыт. Играй спокойно."],["Fine, move on. Don't repeat it.","Okay. Keep it focused.","Accepted. No need to argue again.","It happens. Let's talk normally.","Fine. We'll see in game.","Settled. Play calmly."]],"TEAM":[["Мне интереснее самому проверить свой уровень.","Команда — это расписание, роли и ответственность. Не только тег.","Состав выбирают по игре, не по громкому нику.","Не вижу смысла подписываться на всё подряд.","Сначала сыграй несколько карт с составом.","Если пять человек не умеют договариваться, один тег не поможет."],["I'd rather test my level myself.","A team means schedule, roles and responsibility, not just a tag.","Pick a roster by play, not a famous name.","No point signing up for everything.","Play a few maps with a roster first.","A tag won't fix five players who can't agree."]],"ROLE":[["Не надо пять человек на одну позицию.","Бери роль, на которой реально полезен.","Договоритесь до старта. Не в середине раунда.","Роль — это задача, а не звание.","Смотри на карту и состав, потом выбирай позицию.","Если не получается договориться, сыграйте по очереди."],["Don't put five players in one position.","Take the role where you're actually useful.","Agree before the start, not mid-round.","A role is a job, not a title.","Look at the map and roster before choosing.","If you can't agree, take turns."]],"ACCEPT":[["Ладно, одну сыграем. Только по делу.","Окей, я в пати. Без лишнего шума.","Одну можно. Запускай, когда готовы.","Ну всё, зашёл. Роли решим спокойно.","Ладно, проверим нашу игру вместе.","Я в лобби. Главное не спорить полматча."],["Fine, one game. Keep it focused.","Okay, I'm in. Keep it quiet.","One game. Queue when ready.","Joined. Sort roles calmly.","Fine, let's test our play together.","I'm in the lobby. No half-match arguments."]],"DECLINE":[["Не, соло пойду.","На этот раз сам сыграю.","Пока без пати. Не спамь, пожалуйста.","Не хочу сейчас собирать стак.","Сегодня предпочитаю соло.","Не сейчас. Может, в другой день."],["Nah, solo queue.","I'll play alone this time.","No party for now. Please don't spam.","Not looking to stack right now.","Prefer solo today.","Not now. Maybe another day."]]}

static func voice(topic: String,seed: int,warm: bool = false) -> Dictionary:
	var key := topic+"_WARM" if warm and VOICE.has(topic+"_WARM") else topic
	if not VOICE.has(key): return {}
	var lines: Array = VOICE[key]
	var index := posmod(seed,lines[0].size())
	return {"ru":str(lines[0][index]),"en":str(lines[1][index])}


static func is_identity(id: String) -> bool:
	return id==ID

static func remark(language: String) -> String:
	return "Чета изи не почувствовал" if language=="ru" else "Kinda easy, didn't even feel it."

# A real connection can earn a rare exception to his preference for solo queue.
static func party_factor(trust: float, tension: float) -> float:
	return clampf(0.10+maxf(0.0,trust-55.0)*0.012-tension*0.003,0.04,0.64)
