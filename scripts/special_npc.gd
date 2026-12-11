extends RefCounted
# Fictional gameplay interpretation, not a biography or a statement about
# any real person's current skill, behavior, health, age or FACEIT account.
const ID := "npc_900130"
const NAME := "EvilArthas"
const START_ELO := 650
const AGE := 30
const POTENTIAL := 97.0
const START := [38.0,42.0,34.0,40.0,52.0,72.0,68.0,48.0,42.0,64.0]
const ROLE_START := {"RIFLER":60.0,"ENTRY":56.0,"SUPPORT":50.0,"AWP":52.0,"IGL":46.0}
const MAP_START := {"MIRAGE":58.0,"INFERNO":56.0,"ANCIENT":54.0,"NUKE":55.0,"ANUBIS":52.0}
const CONSISTENCY_START := 65.0
const CAPS := [98.0,97.0,96.0,97.0,98.0,100.0,100.0,96.0,90.0,98.0]
const ARC_DAYS := 365
const PEAK_DAY := 200
const FALL_DAY := 230
const CRASH_DAY := 365
# Papich is a solo-first player: only rare emergency offers can pull him into a club.
const TEAM_OFFER_CHANCE := 4
const TEAM_TERM_DAYS := 28
const TEAM_SOLO_BREAK_DAYS := 120
const CRASH := [60.0,59.0,58.0,62.0,72.0,94.0,90.0,70.0,45.0,90.0]
const END_SKILLS := CRASH
const POST_LIMIT := 48
# Authored fictional in-game posts, not authentic quotes or factual accusations.
const ARC_POSTS = [
	[0,"DEBUT","650 эло. Стрелять ещё надо учиться, зато игру понимаю.","650 Elo. My aim needs work, but I understand the game."],
	[60,"RISE","Начинаю чувствовать тайминги. Руки тоже постепенно догоняют.","Starting to feel the timings. My mechanics are catching up."],
	[140,"ASCENT","Уже интересно играть. Ошибок меньше, решений больше.","Games are getting interesting. Fewer mistakes, better decisions."],
	[200,"PEAK","Вот теперь форма что надо. Величайший на месте.","Now that's form. The greatest is here."],
	[230,"PRESSURE","Стримить и спокойно играть становится всё сложнее. Хочется нормальных каток.","Streaming and playing in peace is getting harder. I just want normal games."],
	[270,"BURNOUT","Понимаю, что надо делать, а руки уже не успевают. Надо отдохнуть.","I know what to do, but my hands aren't keeping up. Need a break."],
	[320,"SLUMP","Раньше такие моменты закрывал. Сейчас даже хорошая позиция не всегда спасает.","I used to close these situations. Now even good positioning isn't always enough."],
	[365,"AFTERMATH","Хватит гоняться за рейтингом. Буду играть для себя.","Enough chasing rating. I'll play for myself."]
]
const LOSS_POSTS = [
	["Чета на сервере опять цирк. Стрим включишь — уже кто-то ждёт за углом. Может, просто совпадение, но достало.","Another circus on the server. Turn on the stream and someone is waiting around the corner. Maybe coincidence, but I'm tired of it."],
	["Два раунда отдали просто так. Потом ещё кто-то учит меня играть. Невероятно.","We threw two rounds away. Then someone teaches me how to play. Incredible."],
	["Не матч, а экзамен на терпение. В следующий раз без лишних разговоров.","Not a match, a patience exam. Next time, less talk."],
	["Чета не попадаю. Ладно, хотя бы демку посмотрю, а не буду винить весь сервер.","I'm not hitting shots. Fine, I'll review the demo instead of blaming the entire server."],
	["Сука ну добавьте антистрайп.","For fuck's sake, add anti-strafe."],
	["Чета руки сегодня вообще не мои.","These hands don't feel like mine today."],
	["Я всё прочитал, вышел правильно и не попал. Гениально.","Read everything, peeked correctly, missed. Brilliant."],
	["Как можно три раза подряд отдать один и тот же раунд?","How do you throw the same round three times?"],
	["Прицел на голове, а результат где?","Crosshair on the head, where's the result?"],
	["Не хочу ещё одну. Хочу понять, что это было.","I don't want another game. I want to understand what that was."],
	["Минус эло, плюс седые волосы.","Less Elo, more gray hair."],
	["Сначала демка. Потом уже буду орать.","Demo first. I'll rage later."],
	["Невероятная игра. Только не в хорошем смысле.","Incredible game. Not in a good way."],
	["Всё, перерыв. На таком тильте играть бессмысленно.","Break time. No point playing this tilted."],
	["Почему я стреляю как будто мышка в киселе?","Why does my mouse feel like it's stuck in jelly?"],
	["БЛЯТЬ, ОДНА ПУЛЯ НУЖНА БЫЛА.","FUCK, I NEEDED ONE BULLET."],
	["В голове раунд выигран, на сервере почему-то нет.","Won the round in my head, somehow not on the server."],
	["Чета величайший сегодня не загрузился.","Looks like the greatest didn't load today."],
	["Сколько можно пикать на одну и ту же флешку? И я туда же.","How many times can we peek the same flash? And I did it too."],
	["Надо было сейвить. Решил изображать бессмертного.","Should've saved. Decided to pretend I was immortal."],
	["Не понимаю, зачем полез. Сам себе заруинил.","No idea why I pushed. Ruined it myself."],
	["Сука, этот тайминг мне теперь сниться будет.","Fuck, that timing will haunt my dreams."],
	["Мышление на месте, исполнение где-то в отпуске.","Game sense is here, execution is on vacation."],
	["Ещё одна такая серия и пойду играть в шахматы.","One more streak like this and I'm switching to chess."],
	["Зачем я вообще перезаряжался? Полмагазина было.","Why did I reload? Had half a magazine."],
	["Сегодня даже разминка требует разминки.","Today even my warmup needs a warmup."],
	["Надо перестать спорить с монитором. Он не отвечает.","Need to stop arguing with the monitor. It doesn't answer."],
	["Думал, щас верну эло. Ага, вернул, только не себе.","Thought I'd get my Elo back. Sure did, just not for myself."],
	["Всё, чай и тишина. Никаких каток.","Tea and silence. No more games."],
	["Какой же я сегодня деревянный, невероятно.","Unbelievably stiff today."],
	["Пора признать: сегодня не мой сервер.","Time to admit it: not my server today."]
]
const WIN_POSTS = [
	["Наконец-то катка без цирка. Просто взял и выиграл.","Finally, a game without the circus. Just played and won."],
	["Трон ещё работает. Не списывайте раньше времени.","The throne still works. Don't write me off yet."],
	["Нормально размялся. Теперь можно и отдохнуть.","Decent warmup. Now I can rest."],
	["Я БЛЯТЬ ЛУЧШИЙ В МИРЕ.","I'M THE FUCKING BEST IN THE WORLD."],
	["Чета изи. А где сама игра?","Kinda easy. Where was the actual game?"],
	["Вот это я понимаю, прочитал сервер.","Now that's reading the server."],
	["Пока они думают, я уже на следующем раунде.","While they're thinking, I'm already on the next round."],
	["Не аимом единым, господа.","Aim isn't everything, gentlemen."],
	["Клатч? Обычный рабочий момент.","Clutch? Just another day at work."],
	["Наконец-то руки догнали голову.","Finally my hands caught up with my brain."],
	["Величайший вышел на разминку.","The greatest came out for a warmup."],
	["650 эло было только началом.","650 Elo was only the beginning."],
	["Вот ради таких каток и запускаю игру.","These are the games I queue for."],
	["ГЕНИАЛЬНО. Просто гениально.","GENIUS. Simply genius."],
	["Мне даже стрелять особо не пришлось, всё по таймингам.","Barely had to shoot, all timing."],
	["Вот это контра, а не беготня с автоматом.","Now that's CS, not running around with a rifle."],
	["Кто там говорил, что соло не апается?","Who said you can't climb solo?"],
	["Я им весь раунд прочитал ещё на закупе.","Read their whole round during buy time."],
	["Трон прогрелся. Можно играть.","Throne warmed up. Ready to play."],
	["Наконец-то гранаты летят туда, куда я хочу.","Finally my grenades go where I want them."],
	["Чета сегодня даже мышка понимает мои мысли.","Even my mouse seems to read my mind today."],
	["Вот бы всегда так спокойно закрывать карты.","Wish every map could end this smoothly."],
	["Не надо мне объяснять клатчи, я их сам играю.","Don't explain clutches to me, I play them myself."],
	["Красота. Ни одного лишнего движения.","Beautiful. Not a single wasted move."],
	["Сначала голова, потом кнопки. Запоминайте.","Brain first, buttons second. Remember that."],
	["А ведь ещё недавно калибровался.","And I was calibrating not long ago."],
	["Сегодня рейтинг сам идёт навстречу.","Today the rating is coming to me."],
	["Ну всё, на сегодня величия достаточно.","That's enough greatness for today."],
	["Хорошая серия. Главное сейчас не зазнаться. Хотя поздно.","Good streak. Don't get cocky now. Too late, though."]
]
const GRIEF_POSTS = [
	["Заебали руинеры. Дайте одну нормальную катку.","Fucking sick of griefers. Give me one normal game."],
	["Я сюда играть пришёл, а не воспитывать четырёх человек.","I came here to play, not raise four people."],
	["Ну зачем заходить в рейтинг, если специально отдаёшь раунды?","Why queue ranked if you're throwing rounds on purpose?"],
	["Весь раунд придумал, всё прочитал, и тут начинается цирк.","Read the entire round, planned everything, and then the circus starts."],
	["Можно мне команду, которая хочет выиграть? Один раз.","Can I get a team that wants to win? Just once."],
	["Сука, я уже устал не от игры, а от этого саботажа.","Fuck, I'm tired of the sabotage, not the game."],
	["Руинить ради реакции на стриме — это вообще зачем?","Throwing for a stream reaction — what's the point?"],
	["Опять вместо катки проверка нервной системы.","Another nervous system test instead of a match."],
	["Я не обязан выигрывать раунд за пятерых каждый раз.","I shouldn't have to win every round for five people."],
	["Закрываю стрим. Хочу хотя бы спокойно поиграть.","Ending the stream. I just want to play in peace."],
	["Да сколько можно, я не в симулятор няни зашёл.","Enough, I didn't queue a babysitting simulator."],
	["Четыре человека, один план. Казалось бы, несложно.","Four people, one plan. Sounds simple enough."],
	["Опять кто-то решил устроить шоу вместо игры.","Someone decided to put on a show instead of playing again."],
	["Мне теперь каждую катку с выключенным стримом играть?","Do I have to play every game off stream now?"],
	["СУКА ДАЙТЕ ДОИГРАТЬ РАУНД.","FOR FUCK'S SAKE LET ME FINISH THE ROUND."],
	["Я уже больше слежу за своими, чем за противниками.","I'm watching my own team more than the enemy."],
	["Рейтинг на кону, а у человека какие-то свои приколы.","Rating on the line and someone's doing their own comedy routine."],
	["Репорт отправил. Дальше пусть система разбирается.","Report sent. Let the system handle it."],
	["Вместо тактики приходится придумывать, как пережить собственную команду.","Instead of tactics I'm figuring out how to survive my own team."],
	["Ну не хотите выигрывать, зачем вообще нажимать поиск?","If you don't want to win, why queue at all?"],
	["Мне за это ещё и эло снимают. Великолепно.","And I lose Elo for this too. Wonderful."],
	["Какой нахуй командный шутер, если команда против тебя?","What kind of fucking team shooter is this when your team is against you?"],
	["Хочу играть в контру, а не в угадайку с руинерами.","I want to play CS, not guess the griefer."],
	["У меня терпение не бесконечное, если что.","My patience isn't infinite, by the way."],
	["С такими катками даже победа не радует.","With games like these even winning feels bad."],
	["Дайте кнопку поиска адекватной катки.","Give me a button to queue a sane match."],
	["Всё. Сегодня больше никаких экспериментов с соло.","That's it. No more solo experiments today."]
]
const REMARK := "EVILARTHAS_WIN"
const AIM_POWER_BONUS := 2.5
const CUP_INTEREST := 0.80
# Occasional public DM practice; normal availability and fatigue gates still apply.
const DM_DAY_CHANCE := 15
const MATCH_MESSAGE_COOLDOWN := 3
# Fictional game lines, not attributed real quotes.
const MATCH_VOICE = {"ENEMY_WIN":[["Чета изи не почувствовал","А я думал, будет сложнее.","Ладно, следующую попробуй.","Ну, этот матч был короткий.","Неплохо размялся, спасибо.","Сегодня раунды быстро закончились.","Корону даже поправлять не пришлось.","Ладно, разминка прошла успешно."],["Kinda easy, didn't even feel it.","Thought it would be harder.","Try again next game.","Well, that was a short match.","Decent warmup, thanks.","Those rounds went by quickly.","Didn't even need to adjust the crown.","Well, warmup was a success."]],"ENEMY_LOSS":[["Ладно, эту забрал. Следующую посмотрим.","Сегодня твоя катка, засчитано.","Ну, бывает. Не привыкай.","Вот это уже интереснее.","В этот раз я не дожал.","Ладно, зачёт по игре.","Корона не упала, но карта твоя.","Ладно, сегодня трон пошатнулся."],["Fine, you took this one. We'll see next time.","Your game today, credit given.","It happens. Don't get used to it.","Now that's interesting.","Didn't close it out this time.","Fine, credit for the game.","Crown's still on, but the map is yours.","Fine, the throne wobbled today."]],"RESPECT":[["Стреляешь нормально. Без лишних слов.","По тебе было не так просто попасть.","Твой ник на табло заметил, если что.","Вот такие катки хотя бы интересные.","Сильная игра. Только не расслабляйся.","Нормально отыграл, признаю.","Вот это уже не прогулка по серверу.","Запомнил. С тобой просто так раунд не забрать."],["You shoot well. No extra words needed.","You weren't easy to hit.","I noticed your name on the scoreboard.","At least games like this are interesting.","Strong game. Don't get comfortable.","You played well, I'll admit it.","Now that wasn't a stroll through the server.","Noted. You don't give rounds away."]],"ALLY_WIN":[["Ну вот, когда по делу играют, всё нормально.","Неплохая катка. Без лишней суеты.","Хорошо закрыли, можно дальше играть.","Вот так и надо, без споров по полматча.","Сегодня получилось.","Неплохо сыгрались на этой карте.","Совещание отменяется. Карта выиграна.","Вот так и играют без цирка."],["See, when people focus, it works.","Decent game. No unnecessary fuss.","Closed it well. On to the next.","That's how it should be, no midgame arguments.","It worked out today.","We worked together well on that map.","Committee meeting canceled. Map won.","That's how you play without a circus."]],"ALLY_LOSS":[["Ладно, надо было дожимать.","В следующий раз ближе для размена.","Ну, эту карту разобрать бы.","Не та катка. Дальше посмотрим.","Пару раундов отдали просто так.","Счёт уже не изменить. Разберём ошибки.","Корона короной, а демку посмотреть придётся.","Ладно, теперь хотя бы знаем, что исправлять."],["Fine, should have closed it.","Next time stay closer for trades.","We should review that map.","Not our game. We'll see next time.","Gave away a couple of rounds.","Can't change the score now. Review the mistakes.","Crown or not, we'll have to watch the demo.","Fine, at least we know what to fix now."]],"DUEL":[["Го один на один, посмотрим без команды.","Ну что, чистый аим до 13?","На AIM проверим, если свободен.","Давай дуэль. Без рейтинга, по делу.","В 1×1 тоже так стреляешь?","Попробуем на дуэльной карте.","Трон временно свободен. Проверим аим?","Один на один, без советчиков."],["One on one, let's see without the team.","Pure aim to 13?","Let's test it on AIM if you're free.","Duel, unranked, keep it focused.","Can you shoot like that in 1v1 too?","Let's try a duel map.","The throne's free for a moment. Aim test?","One on one, no advisers."]]}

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
const VOICE = {"HELLO":[["Ну, здарова. Что по игре?","Привет. Только кратко, пожалуйста.","На связи. Чего хотел?","Здарова, есть дело?","Ну привет, слушаю.","Привет. Сегодня без лишней суеты.","Корона на месте. Чего хотел?","Микрофон работает. Давай по делу."],["Hey. What's up with the game?","Hi. Keep it short, please.","I'm here. What's up?","Hey, got something?","Hello, I'm listening.","Hi. Keeping it simple today.","Crown's still on. What's up?","Mic works. Straight to business."]],"HELLO_WARM":[["Здарова. Нормально с тобой играть.","О, знакомый ник. Как форма?","Привет. Ну что, в форме сегодня?","Здарова. По делу общаешься, это хорошо.","О, давно не пересекались?","Привет. Что нового по каткам?","О, знакомые лица на этом сервере.","Здорово. Как там твои приключения с рейтингом?"],["Hey. You're good to play with.","Oh, a familiar name. How's your form?","Hi. In good form today?","Hey. I like how you keep it focused.","Oh, been a while?","Hi. What's new in your games?","Oh, a familiar face on this server.","Hey. How's your Elo adventure going?"]],"PLAY":[["Я пока соло. По игре посмотрим.","Не люблю лишнюю суету в пати.","Соло проще. Роли не надо делить заранее.","Я бы лучше одну сам сыграл.","Не торопись с инвайтом. Сначала по игре посмотрим.","В пати не рвусь, если что.","Сегодня трон одноместный.","Соло. Мне и одного себя достаточно."],["Solo for now. We'll see.","I don't like unnecessary party noise.","Solo is simpler. No roles to argue over beforehand.","I'd rather play one alone.","Don't rush the invite. Let's see how we play.","Not in a hurry to party.","The throne seats one today.","Solo. One of me is enough."]],"PLAY_WARM":[["С тобой можно обсудить одну. Проверь рейтинг.","Если роли сходятся, можно попробовать.","Нормально сыгрались. Но сначала глянь, свободен ли слот.","Сильная игра важнее разговоров. Если подходим по рейтингу, обсудим.","Одну можно рассмотреть. Без лишних коллов.","Не обещаю, но с тобой вариант есть.","Для нормального тиммейта место рядом с троном найдётся. Сначала проверим эло.","Если роли не пересекутся, можно обсудить катку."],["We can discuss one game. Check our rating gap.","If the roles fit, we can try.","We played well. Check if there's a slot first.","Good play matters more than talk. If ratings fit, we can discuss.","Could consider one game. Keep calls short.","No promise, but it's an option with you.","A decent teammate might get a seat by the throne. Check Elo first.","If our roles don't clash, we can discuss a game."]],"TRAIN":[["Не надо три часа стрелять в стену. Разминка и в игру.","Тренируй то, что реально мешает выигрывать.","Если устал, ещё час тренировки не спасёт.","Посмотри свои ошибки, а не только счёт.","Короткая разминка. Потом проверка в матче.","Стабильность нужна, а не красивые цифры на тренировке.","Не фарми часы, фарми понимание.","Разминка нужна рукам, а не самооценке."],["No need to shoot a wall for three hours. Warm up and play.","Practice what actually costs you wins.","Another hour won't fix exhaustion.","Review mistakes, not just the score.","Short warmup. Then test it in a match.","Consistency matters more than pretty practice numbers.","Farm understanding, not hours.","Warm up your hands, not your ego."]],"AIM":[["Сначала остановись, потом стреляй. В обратном порядке не работает.","Не меняй сенсу после каждого промаха.","Прицел должен быть там, где ждёшь голову.","Лучше одна точная пуля, чем паника на весь магазин.","Разбери, почему промахнулся, а не сколько.","Стрельба начинается до выхода из-за угла.","Прицел не для красоты, им ещё и попадать надо.","Сначала остановись. Потом изображай гения."],["Stop first, shoot second. Not the other way round.","Don't change sensitivity after every miss.","Place your crosshair where you expect the head.","One accurate shot beats a panicked magazine.","Review why you missed, not just how many.","Aim starts before you peek.","A crosshair isn't decoration. You have to hit things.","Stop first. Genius impersonation comes later."]],"PRAISE":[["Ну, нормально. Главное, результат.","Спасибо. Теперь главное повторить.","Не хвали раньше времени, дальше посмотрим.","Ладно, приятно. Но катки ещё впереди.","Да обычная игра, без лишних разговоров.","Оценивай по серии матчей, не по одному.","Корону поправил, спасибо.","Приятно. Только рейтинг от комплиментов не растёт."],["Not bad. Results matter.","Thanks. Now repeat it.","Don't praise too early. We'll see.","Nice to hear. More games ahead.","Just a normal game. No extra talk.","Judge a series, not one match.","Crown adjusted, thanks.","Nice. Compliments don't raise Elo, though."]],"APOLOGY":[["Ладно, забыли. Главное без повторов.","Окей. Дальше по делу.","Принял. Не будем опять спорить.","Ну бывает. Давай нормально общаться.","Хорошо. Посмотрим по игре.","Вопрос закрыт. Играй спокойно."],["Fine, move on. Don't repeat it.","Okay. Keep it focused.","Accepted. No need to argue again.","It happens. Let's talk normally.","Fine. We'll see in game.","Settled. Play calmly."]],"TEAM":[["Мне интереснее самому проверить свой уровень.","Команда — это расписание, роли и ответственность. Не только тег.","Состав выбирают по игре, не по громкому нику.","Не вижу смысла подписываться на всё подряд.","Сначала сыграй несколько карт с составом.","Если пять человек не умеют договариваться, один тег не поможет."],["I'd rather test my level myself.","A team means schedule, roles and responsibility, not just a tag.","Pick a roster by play, not a famous name.","No point signing up for everything.","Play a few maps with a roster first.","A tag won't fix five players who can't agree."]],"ROLE":[["Не надо пять человек на одну позицию.","Бери роль, на которой реально полезен.","Договоритесь до старта. Не в середине раунда.","Роль — это задача, а не звание.","Смотри на карту и состав, потом выбирай позицию.","Если не получается договориться, сыграйте по очереди.","Пять капитанов — это уже парламент.","Корона не заменяет нормальные коллы."],["Don't put five players in one position.","Take the role where you're actually useful.","Agree before the start, not mid-round.","A role is a job, not a title.","Look at the map and roster before choosing.","If you can't agree, take turns.","Five captains make a parliament.","A crown is no substitute for good calls."]],"ACCEPT":[["Ладно, одну сыграем. Только по делу.","Окей, я в пати. Без лишнего шума.","Одну можно. Запускай, когда готовы.","Ну всё, зашёл. Роли решим спокойно.","Ладно, проверим нашу игру вместе.","Я в лобби. Главное не спорить полматча.","Ладно, залетел. Трон временно на двоих.","Я в пати. Только без совещания на каждый раунд."],["Fine, one game. Keep it focused.","Okay, I'm in. Keep it quiet.","One game. Queue when ready.","Joined. Sort roles calmly.","Fine, let's test our play together.","I'm in the lobby. No half-match arguments.","Fine, joined. The throne seats two for now.","In the party. No committee meetings every round."]],"DECLINE":[["Не, соло пойду.","На этот раз сам сыграю.","Пока без пати. Не спамь, пожалуйста.","Не хочу сейчас собирать стак.","Сегодня предпочитаю соло.","Не сейчас. Может, в другой день.","Нет, трон сегодня не сдаётся в аренду.","Соло-режим. Без обид, просто так решил."],["Nah, solo queue.","I'll play alone this time.","No party for now. Please don't spam.","Not looking to stack right now.","Prefer solo today.","Not now. Maybe another day.","No, the throne isn't for rent today.","Solo mode. Nothing personal, just my choice."]]}

static func voice(topic: String,seed: int,warm: bool = false) -> Dictionary:
	var key := topic+"_WARM" if warm and VOICE.has(topic+"_WARM") else topic
	if not VOICE.has(key): return {}
	var lines: Array = VOICE[key]
	var index := posmod(seed,lines[0].size())
	return {"ru":str(lines[0][index]),"en":str(lines[1][index])}


static func is_identity(id: String) -> bool:
	return id==ID


# Club membership is an exception, not his default career path. One deterministic
# offer roll per day prevents repeated market passes from spamming new chances.
static func accepts_team_offer(p: Dictionary,day: int,club_tag: String) -> bool:
	if not is_identity(str(p.get("id",""))) or not p.get("career_life",{}) is Dictionary: return false
	var life: Dictionary=p["career_life"]
	if day<int(life.get("solo_team_next_offer_day",0)) or int(life.get("solo_team_last_offer_day",-1))==day: return false
	life["solo_team_last_offer_day"]=day
	var offer_key := "%s|solo-team|%d|%s" % [ID,day,club_tag]
	return posmod(offer_key.hash(),100)<TEAM_OFFER_CHANCE


static func team_joined(p: Dictionary,day: int) -> void:
	if not is_identity(str(p.get("id",""))): return
	if not p.get("career_life",{}) is Dictionary: p["career_life"]={}
	var life: Dictionary=p["career_life"]
	life["solo_team_last_joined_day"]=day
	life["solo_team_next_offer_day"]=day+TEAM_TERM_DAYS+TEAM_SOLO_BREAK_DAYS


static func team_left(p: Dictionary,day: int) -> void:
	if not is_identity(str(p.get("id",""))): return
	if not p.get("career_life",{}) is Dictionary: p["career_life"]={}
	var life: Dictionary=p["career_life"]
	life["solo_team_next_offer_day"]=day+TEAM_SOLO_BREAK_DAYS


static func remark(language: String) -> String:
	return "Чета изи не почувствовал" if language=="ru" else "Kinda easy, didn't even feel it."

# A real connection can earn a rare exception to his preference for solo queue.
static func party_factor(trust: float, tension: float) -> float:
	return clampf(0.10+maxf(0.0,trust-55.0)*0.012-tension*0.003,0.04,0.64)

# Fictional profile signature only. It follows actual recent results; never
# alters Elo, matchmaking, skill, social state or the simulation RNG.
static func profile_status(p: Dictionary,day: int,language: String) -> String:
	var ru := language=="ru"
	if p.has("retired_day"): return "Трон на пенсии" if ru else "Retired throne"
	var elapsed:=arc_elapsed(p,day)
	if elapsed>=ARC_DAYS: return "Играю для себя" if ru else "Playing for fun"
	if elapsed>=CRASH_DAY: return "Трон пошатнулся" if ru else "Throne shaken"
	if elapsed>=FALL_DAY: return "Катки достали" if ru else "Tired of the grind"
	if elapsed>=PEAK_DAY: return "Величайший в прайме" if ru else "The greatest in his prime"
	if int(p.get("matches",0))==0: return "Калибровка трона" if ru else "Throne calibration"
	var history: Array=p.get("history",[]) if p.get("history",[]) is Array else []
	if not history.is_empty() and history.back() is Dictionary:
		var last: Dictionary=history.back()
		if _record_day(last)==day and last.get("won") is bool:
			return ("Разминка прошла" if ru else "Warmup complete") if bool(last["won"]) else ("Трон переживёт" if ru else "The throne survives")
	var statuses: Array=["Корона на месте","Соло по умолчанию","Микрофон включён","Без лишних коллов"] if ru else ["Crown intact","Solo by default","Mic is on","No extra calls"]
	return str(statuses[posmod(day,statuses.size())])


static func arc_elapsed(p: Dictionary,day: int) -> int:
	var life: Dictionary=p.get("career_life",{}) if p.get("career_life",{}) is Dictionary else {}
	var origin := maxi(1,int(p.get("special_npc_joined_day",life.get("joined",p.get("day",1)))))
	return maxi(0,day-origin)

# One-year authored progression changes real attributes, not displayed OVR.
# Peak average is exactly 97; the decline disproportionately affects mechanics.
static func arc_attributes(elapsed: int) -> Array:
	var from: Array=START
	var to: Array=CAPS
	var fraction := clampf(float(elapsed)/PEAK_DAY,0.0,1.0)
	if elapsed>=FALL_DAY:
		from=CAPS
		to=CRASH
		fraction=clampf(float(elapsed-FALL_DAY)/(CRASH_DAY-FALL_DAY),0.0,1.0)
	if elapsed>=CRASH_DAY:
		return END_SKILLS.duplicate()
	var result: Array=[]
	for i in range(START.size()): result.append(snappedf(lerpf(float(from[i]),float(to[i]),fraction),0.001))
	return result

static func arc_stage(elapsed: int) -> int:
	var stage:=0
	for i in range(ARC_POSTS.size()):
		if elapsed>=int(ARC_POSTS[i][0]): stage=i
	return stage

# Legacy or damaged history can lack a result; never convert it into a loss.
static func _record_day(record: Dictionary) -> int:
	var value: Variant=record.get("day",-1)
	if not (value is int or value is float) or not is_finite(float(value)) or float(value)<1.0 or float(value)>2147483647.0: return -1
	return int(value)

static func _recent_grief_record(history: Array,day: int) -> Dictionary:
	for index in range(history.size()-1,-1,-1):
		var record: Variant=history[index]
		if not record is Dictionary: continue
		var played:=_record_day(record)
		var actor: Variant=record.get("griefed_by","")
		if played>=day-2 and played<=day and actor is String and not actor.strip_edges().is_empty():
			var reference: Dictionary={"day":played,"actor":actor}
			for key in ["profile_match_id","prehistory_id"]:
				var value: Variant=record.get(key,"")
				if value is String and not value.strip_edges().is_empty(): reference[key]=value
			return reference
	return {}

static func _recent_grief(history: Array,day: int) -> bool:
	return not _recent_grief_record(history,day).is_empty()

# A streak consists of the latest three known outcomes within a week,
# including at least one match in the last three calendar days.
static func _recent_streak(history: Array,day: int) -> int:
	var count:=0
	var wins:=0
	var newest:=-1
	for index in range(history.size()-1,-1,-1):
		var record: Variant=history[index]
		if not record is Dictionary: continue
		var played:=_record_day(record)
		if played<day-6 or played>day or not record.get("won") is bool: continue
		newest=maxi(newest,played)
		count+=1
		wins+=int(record["won"])
		if count==3: return wins if newest>=day-2 else -1
	return -1

static func daily_post(p: Dictionary,day: int) -> void:
	if not is_identity(str(p.get("id",""))) or p.has("retired_day"): return
	var elapsed:=arc_elapsed(p,day)
	var stage:=arc_stage(elapsed)
	var state: Dictionary=p.get("arthas_feed",{}) if p.get("arthas_feed",{}) is Dictionary else {}
	var posts: Array=state.get("posts",[]) if state.get("posts",[]) is Array else []
	var history: Array=p.get("history",[]) if p.get("history",[]) is Array else []
	var pending_grief: Dictionary=state.get("pending_grief",{}) if state.get("pending_grief",{}) is Dictionary else {}
	if pending_grief.is_empty():
		var recent_grief := _recent_grief_record(history,day)
		if not recent_grief.is_empty():
			pending_grief=recent_grief
			state["pending_grief"]=pending_grief
	var match_ref: Dictionary={}
	var kind:=""
	var ru:=""
	var en:=""
	if int(state.get("stage",-1))<stage:
		var milestone: Array=ARC_POSTS[stage]
		kind=str(milestone[1])
		ru=str(milestone[2])
		en=str(milestone[3])
		state["stage"]=stage
	else:
		var gap:=day-int(state.get("last_day",-1000))
		var aftermath:=elapsed>=ARC_DAYS
		if gap>=(42 if aftermath else 21) and not pending_grief.is_empty():
			kind="MATCH_REACTION"
			match_ref=pending_grief.duplicate(true)
			state.erase("pending_grief")
			ru="В катке снова был намеренный саботаж. Лучше закончу на сегодня." if aftermath else "Ну вот опять. Чел в моей тиме специально руинит. Заебали эти любители внимания. Можно просто сыграть нормально?"
			en="Another game with deliberate sabotage. Better call it a day." if aftermath else "Here we go again. Someone on my team is deliberately throwing. Sick of these attention seekers. Can we just play a normal game?"
			if not aftermath:
				var lines: Array=GRIEF_POSTS[posmod(int(state.get("grief_cursor",0)),GRIEF_POSTS.size())]
				state["grief_cursor"]=int(state.get("grief_cursor",0))+1
				ru=str(lines[0])
				en=str(lines[1])
		elif gap>=(70 if aftermath else 35):
			var wins:=_recent_streak(history,day)
			if wins>=0 and (wins<=1 or (wins==3 and gap>=(90 if aftermath else 60))):
				kind="MATCH_REACTION"
				if aftermath:
					ru="Хорошая серия. Играю спокойно, в своё удовольствие." if wins==3 else "Не лучшая серия. Ничего, спокойно отдохну и вернусь."
					en="Good streak. Playing calmly, for fun." if wins==3 else "Not my best streak. I'll rest and come back."
				else:
					var variants: Array=LOSS_POSTS if wins<=1 else WIN_POSTS
					var cursor_key: String="loss_cursor" if wins<=1 else "win_cursor"
					var cursor: int=int(state.get(cursor_key,0))
					var lines: Array=variants[posmod(cursor,variants.size())]
					state[cursor_key]=cursor+1
					ru=str(lines[0])
					en=str(lines[1])
	if not kind.is_empty():
		var serial:=int(state.get("serial",0))+1
		state["serial"]=serial
		state["last_day"]=day
		posts.append({"profile_match_id":str(match_ref.get("profile_match_id","")),"prehistory_id":str(match_ref.get("prehistory_id","")),"serial":serial,"day":day,"kind":kind,"text":ru,"text_en":en,"ovr":float(p.get("skill",50.0)),"elo":int(p.get("elo",START_ELO))})
		while posts.size()>POST_LIMIT: posts.pop_front()
	state["posts"]=posts
	p["arthas_feed"]=state
