extends RefCounted

# Fictional game writing, not real quotations or psychological assessments.
# Public interviews inform a small set of curated communication styles.
const Names = preload("res://scripts/npc_nicknames.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const ARCHETYPES := ["CALM","COMPETITIVE","WARM","RESERVED","ANALYTICAL","IMPULSIVE","LOYAL","AMBITIOUS"]
const CURATED := {
	"deko":["IMPULSIVE",28,55,78],
	"s1mple":["COMPETITIVE",40,55,98],
	"donk":["AMBITIOUS",64,48,98],
	"m0nesy":["WARM",70,73,95],
	"zywoo":["CALM",92,65,91],
	"karrigan":["ANALYTICAL",84,77,93],
	"strogo":["WARM",66,92,76],
	"jame":["ANALYTICAL",91,48,87],
	"niko":["COMPETITIVE",56,64,96],
	"sh1ro":["ANALYTICAL",78,58,92],
	"ropz":["RESERVED",84,50,94],
	"yekindar":["ANALYTICAL",71,73,93]
}
# Additional streamer archetypes are fictional gameplay choices, not
# sourced assertions about the real people or their private conduct.
const STREAMER_TONES := {"m3wsu":"RESERVED","ct0m":"COMPETITIVE","aunkere":"AMBITIOUS","kelien":"CALM","evelone":"WARM","buster":"WARM","shadowkek":"ANALYTICAL","skywhywalker":"IMPULSIVE","overdrive":"ANALYTICAL","recrent":"CALM","sl4m":"ANALYTICAL","pch3lk1n":"WARM","baz":"COMPETITIVE"}
static func original_name(id: String) -> String:
	if not id.begins_with("npc_") or not id.trim_prefix("npc_").is_valid_int():
		return ""
	var entry := Streamers.lookup_profile(id)
	if not entry.is_empty():
		return str(entry["name"]).to_lower()
	var slot := int(id.trim_prefix("npc_"))
	return Names.for_index(slot).to_lower() if slot>=0 and slot<Names.NAMES.size() else ""

static func traits(id: String) -> Dictionary:
	var name := original_name(id)
	var row: Array = CURATED.get(name,[])
	if not row.is_empty():
		return {"style":row[0],"patience":row[1],"sociability":row[2],"ambition":row[3],"curated":true}
	var tone := str(STREAMER_TONES.get(name,ARCHETYPES[posmod((id+":style").hash(),ARCHETYPES.size())]))
	return {"style":tone,"patience":25+posmod((id+":patience").hash(),76),"sociability":25+posmod((id+":social").hash(),76),"ambition":25+posmod((id+":ambition").hash(),76),"curated":false}

static func _has(text: String, words: Array) -> bool:
	for word in words:
		if text.contains(str(word)):
			return true
	return false

static func topic(raw: String) -> String:
	var s := raw.to_lower()
	if _has(s,["извини","сорян","прости","sorry","my bad"]): return "APOLOGY"
	if _has(s,["нахуй","пошел","пошёл","долбо","идиот","fuck you","idiot"]): return "INSULT"
	if _has(s,["катк","пати","фейс","фэйс","faceit","дуо","го играть","го кс","queue","play together","party","stack"]): return "PLAY"
	if _has(s,["турнир","мейджор","major","tournament","буткемп","bootcamp"]): return "EVENT"
	if _has(s,["трен","аим","aim","practice","training","как ап","как улучш","совет","advice"]): return "TRAIN"
	if _has(s,["красав","красава","молодец","легенд","respect","gg","nice game","хорошо сыграл"]): return "PRAISE"
	if _has(s,["команд","team","контракт","roster","трансфер"]): return "TEAM"
	if _has(s,["привет","здар","здаров","салам","hello","hey","hi","ку","как дела"]): return "HELLO"
	return "OTHER"

static func _pair(ru: String,en: String) -> Dictionary:
	return {"ru":ru,"en":en}

static func _pick(options: Array, seed: int) -> String:
	return str(options[posmod(seed,options.size())])

static func reply(id: String, raw: String, status: String, detail: String, bond: Dictionary, authority: float, friend: bool, repeat_count: int, serial: int) -> Dictionary:
	var traits_row := traits(id)
	var tone := str(traits_row["style"])
	var name := original_name(id)
	var key := topic(raw)
	var seed := (id+":"+str(serial)+":"+key).hash()
	var trust := int(bond.get("trust",40))
	var tension := int(bond.get("tension",0))
	var warmth := float(trust)-float(tension)*0.7+authority*0.25+(15.0 if friend else -12.0)
	var terse := tone in ["RESERVED","COMPETITIVE","IMPULSIVE"] or warmth<30.0
	var hard := tone=="IMPULSIVE" and (warmth<48.0 or repeat_count>=2)
	if repeat_count>=3:
		if hard: return _pair("да хватит спамить, ёпта. потом","Stop spamming. Later.")
		return _pair("Я увидел. Не закидывай сообщениями, отвечу позже.","I saw it. Please stop flooding my chat.")
	if key=="INSULT":
		return _pair("нормально общайся, потом поговорим" if terse else "Давай без оскорблений. Так разговор не получится.","Talk normally first." if terse else "No insults, please. We can talk later.")
	if status not in ["ONLINE","PARTY"]:
		var reasons := {"IN TOURNAMENT":["турнир","a tournament"],"PREPARING FOR TOURNAMENT":["подготовка к турниру","tournament prep"],"TEAM MATCH DAY":["командный матч","a team match"],"TEAM PRACTICE":["пракки","team practice"],"TRAINING":["тренировка","practice"],"IN MATCH":["катка","a match"],"STREAMING":["стрим","a stream"],"SLEEPING":["отдыхаю","resting"],"AT SCHOOL":["учёба","school"],"AT WORK":["работа","work"],"RECOVERING":["отдыхаю","recovering"],"ON BREAK":["перерыв","a break"],"DAY OFF":["выходной","my day off"],"FACEIT LIMIT REACHED":["накатался сегодня","done for today"],"WEEKLY FACEIT LIMIT":["лимит на неделю","weekly limit"],"RETIRED":["уже не играю","retired"],"BANNED":["бан на фейсите","FACEIT suspension"]}
		var reason: Array = reasons.get(status,["не у компа","away from my PC"])
		var ru := str(reason[0])
		var en := str(reason[1])
		if not detail.is_empty() and status in ["IN TOURNAMENT","PREPARING FOR TOURNAMENT"]:
			ru += " ("+detail+")"
			en += " ("+detail+")"
		if name=="deko" and hard:
			return _pair(_pick(["да бля, занят щас, "+ru,"ёпта, не до каток, "+ru,"да отстань пока, "+ru,"да пошёл ты нахуй, ёпта, я занят — "+ru] if repeat_count>=2 or tension>=45 else ["да бля, занят щас, "+ru,"ёпта, не до каток, "+ru,"не сейчас, "+ru],seed),_pick(["I'm fucking busy, "+en,"Not now, "+en,"Leave it for later, "+en],seed))
		if tone=="ANALYTICAL":
			if name=="jame": return _pair("сейчас "+ru+". Не вижу смысла отвлекаться, напиши позже","Busy with "+en+". Let’s focus on that first.")
			return _pair(_pick(["Сейчас "+ru+". Сначала закончу, потом обсудим.","У меня "+ru+". Напиши после.","Не могу отвлекаться: "+ru],seed),"Busy with "+en+". Let's discuss it afterwards.")
		if tone=="WARM" or warmth>=65.0:
			return _pair(_pick(["бро, щас "+ru+", давай позже)","сорян, "+ru+", потом спишемся","не могу пока, "+ru+" :)"],seed) if name=="m0nesy" or name=="strogo" else _pick(["Привет! Сейчас "+ru+", напиши чуть позже.","Извини, у меня "+ru+".","Пока занят: "+ru+". Давай потом!"],seed),"Hey! Busy with "+en+", message me later.")
		if name=="donk": return _pair(_pick(["щас "+ru+", потом","не, "+ru,"позже, щас "+ru],seed),"Busy with "+en+", later.")
		if name=="s1mple": return _pair(_pick(["не до фейсита, "+ru,"щас "+ru+", потом напиши","сначала "+ru+", потом остальное"],seed),"Not now, "+en+".")
		if terse: return _pair("не могу щас, "+ru,"Not now, "+en)
		return _pair("Сейчас "+ru+", освобожусь — поговорим.","Busy with "+en+". We can talk when I'm free.")
	match key:
		"APOLOGY":
			return _pair("ладно, забыли" if terse else "Всё нормально, бывает. Главное — нормально общаться дальше.","All good." if terse else "It's fine. Let's move on.")
		"PLAY":
			if warmth<34.0: return _pair("не, пока соло катаю" if terse else "Сегодня лучше сыграю один. Может, в другой раз.","Solo queue for now.")
			if tone=="COMPETITIVE" or tone=="AMBITIOUS": return _pair("можно, только нормально по ролям и без тильта","Maybe. Clear roles and no tilting.")
			return _pair("го, кинь инвайт, если по эло проходим","Sure, send an invite if our Elo fits.")
		"EVENT":
			return _pair("надо готовиться, результат покажет игра" if terse else "Готовимся к следующим играм. Посмотрим, что получится.","Preparing for the next games. We'll see how it goes.")
		"TRAIN":
			if tone in ["ANALYTICAL","AMBITIOUS","COMPETITIVE"]: return _pair("смотри демки, разбирай ошибки и не просто набивай часы","Review demos and mistakes; don't just grind hours.")
			return _pair("потрень стабильность, потом уже смотри на эло","Work on consistency first, then worry about Elo.")
		"PRAISE":
			return _pair(_pick(["спс","спасибо, стараюсь","норм, ещё работать надо"] if terse else ["Спасибо! Приятно слышать.","спс брат)","Спасибо, удачи и тебе."],seed),_pick(["Thanks.","Appreciate it.","Thanks, good luck too."],seed))
		"TEAM":
			return _pair("по составу надо смотреть роли и результаты, не только эло","Roster decisions depend on roles and results, not only Elo.")
		"HELLO":
			if name=="deko": return _pair(_pick(["ку, чё хотел","здаров, чё как","ну привет"],seed),"Hey, what's up?")
			if name=="donk": return _pair("ку, норм","Hey, all good.")
			if name=="m0nesy": return _pair("привет бро) всё норм, ты как?","Hey bro, all good, you?")
			if name=="zywoo": return _pair("Привет! Всё хорошо, спасибо.","Hey! I'm good, thanks.")
			if name=="jame": return _pair("привет. что хотел обсудить?","Hi. What would you like to discuss?")
			if name=="ropz": return _pair("привет, всё нормально","Hi, all good.")
			if name=="sh1ro": return _pair("привет, норм, разбираем игру","Hi, good, reviewing our game.")
			return _pair(_pick(["ку","привет","здаров, чё хотел"] if terse else ["Привет! Как дела?","Йо, как катки?","Здорово, что нового?"],seed),_pick(["Hey.","Hi, how's it going?","Hey, how are the games?"],seed))
		_:
			return _pair(_pick(["чё именно?","не понял, уточни","и что ты предлагаешь?"] if terse else ["Расскажи подробнее, что имеешь в виду?","Хм, уточни, о чём речь.","Понял. А что именно хочешь обсудить?"],seed),_pick(["What exactly?","Can you clarify?","What do you mean?"],seed))
