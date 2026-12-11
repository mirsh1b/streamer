extends RefCounted

# Fictional game dialogue. Context comes only from public match facts and the
# addressed message; no real-world quotations, predictions or account secrets.
const Base = preload("res://scripts/faceit_match_chat_voice.gd")
const REPLIES := {
	"FAN":[["спасибо, {name}, давай сначала катку доиграем","thanks, {name}, let's finish the game first"],["ценю, {name}, сейчас фокус на игре","appreciate it, {name}, focusing on the game now"],["ку, {name}, без суеты, играем)","hey, {name}, no rush, let's play :)"],["спс, {name}, после игры посмотрим","thanks, {name}, we'll see after the game"],["привет, {name}, удачной катки","hey, {name}, good luck"],["{name}, спасибо за поддержку","{name}, thanks for the support"],["{name}, да обычная катка, погнали","{name}, just a regular game, let's go"],["{name}, всё норм, не отвлекайся на ник","{name}, all good, don't get distracted by the name"]],
	"PRAISE":[["спс, {name}","thanks, {name}"],["{name}, nice, продолжаем","{name}, nice, keep going"],["ценю, {name}, дальше работаем","appreciate it, {name}, keep working"],["{name}, повезло с моментом немного","{name}, got a little lucky there"],["спасибо, {name}, ещё не конец","thanks, {name}, not over yet"],["{name}, зачёт, погнали следующий","{name}, cheers, onto the next"],["спс, {name}, главное раунд","thanks, {name}, the round is what matters"],["{name}, спасибо, не расслабляемся","{name}, thanks, stay sharp"]],
	"HELP":[["не за что, {name}","no problem, {name}"],["{name}, так и играем вместе","{name}, keep playing together"],["спс, {name}, ловим тайминг","thanks, {name}, keep the timing"],["{name}, хорошая связка","{name}, nice teamwork"],["{name}, ещё раз так попробуем","{name}, let's try that again"],["{name}, командная работа)","{name}, teamwork :)"],["{name}, за размены респект","{name}, respect the trades"],["{name}, держим дистанцию и помогаем","{name}, stay close enough to help"]],
	"HELLO":[["ку, {name}","hey, {name}"],["gl hf, {name}","gl hf, {name}"],["{name}, привет, погнали","{name}, hey, let's go"],["удачи, {name}","good luck, {name}"],["{name}, здорово)","{name}, hey :)"],["салют, {name}","hi, {name}"],["{name}, хорошей игры","{name}, have a good one"],["го, {name}","let's go, {name}"]],
	"THANKS":[["не за что, {name}","no problem, {name}"],["{name}, всё норм","{name}, all good"],["{name}, пожалуйста)","{name}, you're welcome :)"],["всегда пожалуйста, {name}","anytime, {name}"],["{name}, без проблем","{name}, no worries"],["{name}, играем дальше","{name}, keep playing"],["{name}, окей","{name}, okay"],["{name}, да всё хорошо","{name}, it's all good"]],
	"APOLOGY":[["бывает, {name}, некст","happens, {name}, next round"],["{name}, забей, играем","{name}, forget it, keep playing"],["{name}, всё нормально","{name}, all good"],["без обид, {name}","no hard feelings, {name}"],["{name}, главное не повторять","{name}, just don't repeat it"],["{name}, не тильтуй","{name}, don't tilt"],["{name}, давай соберёмся","{name}, let's regroup"],["принял, {name}","got it, {name}"]],
	"FRIEND":[["{name}, после катки гляну","{name}, I'll check after the game"],["{name}, сейчас в игре, потом","{name}, in game now, later"],["{name}, не обещаю, посмотрим","{name}, no promises, we'll see"],["{name}, сначала доиграем","{name}, let's finish first"],["{name}, не отвлекайся пока","{name}, stay focused for now"],["{name}, напиши потом","{name}, message me later"],["{name}, пока не до заявок","{name}, not dealing with requests now"],["{name}, посмотрим после матча","{name}, we'll see after the match"]],
	"ENCOURAGE":[["да, {name}, до конца","yeah, {name}, play it out"],["{name}, некст наш постараемся","{name}, let's try to get the next one"],["{name}, без паники","{name}, no panic"],["{name}, согласен, ещё играем","{name}, agreed, still playing"],["{name}, держимся","{name}, hang in there"],["{name}, давай собранно","{name}, let's stay focused"],["{name}, по одному раунду","{name}, one round at a time"],["{name}, не сдаёмся","{name}, don't give up"]]
}
const MOMENTS := {
	"AWP_MULTI":[["{name}, с авика за раунд {kills}, хорошо","{kills} with the AWP that round, nice {name}"],["{name}, раздал с AWP","nice AWP round, {name}"],["{name}, AWP работает: {kills} за раунд","AWP doing work, {kills} that round, {name}"]],
	"HS_MULTI":[["{name}, {kills} хедов за раунд","{kills} headshots in one round, {name}"],["{name}, хорошая серия хедшотов","nice headshot streak, {name}"],["{name}, точные попадания, {kills} хедшота","clean shots, {kills} headshots, {name}"]],
	"PLANT":[["{name}, спс за плент","thanks for the plant, {name}"],["{name}, бомба поставлена, хорошо","bomb planted, nice {name}"],["{name}, зачёт за установку","good plant, {name}"]],
	"PISTOL":[["{name}, пистолетку взяли","pistol round secured, {name}"],["{name}, нормальное начало половины","good start to the half, {name}"],["{name}, пистолеты в нашу пользу","pistols went our way, {name}"],["{name}, первый раунд половины наш","first round of the half is ours, {name}"],["{name}, хорошая пистолетка","nice pistol round, {name}"],["{name}, задел есть","good start, {name}"]],
	"HALF":[["{name}, смена сторон, {score}","side switch, {name}, {score}"],["{name}, половина позади: {score}","half done, {name}: {score}"],["{name}, {score}, теперь другая сторона","{name}, {score}, other side now"],["{name}, первую половину закончили","first half finished, {name}"],["{name}, теперь перестраиваемся","time to adapt, {name}"],["{name}, не забываем про смену сторон","remember the side switch, {name}"]],
	"MATCH_POINT":[["{name}, у нас матч-пойнт, {score}","match point, {name}, {score}"],["{name}, один раунд до победы","one round from the win, {name}"],["{name}, теперь дожать бы","time to close it out, {name}"],["{name}, {score}, не отдаём следующий","{name}, {score}, don't give away the next"],["{name}, шанс закрыть карту","chance to close the map, {name}"],["{name}, ещё один раунд нужен","need one more round, {name}"]],
	"OVERTIME":[["{name}, допы, вот это катка","overtime, what a game, {name}"],["{name}, {score}, переходим в овертайм","{name}, {score}, into overtime"],["{name}, не хватило обычных раундов","regulation wasn't enough, {name}"],["{name}, ещё играем, допы","still playing, overtime, {name}"],["{name}, никто не уступил в основное","neither side won regulation, {name}"],["{name}, дополнительная серия начинается","extra rounds starting, {name}"]],
	"COMEBACK":[["{name}, сравняли после {previous}","tied it after {previous}, {name}"],["{name}, с {previous} до {score}, мощно","from {previous} to {score}, {name}, huge"],["{name}, вернулись в игру, {score}","back in the game, {name}, {score}"],["{name}, отыграли отставание","clawed back the deficit, {name}"],["{name}, счёт снова равный","level again, {name}"],["{name}, вот это камбэк","what a comeback, {name}"]],
	"DRY":[["{name}, три подряд отдали, соберёмся","lost three straight, regroup, {name}"],["{name}, надо менять подход","need a different approach, {name}"],["{name}, стоп, не тильтуем","hold up, don't tilt, {name}"],["{name}, серия не в нашу пользу","streak going against us, {name}"],["{name}, пора стабилизироваться","time to stabilize, {name}"],["{name}, давай без лишних пиков","avoid needless peeks, {name}"]],
	"FINISH_WIN":[["{name}, закрыли {score}, gg","closed it {score}, gg {name}"],["{name}, победа, хорошая катка","won it, good game {name}"],["{name}, дожали всё-таки","closed it out after all, {name}"],["{name}, забрали карту","map secured, {name}"],["gg, {name}, итог {score}","gg {name}, final {score}"],["{name}, работа сделана","job done, {name}"]],
	"FINISH_LOSS":[["gg, {name}, не наша сегодня","gg {name}, not our game today"],["{name}, проиграли {score}, бывает","lost {score}, happens, {name}"],["{name}, тяжёлая катка, гл некст","rough game, gl next, {name}"],["{name}, есть что разобрать после","something to review after, {name}"],["{name}, обидно, но уже всё","rough, but it's done, {name}"],["{name}, до следующей катки","until the next game, {name}"]],
	"EXACT_MULTI":[["{name}, {kills} за раунд, сильно","{kills} in a round, huge, {name}"],["{name}, киллов за раунд: {kills}, хорош","nice {kills} kills, {name}"],["{name}, {kills} забрал за один раунд","{kills} in one round, {name}"],["{name}, счёт {score}, а ты {kills} положил","{name}, {score} now, you got {kills}"],["{name}, {kills} за раунд, жесть","{kills} frags that round, wild, {name}"],["{name}, хороший раунд на {kills} убийства","nice {kills}-kill round, {name}"]]
}
const SUFFIX := {
	"CALM":[["всё по раундам","one round at a time"],["спокойно","stay calm"],["без суеты","no rush"]],
	"COMPETITIVE":[["держим темп","keep the pace"],["работаем","keep working"],["не расслабляемся","stay sharp"]],
	"WARM":[["бро)","bro :)"],["респект","respect"],["держимся","hang in there"]],
	"RESERVED":[["норм","fine"],["ок","ok"],["ясно","right"]],
	"ANALYTICAL":[["по ситуации","play the situation"],["без лишнего риска","avoid needless risks"],["фокус","focus"]],
	"IMPULSIVE":[["жесть","wild"],["бля","damn"],["ахах","haha"]],
	"LOYAL":[["держимся вместе","stick together"],["командой дальше","keep playing together"],["без претензий","no blame"]],
	"AMBITIOUS":[["дальше больше","more to come"],["на максимум","give it everything"],["ещё поработаем","keep working"]]
}

static func _render_pair(pair: Array,name: String,facts: Dictionary) -> Dictionary:
	var out: Dictionary={}
	for i in range(2):
		var value := str(pair[i]).replace("{score}",str(facts.get("score",""))).replace("{previous}",str(facts.get("previous",""))).replace("{kills}",str(facts.get("kills","")))
		# Nicknames are literal, not a second template evaluation.
		out["ru" if i==0 else "en"]=value.replace("{name}",name)
	return out

static func reply(topic: String,style: String,name: String,rng: RandomNumberGenerator,channel: String) -> Dictionary:
	var bank: Array=REPLIES.get(topic,REPLIES["PRAISE"])
	var result := _render_pair(bank[rng.randi_range(0,bank.size()-1)],name,{})
	# A fan's request is never represented as a real invitation or acceptance.
	# Short answers are much more common than the longer variations.
	if topic not in ["FRIEND","FAN"] and style!="RESERVED" and rng.randf()<0.22:
		var options: Array=SUFFIX.get("WARM" if channel=="ALL" and style=="LOYAL" else style,SUFFIX["CALM"])
		var tail: Array=options[rng.randi_range(0,options.size()-1)]
		result["ru"]+=". "+str(tail[0])
		result["en"]+=". "+str(tail[1])
	return result

static func moment(topic: String,style: String,name: String,rng: RandomNumberGenerator,channel: String,facts: Dictionary={}) -> Dictionary:
	if not MOMENTS.has(topic):
		return Base.render(topic,style,name,rng,channel)
	var bank: Array=MOMENTS[topic]
	var result := _render_pair(bank[rng.randi_range(0,bank.size()-1)],name,facts)
	if topic not in ["FINISH_WIN","FINISH_LOSS"] and style!="RESERVED" and rng.randf()<0.3:
		var options: Array=SUFFIX.get("WARM" if channel=="ALL" and style=="LOYAL" else style,SUFFIX["CALM"])
		var tail: Array=options[rng.randi_range(0,options.size()-1)]
		result["ru"]+=". "+str(tail[0])
		result["en"]+=". "+str(tail[1])
	return result
