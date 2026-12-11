extends RefCounted

# Original fictional status clauses inspired by public interviews. Source IDs
# are editorial provenance only, not claims about actual private personality.
# Never import real teams, current form, achievements or dates into a save.
const Personality = preload("res://scripts/npc_chat_personality.gd")
const CatalogVoice = preload("res://scripts/link_profile_catalog_voice.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const PROFILES := {
	"s1mple": ["COMPETITIVE","28912",["Хочу снова бороться за первое место","Моя цель — вернуться на вершину HLTV","Надо вернуть свой лучший CS"],["Трофей есть, но моя планка выше","Хочу, чтобы такие победы стали нормой","За результатом должна стоять стабильность"],["Не тот результат, за которым я пришёл","Пора доказывать свой уровень на сервере","Не хочу привыкать к поражениям"],["I want to fight for first place again","My goal is to reach the HLTV summit again","Need to get my best CS back"],["A trophy, but my standard is higher","Want wins like this to become normal","Results need consistency behind them"],["Not the result I came for","Time to prove my level on the server","I don't want to get used to losing"]],
	"donk": ["AMBITIOUS","43363",["Хочу прибавлять и выигрывать вместе с командой","Нужно лучше использовать свои моменты","Каждый матч — шанс стать полезнее"],["Кубок наш, но ещё есть куда расти","Рад за ребят, дальше работаем","Хочу закрепить именно командный результат"],["Надо делать больше для команды","Посмотрю, где мог сыграть полезнее","Ошибки не повод переставать работать"],["Want to grow and win together","Need to make more of my opportunities","Every match is a chance to contribute more"],["Our cup, still room to grow","Happy for the guys, back to work","Want to build on the team result"],["Need to do more for the team","I'll review where I could contribute more","Mistakes aren't a reason to stop working"]],
	"m0nesy": ["WARM","41875",["Хочу больше практики и свободы в игре","Надо лучше чувствовать моменты с AWP","Учусь на каждой сложной карте"],["Рад за команду, хочется ещё таких финалов","Спасибо всем, кто болел, дальше работаем","Крутой результат, но хочу ещё расти"],["Обидно, будем разбирать решающие моменты","Нужно спокойнее играть важные раунды","Спасибо за поддержку, ещё вернёмся"],["Want more practice and freedom in game","Need a better feel for AWP timings","Learning from every difficult map"],["Happy for the team, want more finals like this","Thanks to the fans, back to work","Great result, still want to grow"],["It hurts, we'll review the deciding moments","Need more composure in key rounds","Thanks for the support, we'll be back"]],
	"zywoo": ["CALM","39332",["Хочу получать удовольствие от хорошего CS","Главное — чувствовать игру вместе с ребятами","Стараюсь играть свою игру без лишнего давления"],["Приятно выиграть вместе, теперь можно выдохнуть","Очень рад за состав, отличный момент","Хочется просто насладиться этой победой"],["Надо снова найти общий ритм","Не всё получается, будем работать спокойно","Главное — не терять удовольствие от игры"],["Want to enjoy playing good CS","The main thing is feeling the game with the guys","Trying to play my own game without extra pressure"],["Nice to win together, time to breathe","Really happy for the roster, great moment","Just want to enjoy this win"],["Need to find our rhythm together again","Not everything works, we'll keep calm","Don't lose the enjoyment of playing"]],
	"niko": ["COMPETITIVE","40720",["Хочу бороться за самые важные трофеи","Цель — решать на большой сцене","Нужно держать уровень против лучших"],["Хороший шаг, хочется ещё больших титулов","Доволен результатом, но впереди новые цели","Такие победы нужно закреплять"],["Слишком много упущенных возможностей","Результат не устраивает, надо прибавлять","Нужно лучше играть решающие раунды"],["Want to compete for the biggest trophies","Goal: deliver on the big stage","Need to maintain my level against the best"],["Good step, want more big titles","Happy with the result, new goals ahead","Need to build on wins like this"],["Too many missed opportunities","Not satisfied, need to improve","Need to play the deciding rounds better"]],
	"karrigan": ["ANALYTICAL","42598",["Хочу, чтобы каждый понимал свою роль","Нужно выстроить доверие в составе","Работаю над тем, чтобы команда играла как единое целое"],["Рад, что команда смогла довести дело до конца","Победа — результат работы всех пятерых","Хочется сохранить командный ритм"],["Надо пересмотреть наши решения и свою работу","Не ищу виноватых, нужно найти командное решение","Следующий шаг — вернуть уверенность составу"],["Want everyone to understand their role","Need to build trust within the roster","Working toward a team that plays as one"],["Happy the team could finish the job","The win comes from all five players","Want to preserve our team rhythm"],["Need to review our decisions and my own work","Not looking for blame, need a team solution","Next step is restoring the roster's confidence"]],
	"ropz": ["RESERVED","43608",["Работа над деталями","Стабильность важнее красивых цифр","Подготовка, тайминги, решения"],["Хороший командный результат","Трофей в коллекции. Дальше работа","Приятно, когда подготовка окупается"],["Не хватило качества в деталях","Нужно разобраться с ошибками","Сбрасываю результат, готовлюсь дальше"],["Working on details","Consistency over flashy numbers","Preparation, timings, decisions"],["Good team result","Trophy secured. Back to work","Nice when preparation pays off"],["Details weren't good enough","Need to address mistakes","Resetting, preparing for what's next"]],
	"jame": ["ANALYTICAL","43911",["Хочу найти понятную систему решений","Нужно уменьшить количество повторяющихся ошибок","Сначала структура, потом амбиции"],["Приятно, когда план выдерживает проверку","Результат есть, систему всё равно нужно улучшать","Хорошая победа, разбор ещё впереди"],["Нужно понять, какие решения не сработали","Счёт не объясняет всех проблем","Пересмотрю подготовку и коллы"],["Want a clear decision-making system","Need fewer recurring mistakes","Structure first, ambitions second"],["Nice when a plan survives the test","Result is there, system still needs work","Good win, review still ahead"],["Need to understand which decisions failed","Score doesn't explain every problem","I'll review preparation and calls"]],
	"sh1ro": ["ANALYTICAL","41938",["Хочу увереннее принимать решения","Работаю над стабильностью в сложных раундах","Форму нужно подтверждать игрой"],["Победа даёт уверенность, дальше работаем","Рад за команду, хочу сохранить этот уровень","Хороший результат, надо закрепить"],["Нужно спокойно разобрать ошибки","Не хочу делать выводы по одной серии","Пора восстановить уверенность в решениях"],["Want more confidence in decisions","Working on consistency in difficult rounds","Form needs to be proven in games"],["Winning builds confidence, back to work","Happy for the team, want to keep this level","Good result, need to build on it"],["Need a calm review of mistakes","Don't want conclusions from one series","Time to regain confidence in decisions"]],
	"b1t": ["CALM","45927",["Хочу играть хороший командный CS","Нужно лучше чувствовать взаимодействие","Работаю над стабильностью своих позиций"],["Рад, что удалось показать нашу игру","Хороший CS всей команды, приятно выиграть","Ценю такие матчи с ребятами"],["Нужно вернуть качество нашей игры","Хочу лучше реализовывать моменты","Пора работать над взаимодействием"],["Want to play good team CS","Need a better feel for team coordination","Working on consistency in my positions"],["Happy we showed our game","Good CS from the whole team, nice to win","Value matches like this with the guys"],["Need to restore the quality of our game","Want to make more of my chances","Time to work on coordination"]],
	"flamez": ["LOYAL","36779",["Хочу максимально хорошо выполнять свою роль","Главное — помогать ребятам раскрыться","Работаю над командными контактами"],["Каждый сделал свою работу, кайф","Рад, что все роли сработали вместе","Отличный результат для всей пятёрки"],["Нужно лучше помогать друг другу","Разберём взаимодействие и первые контакты","Один турнир не отменяет работу команды"],["Want to perform my role as well as possible","Main thing is helping teammates shine","Working on team engagements"],["Everyone did their job, feels great","Happy all the roles worked together","Great result for the whole five"],["Need to help each other more","Review coordination and opening fights","One event doesn't erase the team's work"]],
	"xantares": ["COMPETITIVE","40641",["Хочу продолжать расти и показывать сильный CS","Мечтаю, чтобы турецкий CS был сильнее","Цель — конкурировать с лучшими на сцене"],["Горжусь результатом, хочу ещё","Хорошая победа, спасибо за поддержку","Надо закрепить уровень на следующих турнирах"],["Не хочу останавливаться из-за одного турнира","Пора работать над стабильностью команды","Нужны результаты против сильнейших"],["Want to keep growing and play strong CS","Dream of a stronger Turkish CS scene","Goal: compete with the best on stage"],["Proud of the result, want more","Good win, thanks for the support","Need to prove this level at later events"],["Won't stop because of one tournament","Time to work on team consistency","Need results against the strongest"]],
	"aleksib": ["ANALYTICAL","43446",["Хочу, чтобы решения были осознанными","Работаю над структурой раундов","Нужна дисциплина в командных действиях"],["Рад, что командные решения сработали","Победа — хороший знак для системы","Хочу удержать качество подготовки"],["Надо меньше действовать на автомате","Разберём моменты, где поторопились","Есть над чем работать в структуре игры"],["Want decisions to be deliberate","Working on round structure","Need discipline in team actions"],["Happy the team's decisions worked","Victory is a good sign for our system","Want to maintain preparation quality"],["Need fewer automatic decisions","Review where we rushed","Our game structure needs work"]],
	"twistzz": ["LOYAL","45196",["Хочу отдавать максимум своей роли","Работаю над коммуникацией и ответственностью","Цель — помогать составу становиться сильнее"],["Рад за всех, заслужили этот момент","Хочется продолжать строить командную игру","Спасибо ребятам за эту победу"],["Нужно лучше справляться со своей ответственностью","Хочу помочь команде найти выход","Не бросаем работу после неудачи"],["Want to give everything to my role","Working on communication and responsibility","Goal: help the roster grow stronger"],["Happy for everyone, earned this moment","Want to keep building team play","Thanks to the guys for this win"],["Need to handle my responsibilities better","Want to help the team find a way forward","Not abandoning the work after a setback"]],
	"frozen": ["CALM","45213",["Хочу держать высокий уровень на дистанции","Работаю над стабильностью карты за картой","Важно прибавлять даже после хороших матчей"],["Результат хороший, но работу не заканчиваем","Рад за команду, хочется стабильных побед","Приятно выиграть, качество ещё можно улучшить"],["Нужно прибавлять от карты к карте","Не хочу терять стабильность из-за неудачи","Следующий турнир начнём с новой подготовкой"],["Want to maintain a high level over time","Working on map-to-map consistency","Need to improve even after good games"],["Good result, work isn't over","Happy for the team, want consistent wins","Nice to win, quality can still improve"],["Need to improve map by map","Don't want a setback to ruin consistency","Next tournament starts with fresh preparation"]]
}
# Stable role-specific goals for every other simulated person. No claim
# that they have already trained or performed an unrecorded action.
const ROLE_GOALS := {
	"AWP": ["Хочу лучше читать тайминги с AWP","Want better AWP timing reads"],
	"IGL": ["Хочу улучшить структуру раундов","Want better round structure"],
	"ENTRY": ["Хочу увереннее открывать раунды","Want more confident opening fights"],
	"SUPPORT": ["Хочу лучше помогать тиммейтам в разменах","Want to help teammates with trades"],
	"LURK": ["Хочу точнее чувствовать поздние тайминги","Want better late-round timings"],
	"RIFLER": ["Хочу стабильнее реализовывать контакты","Want more consistent rifle fights"]
}

static func _row(person: Dictionary) -> Array:
	var record := CatalogVoice.profile(person)
	return PROFILES.get(str(record.get("name","")).to_lower(),[])

static func style(person: Dictionary,fallback: String) -> String:
	var row := _row(person)
	return str(row[0]) if not row.is_empty() else CatalogVoice.style(person,fallback)

static func phrase(person: Dictionary,topic: String,seed: int,language: String) -> String:
	var row := _row(person)
	var lang := 0 if language=="ru" else 1
	var catalog := Streamers.lookup_profile(str(person.get("id","")))
	var authored_pack: Variant=catalog.get("media_dialogue",{})
	if authored_pack is Dictionary:
		var authored: Variant=authored_pack.get(topic,{})
		if authored is Dictionary:
			var choices: Variant=authored.get("ru" if lang==0 else "en",[])
			if choices is Array and not choices.is_empty(): return str(choices[posmod(seed,choices.size())])
	if not row.is_empty():
		var group := 2
		if topic=="WIN": group=3
		elif topic=="LOSS": group=4
		var choices: Array=row[group+3*lang]
		return str(choices[posmod(seed,choices.size())])
	# Individual fictional media goals supplement the catalog voice, without
	# overriding its actual event reactions or disclosing an alternate account.
	if not bool(person.get("is_alias",false)) and topic in ["GENERAL","PRO","FREE","DM","AIM","FACEIT"]:
		var media := Personality.media_goal(str(person.get("id","")))
		if media.size()==2 and posmod(seed,3)!=0:
			return ("Цель: " if lang==0 else "Goal: ")+str(media[lang])
	var catalog_phrase := CatalogVoice.phrase(person,topic,seed,language)
	if not catalog_phrase.is_empty(): return catalog_phrase
	if topic not in ["GENERAL","PRO","FREE","DM","AIM","FACEIT"]: return ""
	var role := str(person.get("role",person.get("preferred_role",""))).to_upper()
	if role=="AWPER": role="AWP"
	var goal: Array=ROLE_GOALS.get(role,[])
	if not goal.is_empty() and posmod(seed,3)==0: return str(goal[lang])
	return ""
