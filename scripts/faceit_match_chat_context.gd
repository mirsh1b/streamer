extends RefCounted

# Fictional game dialogue. Context comes only from public match facts and the
# addressed message; no real-world quotations, predictions or account secrets.
const Base = preload("res://scripts/faceit_match_chat_voice.gd")
const REPLIES := {
	"FAN":[["спасибо, {name}, давай сначала катку доиграем",null],["ценю, {name}, сейчас фокус на игре",null],["ку, {name}, без суеты, играем)",null],["спс, {name}, после игры посмотрим",null],["привет, {name}, удачной катки",null],["{name}, спасибо за поддержку",null],["{name}, да обычная катка, погнали",null],["{name}, всё норм, не отвлекайся на ник",null]],
	"PRAISE":[["спс, {name}",null],["{name}, nice, продолжаем",null],["ценю, {name}, дальше работаем",null],["{name}, повезло с моментом немного",null],["спасибо, {name}, ещё не конец",null],["{name}, зачёт, погнали следующий",null],["спс, {name}, главное раунд",null],["{name}, спасибо, не расслабляемся",null]],
	"HELP":[["не за что, {name}",null],["{name}, так и играем вместе",null],["спс, {name}, ловим тайминг",null],["{name}, хорошая связка",null],["{name}, ещё раз так попробуем",null],["{name}, командная работа)",null],["{name}, за размены респект",null],["{name}, держим дистанцию и помогаем",null]],
	"HELLO":[["ку, {name}",null],["gl hf, {name}",null],["{name}, привет, погнали",null],["удачи, {name}",null],["{name}, здорово)",null],["салют, {name}",null],["{name}, хорошей игры",null],["го, {name}",null]],
	"THANKS":[["не за что, {name}",null],["{name}, всё норм",null],["{name}, пожалуйста)",null],["всегда пожалуйста, {name}",null],["{name}, без проблем",null],["{name}, играем дальше",null],["{name}, окей",null],["{name}, да всё хорошо",null]],
	"APOLOGY":[["бывает, {name}, некст",null],["{name}, забей, играем",null],["{name}, всё нормально",null],["без обид, {name}",null],["{name}, главное не повторять",null],["{name}, не тильтуй",null],["{name}, давай соберёмся",null],["принял, {name}",null]],
	"FRIEND":[["{name}, после катки гляну",null],["{name}, сейчас в игре, потом",null],["{name}, не обещаю, посмотрим",null],["{name}, сначала доиграем",null],["{name}, не отвлекайся пока",null],["{name}, напиши потом",null],["{name}, пока не до заявок",null],["{name}, посмотрим после матча",null]],
	"ENCOURAGE":[["да, {name}, до конца",null],["{name}, некст наш постараемся",null],["{name}, без паники",null],["{name}, согласен, ещё играем",null],["{name}, держимся",null],["{name}, давай собранно",null],["{name}, по одному раунду",null],["{name}, не сдаёмся",null]]
}
const MOMENTS := {
	"AWP_MULTI":[["{name}, с авика за раунд {kills}, хорошо",null],["{name}, раздал с AWP",null],["{name}, AWP работает: {kills} за раунд",null]],
	"HS_MULTI":[["{name}, {kills} хедов за раунд",null],["{name}, хорошая серия хедшотов",null],["{name}, точные попадания, {kills} хедшота",null]],
	"PLANT":[["{name}, спс за плент",null],["{name}, бомба поставлена, хорошо",null],["{name}, зачёт за установку",null]],
	"PISTOL":[["{name}, пистолетку взяли",null],["{name}, нормальное начало половины",null],["{name}, пистолеты в нашу пользу",null],["{name}, первый раунд половины наш",null],["{name}, хорошая пистолетка",null],["{name}, задел есть",null]],
	"HALF":[["{name}, смена сторон, {score}",null],["{name}, половина позади: {score}",null],["{name}, {score}, теперь другая сторона",null],["{name}, первую половину закончили",null],["{name}, теперь перестраиваемся",null],["{name}, не забываем про смену сторон",null]],
	"MATCH_POINT":[["{name}, у нас матч-пойнт, {score}",null],["{name}, один раунд до победы",null],["{name}, теперь дожать бы",null],["{name}, {score}, не отдаём следующий",null],["{name}, шанс закрыть карту",null],["{name}, ещё один раунд нужен",null]],
	"OVERTIME":[["{name}, допы, вот это катка",null],["{name}, {score}, переходим в овертайм",null],["{name}, не хватило обычных раундов",null],["{name}, ещё играем, допы",null],["{name}, никто не уступил в основное",null],["{name}, дополнительная серия начинается",null]],
	"COMEBACK":[["{name}, сравняли после {previous}",null],["{name}, с {previous} до {score}, мощно",null],["{name}, вернулись в игру, {score}",null],["{name}, отыграли отставание",null],["{name}, счёт снова равный",null],["{name}, вот это камбэк",null]],
	"DRY":[["{name}, три подряд отдали, соберёмся",null],["{name}, надо менять подход",null],["{name}, стоп, не тильтуем",null],["{name}, серия не в нашу пользу",null],["{name}, пора стабилизироваться",null],["{name}, давай без лишних пиков",null]],
	"FINISH_WIN":[["{name}, закрыли {score}, gg",null],["{name}, победа, хорошая катка",null],["{name}, дожали всё-таки",null],["{name}, забрали карту",null],["gg, {name}, итог {score}",null],["{name}, работа сделана",null]],
	"FINISH_LOSS":[["gg, {name}, не наша сегодня",null],["{name}, проиграли {score}, бывает",null],["{name}, тяжёлая катка, гл некст",null],["{name}, есть что разобрать после",null],["{name}, обидно, но уже всё",null],["{name}, до следующей катки",null]],
	"EXACT_MULTI":[["{name}, {kills} за раунд, сильно",null],["{name}, киллов за раунд: {kills}, хорош",null],["{name}, {kills} забрал за один раунд",null],["{name}, счёт {score}, а ты {kills} положил",null],["{name}, {kills} за раунд, жесть",null],["{name}, хороший раунд на {kills} убийства",null]]
}
const SUFFIX := {
	"CALM":[["всё по раундам",null],["спокойно",null],["без суеты",null]],
	"COMPETITIVE":[["держим темп",null],["работаем",null],["не расслабляемся",null]],
	"WARM":[["бро)",null],["респект",null],["держимся",null]],
	"RESERVED":[["норм",null],["ок",null],["ясно",null]],
	"ANALYTICAL":[["по ситуации",null],["без лишнего риска",null],["фокус",null]],
	"IMPULSIVE":[["жесть",null],["бля",null],["ахах",null]],
	"LOYAL":[["держимся вместе",null],["командой дальше",null],["без претензий",null]],
	"AMBITIOUS":[["дальше больше",null],["на максимум",null],["ещё поработаем",null]]
}

static func _render_pair(pair: Array,name: String,facts: Dictionary) -> Dictionary:
	var value := str(pair[0]).replace("{score}",str(facts.get("score",""))).replace("{previous}",str(facts.get("previous",""))).replace("{kills}",str(facts.get("kills","")))
	value=value.replace("{name}",name)
	return {"ru":value,"en":value}

static func reply(topic: String,style: String,name: String,rng: RandomNumberGenerator,channel: String) -> Dictionary:
	var bank: Array=REPLIES.get(topic,REPLIES["PRAISE"])
	var result := _render_pair(bank[rng.randi_range(0,bank.size()-1)],name,{})
	# A fan's request is never represented as a real invitation or acceptance.
	# Short answers are much more common than the longer variations.
	if topic not in ["FRIEND","FAN"] and style!="RESERVED" and rng.randf()<0.22:
		var options: Array=SUFFIX.get("WARM" if channel=="ALL" and style=="LOYAL" else style,SUFFIX["CALM"])
		var tail: Array=options[rng.randi_range(0,options.size()-1)]
		result["ru"]+=". "+str(tail[0])
		result["en"]=result["ru"]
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
		result["en"]=result["ru"]
	return result
