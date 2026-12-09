extends RefCounted

# Authored bilingual topic banks; situations are composed, not thousands of
# near-identical stored strings. No dependency on world or UI scripts.
const TOPICS := {
	"HELLO": {"ru":["Ку, как дела?","Привет, как настроение?"],"en":["Hey, how are you?","Hi, how's your day?"],"answer_ru":["нормально, спасибо, ты как?","всё в порядке, как сам?"],"answer_en":["All good, how about you?","Doing fine, how are you?"],"words":["привет","здаров","салам","как дела","настроение","hello","hey","hi"]},
	"PLAY": {"ru":["Го FACEIT в пати?","Сыграем одну катку?"],"en":["Want to queue FACEIT?","Play a match together?"],"answer_ru":["если по эло и ролям подходим, можно обсудить","сначала проверь, можем ли собрать пати"],"answer_en":["If our Elo and roles fit, we can discuss it.","Check whether we can form a party first."],"words":["фейсит","фэйсит","faceit","пати","катк","го играть","queue","play together","stack","дуо"]},
	"EVENT": {"ru":["Как проходит турнир?","Как настрой перед турниром?"],"en":["How's the tournament going?","Ready for the tournament?"],"answer_ru":["главное сейчас сыграть свою игру, посмотрим по результатам","на турнире всё решают подготовка и конкретные матчи"],"answer_en":["The goal is to play our game; results will tell.","Preparation and the actual matches matter most."],"words":["турнир","мейджор","major","tournament","буткемп","bootcamp"]},
	"TRAIN": {"ru":["Как ты тренируешься?","Как лучше построить тренировки?"],"en":["How do you train?","How should I structure practice?"],"answer_ru":["лучше короткая осознанная тренировка, чем часы без цели","раздели разминку, механику и разбор ошибок"],"answer_en":["Focused short sessions beat mindless hours.","Separate warmup, mechanics and reviewing mistakes."],"words":["трениров","трениру","practice","training","совет","advice"]},
	"PRAISE": {"ru":["Красавчик, уважаю твою игру.","Хорошо сыграл, респект!"],"en":["Respect, I like your game.","Well played, nice job!"],"answer_ru":["спасибо, приятно слышать","спс, есть над чем ещё работать"],"answer_en":["Thanks, appreciate it.","Thanks, still plenty to work on."],"words":["красав","красава","молодец","легенд","респект","respect","gg","nice game","хорошо сыграл"]},
	"APOLOGY": {"ru":["Сорян, если отвлёк.","Извини за прошлый разговор."],"en":["Sorry for interrupting.","Sorry about our last conversation."],"answer_ru":["ладно, забыли, дальше нормально общаемся","ничего, главное не повторять"],"answer_en":["All right, let's move on.","It's fine, just don't repeat it."],"words":["сорян","извини","прости","sorry","my bad"]},
	"TEAM": {"ru":["Что важно при выборе команды?","Как попасть в состав?"],"en":["What matters when choosing a team?","How do I make a roster?"],"answer_ru":["смотри на роли, стабильность и совместимость, а не только эло","нужны реальные результаты и готовность работать в составе"],"answer_en":["Look at roles, consistency and fit, not just Elo.","You need results and willingness to work with a roster."],"words":["команд","состав","контракт","roster","team","трансфер"]},
	"ROLE": {"ru":["Как выбрать свою роль?","Как договориться о позиции в матче?"],"en":["How do I choose my role?","How should we negotiate positions?"],"answer_ru":["лучше заранее договориться о ролях и запасной позиции","выбирай роль по сильным сторонам, а не только по желаниям"],"answer_en":["Agree on roles and a backup position before the match.","Pick roles based on strengths, not just preferences."],"words":["роль","роли","позици","role","position"]},
	"AWP": {"ru":["Как стать стабильнее с AWP?","Что важнее для снайпера?"],"en":["How can I improve with the AWP?","What matters most for an AWPer?"],"answer_ru":["первый выстрел и безопасная смена позиции важнее лишнего пика","не репикай автоматически, меняй угол после контакта"],"answer_en":["First-shot accuracy and safe repositioning matter.","Don't automatically repeek; change your angle after contact."],"words":["awp","авап","авп","снайпер"]},
	"AIM": {"ru":["Как улучшить аим?","Что делать с нестабильной стрельбой?"],"en":["How do I improve aim?","How can I make my shooting consistent?"],"answer_ru":["отработай остановку перед выстрелом и точность, потом скорость","лучше стабильные попадания, чем бесконечная смена сенсы"],"answer_en":["Practice stopping before firing, then build speed.","Consistent hits beat endlessly changing sensitivity."],"words":["аим","aim","стрельб","сенс","sensitivity"]},
	"UTILITY": {"ru":["Как учить раскидки?","Какие гранаты лучше тренить?"],"en":["How should I learn lineups?","Which utility should I practice?"],"answer_ru":["начни с полезных смоков и флешек для своих позиций","важно не только знать гранату, но и понимать её тайминг"],"answer_en":["Start with useful smokes and flashes for your positions.","Know when to throw utility, not just the lineup."],"words":["раскид","гранат","смок","флеш","utility","lineup","smoke","flash"]},
	"MOVEMENT": {"ru":["Как улучшить мувмент?","Как отработать контрстрейф?"],"en":["How do I improve movement?","How do I practice counter-strafing?"],"answer_ru":["отдельно тренируй остановку, выходы из-за угла и возврат в укрытие","не стреляй на ходу, пока не контролируешь остановку"],"answer_en":["Practice stopping, corner peeks and returning to cover.","Don't shoot on the move before mastering your stop."],"words":["мувмент","контрстрейф","movement","counter-straf","передвиж"]},
	"MAP": {"ru":["Как лучше изучать карты?","Как расширить маппул?"],"en":["How do I learn maps?","How do I expand my map pool?"],"answer_ru":["на одной карте отработай обе стороны и несколько позиций","разбери базовые тайминги, ротации и точки контакта"],"answer_en":["Learn both sides and several positions on one map first.","Review timings, rotations and contact points."],"words":["маппул","карт","map pool","maps","map"]},
	"DEMO": {"ru":["Как правильно смотреть демки?","Что искать при разборе реплея?"],"en":["How do I review demos?","What should I look for in replays?"],"answer_ru":["записывай причину каждой плохой смерти и решение, которое мог принять","сравни своё решение с тем, какую информацию имел в тот момент"],"answer_en":["Record why each bad death happened and a possible better decision.","Judge decisions using the information available at the time."],"words":["демк","репле","demo","replay","vod"]},
	"IGL": {"ru":["Как научиться коллить?","Что важно для капитана?"],"en":["How do I learn to call?","What matters for an IGL?"],"answer_ru":["коллы должны быть короткими, понятными и с запасным планом","слушай инфу игроков и меняй план, а не кричи громче"],"answer_en":["Calls need to be short, clear and have a backup plan.","Listen to information and adjust the plan."],"words":["капитан","колл","igl","calling","call"]},
	"ECONOMY": {"ru":["Когда лучше делать эко?","Как правильно решать, покупать ли оружие?"],"en":["When should we eco?","How should we decide on a buy?"],"answer_ru":["смотри на общий банк команды, а не только на свои деньги","согласуй закуп всей пятёрки, чтобы не ломать следующий раунд"],"answer_en":["Look at the team's money, not just yours.","Coordinate the whole team's buy to protect the next round."],"words":["эконом","закуп","эко","eco","buy","force"]},
	"CLUTCH": {"ru":["Как играть клатчи спокойнее?","Что делать в ситуации один против двух?"],"en":["How do I stay calm in clutches?","How do I approach a 1v2?"],"answer_ru":["изолируй дуэли и не показывайся обоим одновременно","считай время и информацию, не торопись без причины"],"answer_en":["Isolate duels; don't expose yourself to both opponents.","Track time and information instead of rushing."],"words":["клатч","clutch","1v2","один против"]},
	"TILT": {"ru":["Как справляться с тильтом?","Что делать после серии поражений?"],"en":["How do I handle tilt?","What after a losing streak?"],"answer_ru":["сделай паузу, не пытайся сразу отыграть всё эло","после нескольких плохих игр лучше перерыв и разбор"],"answer_en":["Take a break; don't try to win all the Elo back immediately.","After several bad games, pause and review."],"words":["тильт","tilt","лузстрик","losing streak","серии пораж"]},
	"ELO": {"ru":["Как стабильнее поднимать Elo?","Что важнее рейтинга?"],"en":["How do I gain Elo consistently?","What matters more than rating?"],"answer_ru":["эло подтянется за стабильной игрой, не гоняйся за одной цифрой","смотри на решения и длинную дистанцию, а не один вечер"],"answer_en":["Elo follows consistency; don't chase a number.","Focus on decisions and the long run, not one evening."],"words":["эло","elo","рейтинг","rating"]},
	"RANK": {"ru":["Как пробиться в топ-10?","Что нужно для высокого места в ладдере?"],"en":["How do I reach top 10?","What does a high ladder rank take?"],"answer_ru":["топ требует стабильности на большой дистанции и сильных соперников","место в ладдере надо подтверждать результатами, а не словами"],"answer_en":["Top ranks require long-term consistency against strong opponents.","Prove your ladder position with results."],"words":["топ-","топ ","top 10","top-","ladder","ладдер"]},
	"REST": {"ru":["Успеваешь отдыхать?","Как восстанавливаешься после игр?"],"en":["Do you get enough rest?","How do you recover after matches?"],"answer_ru":["без нормального сна реакция и решения проседают","лучше отдохнуть, чем играть уставшим ради количества матчей"],"answer_en":["Poor sleep hurts reactions and decisions.","Rest beats grinding matches while exhausted."],"words":["отдых","восстанав","устал","сон","sleep","rest","recover"]},
	"STREAM": {"ru":["Как проходит стрим?","Будешь стримить сегодня?"],"en":["How's the stream?","Streaming today?"],"answer_ru":["стрим не должен мешать подготовке и игре","сначала расписание и дела, потом уже эфир"],"answer_en":["Streaming shouldn't interfere with preparation.","Schedule and responsibilities come before going live."],"words":["стрим","stream","эфир"]},
	"SCHEDULE": {"ru":["Когда освободишься?","Когда тебе удобно пообщаться?"],"en":["When are you free?","When is a good time to chat?"],"answer_ru":["ориентируйся на мой статус, точное время лучше не обещать","напиши, когда буду доступен, расписание может поменяться"],"answer_en":["Check my status; I can't promise an exact time.","Message when I'm available; schedules can change."],"words":["освобод","когда удобно","когда буд","when are you free","good time","when can"]},
	"WORK": {"ru":["Как совмещаешь работу и игру?","Удачного рабочего дня!"],"en":["How do you balance work and gaming?","Have a good workday!"],"answer_ru":["реальные дела важнее каток, игру можно перенести","лучше заранее выделять свободное время на игру"],"answer_en":["Real-life responsibilities come first.","Set aside free time for gaming."],"words":["работ","workday","work"]},
	"STUDY": {"ru":["Как совмещаешь учёбу и игру?","Удачи с учёбой!"],"en":["How do you balance school and gaming?","Good luck with school!"],"answer_ru":["сначала обязательства, потом уже игра без спешки","расписание помогает не забрасывать ни дела, ни тренировки"],"answer_en":["Responsibilities first, then gaming without rushing.","A schedule helps balance duties and practice."],"words":["учёб","учеб","школ","school","study"]},
	"FRIEND": {"ru":["Можем познакомиться поближе?","Будем общаться иногда?"],"en":["Can we get to know each other?","Want to keep in touch?"],"answer_ru":["посмотрим по общению и совместным играм","доверие со временем приходит, не надо торопить"],"answer_en":["Let's see how we get along over time.","Trust takes time; no need to rush."],"words":["друж","знаком","friend","keep in touch"]},
	"FEEDBACK": {"ru":["Как тебе моя игра?","Можешь дать отзыв о моей игре?"],"en":["What do you think of my game?","Could you give me feedback?"],"answer_ru":["без конкретной демки не буду делать выводы, покажи ситуацию","лучше обсудить конкретный раунд, а не оценивать по одной цифре"],"answer_en":["I won't judge without a concrete demo or situation.","Discuss a specific round rather than one number."],"words":["мою игру","моя игра","мой уровень","отзыв","feedback","my game"]},
	"COMMUNICATION": {"ru":["Как лучше давать инфу тиммейтам?","Как наладить общение в команде?"],"en":["How should I communicate information?","How can I improve team communication?"],"answer_ru":["короткая точная инфа полезнее длинного объяснения во время раунда","не спорь во время контакта, обсуждай ошибки после раунда"],"answer_en":["Short accurate information beats long explanations mid-round.","Don't argue during contact; review mistakes after the round."],"words":["инфу","коммуникац","общение в команд","communicat","comms"]},
	"ENTRY": {"ru":["Как лучше выходить первым?","Что важнее для энтри?"],"en":["How do I enter first?","What matters for an entry fragger?"],"answer_ru":["договаривайся о флешке и размене, не выходи один без плана","создавай пространство, не оценивай каждый выход только по киллам"],"answer_en":["Coordinate flashes and trades before entering.","Create space; don't judge every entry by kills alone."],"words":["энтри","entry","выходить первым"]},
	"SUPPORT": {"ru":["Как стать полезнее на саппорте?","Как лучше помогать тиммейтам?"],"en":["How can I improve as support?","How can I help teammates more?"],"answer_ru":["гранаты, размены и своевременная помощь важнее красивого счёта","смотри, что нужно игроку впереди тебя, и помогай по таймингу"],"answer_en":["Utility, trades and timely help matter more than a pretty score.","Watch what the player ahead needs and support on time."],"words":["саппорт","support","помогать тиммейт"]},
	"LURK": {"ru":["Как правильно люркать?","Как выбирать тайминг люрка?"],"en":["How should I lurk?","How do I time a lurk?"],"answer_ru":["не отрывайся от плана команды, собирай инфу и играй по таймингу","люрк должен создавать давление, а не оставлять команду вчетвером"],"answer_en":["Stay connected to the plan, gather info and time your move.","A lurk should create pressure, not abandon the team."],"words":["люрк","lurk"]},
	"GOALS": {"ru":["Какие цели на сезон?","Чего хочешь добиться в карьере?"],"en":["What are your goals this season?","What do you want from your career?"],"answer_ru":["хочу прогрессировать и показывать результат, остальное по ходу сезона","важнее реальные шаги вперёд, чем громкие обещания"],"answer_en":["I want to improve and deliver results; we'll see how the season goes.","Real progress matters more than big promises."],"words":["цели","добиться","goals","career","карьер"]},
	"CELEBRATE": {"ru":["Поздравляю с победой!","Удачи в следующем матче!"],"en":["Congratulations on the win!","Good luck in your next match!"],"answer_ru":["спасибо, дальше надо сохранять концентрацию","приятно, но впереди ещё работа"],"answer_en":["Thanks, now we need to stay focused.","Appreciate it, still work ahead."],"words":["поздрав","удачи","congrat","good luck"]},
	"LOSS": {"ru":["Как пережить обидное поражение?","Что делать после неудачного матча?"],"en":["How do you deal with a tough loss?","What after a bad match?"],"answer_ru":["разбери ошибки после паузы, не ищи виноватых сразу","одна плохая игра не определяет весь сезон"],"answer_en":["Review mistakes after a break; don't rush to blame people.","One bad game doesn't define a season."],"words":["поражени","неудачн","loss","bad match"]},
	"EQUIPMENT": {"ru":["Стоит ли менять мышку?","Как подобрать настройки девайсов?"],"en":["Should I change my mouse?","How do I choose my equipment settings?"],"answer_ru":["не меняй рабочие настройки каждый день, дай себе привыкнуть","удобство и стабильность важнее дорогих девайсов"],"answer_en":["Don't change working settings every day; allow time to adapt.","Comfort and consistency matter more than expensive gear."],"words":["мышк","девайс","настройк","mouse","equipment","settings"]},
	"OTHER": {"ru":["Можно спросить кое-что?","Есть минутка поговорить?"],"en":["Can I ask you something?","Got a minute to talk?"],"answer_ru":["уточни, что именно хочешь обсудить","расскажи подробнее, чтобы я понял вопрос"],"answer_en":["Tell me what exactly you want to discuss.","Give me a little more detail so I understand."],"words":[]}
}
const CONTEXTS := {
	"ONLINE": ["сейчас свободен","I'm free now"],
	"PARTY": ["сейчас уже в пати","I'm already in a party"],
	"IN TOURNAMENT": ["сейчас на турнире","I'm at a tournament"],
	"PREPARING FOR TOURNAMENT": ["готовлюсь к турниру","I'm preparing for a tournament"],
	"TEAM MATCH DAY": ["сегодня командный матч","It's team match day"],
	"TEAM PRACTICE": ["у меня пракки","I'm in team practice"],
	"TRAINING": ["сейчас тренируюсь","I'm training"],
	"IN MATCH": ["сейчас в матче","I'm in a match"],
	"STREAMING": ["сейчас стримлю","I'm streaming"],
	"SLEEPING": ["отложу разговор до пробуждения","I'll leave the conversation until I wake up"],
	"AT SCHOOL": ["сейчас учёба","I'm at school"],
	"AT WORK": ["сейчас работа","I'm at work"],
	"RECOVERING": ["восстанавливаюсь после нагрузки","I'm recovering"],
	"ON BREAK": ["сейчас на перерыве","I'm on a break"],
	"DAY OFF": ["сегодня выходной","It's my day off"],
	"FACEIT LIMIT REACHED": ["на сегодня лимит матчей","I've hit today's match limit"],
	"WEEKLY FACEIT LIMIT": ["на неделю лимит матчей","I've hit my weekly match limit"],
	"RETIRED": ["уже не играю профессионально","I've retired from competition"],
	"BANNED": ["сейчас блокировка FACEIT","I'm suspended from FACEIT"],
	"PLAYER BUSY": ["сейчас занят","I'm busy"],
	"OFFLINE": ["сейчас не у компьютера","I'm away from my PC"]
}
const TONES := {
	"CALM": ["спокойно,","No rush,"],
	"COMPETITIVE": ["по делу:","To the point:"],
	"WARM": ["слушай,","Hey,"],
	"RESERVED": ["ну,","Well,"],
	"ANALYTICAL": ["если коротко:","In short:"],
	"IMPULSIVE": ["блин,","Damn,"],
	"LOYAL": ["смотри,","Look,"],
	"AMBITIOUS": ["суть такая:","Here's the thing:"]
}
const SITUATION_COUNT := 6048
const SITUATIONAL := {
	"ONLINE":["PLAY","HELLO","TRAIN","ELO"],"PARTY":["ROLE","COMMUNICATION","MAP","PLAY"],
	"IN TOURNAMENT":["EVENT","CELEBRATE","GOALS","SCHEDULE"],"PREPARING FOR TOURNAMENT":["EVENT","TRAIN","GOALS","CELEBRATE"],
	"TEAM MATCH DAY":["EVENT","CELEBRATE","TEAM","SCHEDULE"],"TEAM PRACTICE":["TRAIN","ROLE","COMMUNICATION","SCHEDULE"],
	"TRAINING":["TRAIN","AIM","MOVEMENT","DEMO"],"IN MATCH":["CELEBRATE","SCHEDULE","PRAISE","REST"],
	"STREAMING":["STREAM","HELLO","SCHEDULE","EQUIPMENT"],"SLEEPING":["REST","SCHEDULE","HELLO","APOLOGY"],
	"AT SCHOOL":["STUDY","SCHEDULE","HELLO","REST"],"AT WORK":["WORK","SCHEDULE","REST","HELLO"],
	"RECOVERING":["REST","TILT","SCHEDULE","APOLOGY"],"ON BREAK":["REST","TILT","SCHEDULE","HELLO"],
	"DAY OFF":["REST","HELLO","GOALS","STREAM"],"FACEIT LIMIT REACHED":["REST","ELO","DEMO","SCHEDULE"],
	"WEEKLY FACEIT LIMIT":["GOALS","REST","DEMO","SCHEDULE"],"RETIRED":["GOALS","DEMO","TEAM","TRAIN"],
	"BANNED":["SCHEDULE","REST","DEMO","GOALS"],"PLAYER BUSY":["SCHEDULE","APOLOGY","REST","HELLO"],
	"OFFLINE":["SCHEDULE","HELLO","REST","GOALS"]
}
const FOLLOWUPS := {
	"HELLO":["GOALS","PLAY","SCHEDULE"],"PLAY":["ROLE","MAP","COMMUNICATION"],"EVENT":["GOALS","TEAM","CELEBRATE"],
	"TRAIN":["AIM","MOVEMENT","DEMO"],"AIM":["MOVEMENT","EQUIPMENT","AWP"],"ROLE":["ENTRY","SUPPORT","LURK"],
	"TEAM":["ROLE","IGL","COMMUNICATION"],"ELO":["RANK","TILT","DEMO"],"LOSS":["TILT","DEMO","REST"],
	"APOLOGY":["HELLO","SCHEDULE","REST"],"INSULT":["APOLOGY","REST","SCHEDULE"],"STREAM":["EQUIPMENT","SCHEDULE","HELLO"],
	"IGL":["ECONOMY","COMMUNICATION","UTILITY"],"MAP":["UTILITY","LURK","ROLE"],"CLUTCH":["TILT","AIM","DEMO"],
	"DEMO":["FEEDBACK","TRAIN","MAP"],"FRIEND":["HELLO","GOALS","SCHEDULE"]
}

# An explicit invitation is an action, unlike a question about FACEIT.
# Negation and future-time wording never auto-join a party.
static func party_intent(raw: String) -> bool:
	var words := raw.to_lower().strip_edges()
	for ch in ["?",".",",","!",";",":","-","(",")"]:
		words = words.replace(ch," ")
	var tokens := words.split(" ",false)
	for token in ["не","нет","без","потом","завтра","вечером","позже","not","no","later","tomorrow","tonight","don't","never"]:
		if token in tokens:
			return false
	var normalized := " ".join(tokens)
	if normalized.contains("как ") or normalized.contains("почему ") or normalized.contains("how ") or normalized.contains("why "):
		return false
	for phrase in ["го фейсит","го фэйсит","го faceit","го кат","го одну","го в пати","го пати","го играть","го кс","сыграем","погнали","пойдём играть","пойдем играть","залетай в пати","вступай в пати","давай сыграем","давай катку","давай в пати","want to queue","play a match together","play together","join my party","let's queue","lets queue","faceit party"]:
		if normalized.contains(phrase):
			return true
	return normalized in ["го","queue","party"]

static func classify(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	# Exact authored prompts have priority over overlapping keywords.
	for key in TOPICS:
		for lang in ["ru","en"]:
			for phrase in TOPICS[key][lang]:
				if s==str(phrase).to_lower():
					return str(key)
	if s.contains("нахуй") or s.contains("долбо") or s.contains("идиот") or s.contains("fuck you") or s.contains("idiot"):
		return "INSULT"
	# Specific topics before broad queue/team/training words.
	for key in ["APOLOGY","ROLE","AWP","AIM","UTILITY","MOVEMENT","MAP","DEMO","IGL","ECONOMY","CLUTCH","TILT","RANK","REST","STREAM","SCHEDULE","WORK","STUDY","FRIEND","FEEDBACK","COMMUNICATION","ENTRY","SUPPORT","LURK","GOALS","CELEBRATE","LOSS","EQUIPMENT","EVENT","PLAY","PRAISE","TEAM","ELO","TRAIN","HELLO"]:
		for word in TOPICS[key]["words"]:
			if str(word).length()>3 and s.contains(str(word)):
				return key
			if str(word).length()<=3:
				var normalized := s
				for punctuation in ["?",".",",","!",";",":","-","(",")"]:
					normalized = normalized.replace(punctuation," ")
				if str(word) in normalized.split(" ",false):
					return key
	if s in ["ку","го","йо","hi","hey","hello"]: return "HELLO" if s!="го" else "PLAY"
	return "OTHER"

static func _pick(values: Array, seed: int) -> String:
	return str(values[posmod(seed,values.size())])

static func compose(key: String,status: String,detail: String,tone: String,seed: int,warmth: float,friend: bool) -> Dictionary:
	var row: Dictionary = TOPICS.get(key,TOPICS["OTHER"])
	var context: Array = CONTEXTS.get(status,CONTEXTS["OFFLINE"])
	var voice: Array = TONES.get(tone,TONES["CALM"])
	var ru := str(context[0])
	var en := str(context[1])
	if not detail.is_empty() and status in ["IN TOURNAMENT","PREPARING FOR TOURNAMENT","ON BREAK"]:
		ru += " ("+detail+")"
		en += " ("+detail+")"
	var ar := _pick(row["answer_ru"],seed)
	var ae := _pick(row["answer_en"],seed)
	if key=="PLAY" and status not in ["ONLINE","PARTY"]:
		ar = "катку сейчас не потяну, напиши когда буду доступен"
		ae = "I can't queue now; message when I'm available"
	elif key=="PLAY" and warmth<34.0:
		ar = "пока предпочту соло, может в другой раз"
		ae = "I'll stick to solo for now, maybe another time"
	elif key=="FRIEND" and warmth<34.0:
		ar = "пока не знакомы, давай без спешки"
		ae = "We don't know each other yet; no rush"
	elif key=="APOLOGY" and warmth<25.0:
		ar = "услышал, но доверие ещё надо вернуть"
		ae = "I hear you, but trust needs to be rebuilt"
	elif key=="HELLO" and not friend and warmth<34.0:
		ar = "привет, что хотел обсудить?"
		ae = "Hi, what did you want to discuss?"
	# All topics stay meaningful when busy: a short topical response, then
	# no promises of availability or an automatic invitation.
	var tail_ru := ""
	var tail_en := ""
	if warmth>=80.0 and friend:
		tail_ru = " Рад, что написал."
		tail_en = " Glad you wrote."
	elif warmth<22.0 and key not in ["APOLOGY","HELLO"]:
		tail_ru = " Только без лишних сообщений."
		tail_en = " Please don't flood the chat."
	return {"ru":str(voice[0])+" "+ru+". "+ar+tail_ru,"en":str(voice[1])+" "+en+". "+ae+tail_en}

static func _choose(pool: Array, used: Array, recent_topics: Array, seed: int) -> String:
	for offset in range(pool.size()):
		var key := str(pool[posmod(seed+offset,pool.size())])
		if not key in used and not key in recent_topics:
			return key
	for offset in range(pool.size()):
		var key := str(pool[posmod(seed+offset,pool.size())])
		if not key in used:
			return key
	return ""

# Exactly three distinct intents. Stable on redraw; a new exchange, actual
# presence change or a new day changes the context, not a random UI reroll.
static func suggestions(id: String,status: String,relation: Dictionary,friend: bool,authority: float,history: Array,day: int,language: String) -> Array:
	var recent_topics: Array = []
	var recent_text: Array = []
	var serial := 0
	var last := ""
	for item in history:
		serial = maxi(serial,int(item.get("serial",0)))
		if item.get("source","")!="PLAYER":
			continue
		var text := str(item.get("text",""))
		var key := str(item.get("topic",""))
		if key.is_empty():
			key = classify(text)
		if last.is_empty():
			last = key
		recent_topics.append(key)
		recent_text.append(text.to_lower())
		if recent_topics.size()>=4:
			break
	var seed := (id+"/"+status+"/"+str(day)+"/"+str(serial)).hash()
	var trust := int(relation.get("trust",40))
	var tension := int(relation.get("tension",0))
	var situational: Array = SITUATIONAL.get(status,SITUATIONAL["OFFLINE"])
	var follow: Array = FOLLOWUPS.get(last,["TRAIN","DEMO","ROLE","GOALS","AIM","MAP","ELO"])
	var social: Array = ["APOLOGY","REST","SCHEDULE","HELLO"] if tension>=30 or last=="INSULT" else (["PRAISE","FRIEND","GOALS","HELLO","CELEBRATE"] if friend or trust>=55 or authority>=50.0 else ["HELLO","FRIEND","PRAISE","TRAIN","SCHEDULE"])
	# Never offer queueing now when the contact cannot play.
	if status not in ["ONLINE","PARTY"]:
		follow = follow.filter(func(k): return k!="PLAY")
		social = social.filter(func(k): return k!="PLAY")
	var chosen: Array = []
	for pool in [situational,follow,social,TOPICS.keys()]:
		if chosen.size()>=3:
			break
		var key := _choose(pool,chosen,recent_topics,seed+chosen.size()*137)
		if not key.is_empty():
			chosen.append(key)
	var result: Array = []
	var lang := "ru" if language=="ru" else "en"
	for index in range(chosen.size()):
		var key := str(chosen[index])
		var variants: Array = TOPICS[key][lang]
		var phrase := _pick(variants,seed+index*17)
		for offset in range(variants.size()):
			var variant := _pick(variants,seed+index*17+offset)
			if not variant.to_lower() in recent_text:
				phrase = variant
				break
		result.append({"topic":key,"text":phrase})
	return result
