extends RefCounted

# Fictional game writing, not real quotations or psychological assessments.
# Public interviews inform a small set of curated communication styles.
const Names = preload("res://scripts/npc_nicknames.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const Situations = preload("res://scripts/npc_dialogue_situations.gd")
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
	return Situations.classify(raw)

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
	# Keep the named fictional personas, but use the topic-aware engine for
	# every ordinary response, including messages sent while busy.
	if name=="deko" and hard and status not in ["ONLINE","PARTY"] and key=="PLAY":
		var context: Array = Situations.CONTEXTS.get(status,Situations.CONTEXTS["OFFLINE"])
		var reason := str(context[0])+(" ("+detail+")" if not detail.is_empty() else "")
		return _pair(_pick(["да бля, занят щас, "+reason,"ёпта, не до каток, "+reason,"да отстань пока, "+reason],seed),"Not now, "+str(context[1])+((" ("+detail+")") if not detail.is_empty() else ""))
	if key=="HELLO" and status=="ONLINE" and warmth>=30.0:
		if name=="m0nesy": return _pair("привет бро) всё норм, ты как?","Hey bro, all good, you?")
		if name=="donk": return _pair("ку, норм, ты как?","Hey, all good, you?")
		if name=="deko": return _pair("ку, чё хотел","Hey, what's up?")
		if name=="zywoo": return _pair("Привет! Всё хорошо, спасибо.","Hey! I'm good, thanks.")
	return Situations.compose(key,status,detail,tone,seed,warmth,friend)
