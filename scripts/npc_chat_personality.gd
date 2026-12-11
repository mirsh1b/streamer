extends RefCounted

# Fictional game writing, not real quotations or psychological assessments.
# Public interviews inform a small set of curated communication styles.
const Names = preload("res://scripts/npc_nicknames.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const Situations = preload("res://scripts/npc_dialogue_situations.gd")
const Special = preload("res://scripts/special_npc.gd")
const ARCHETYPES := ["CALM","COMPETITIVE","WARM","RESERVED","ANALYTICAL","IMPULSIVE","LOYAL","AMBITIOUS"]
const CURATED := {
	"evilarthas":["RESERVED",36,12,24],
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

static func media_goal(id: String) -> Array:
	var profile := Streamers.lookup_profile(id)
	return profile.get("media_goal",[]) if bool(profile.get("media_pack_v1",false)) else []

static func traits(id: String) -> Dictionary:
	var profile := Streamers.lookup_profile(id)
	if bool(profile.get("media_pack_v1",false)):
		var media: Array=profile["media_traits"]
		return {"style":media[0],"patience":media[1],"sociability":media[2],"ambition":media[3],"curated":true}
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

# Never generate a positive invitation unless the actual party mutation
# has succeeded. These fictional lines describe a recorded game outcome.
static func friend_reply_text(id: String,result: String,serial: int) -> Dictionary:
	var seed := (id+str(serial)+result).hash()
	if result=="FRIEND REQUEST SENT":
		return _pair(_pick(["вижу заявку, отвечу когда смогу","заявка пришла, потом посмотрю","ок, запрос получил, решение позже"],seed),_pick(["Got your request, I'll answer when I can.","Request received; I'll check later.","Okay, I'll decide later."],seed))
	match result:
		"ALREADY FRIENDS": return _pair("мы уже в друзьях)","We are already friends.")
		"REQUEST ALREADY OPEN": return _pair("заявка уже есть, подожди решения","The request is already open; wait for a decision.")
		"REQUEST COOLDOWN": return _pair("давай не повторять заявку так скоро","Let's not repeat the request so soon.")
		"DAILY REQUEST LIMIT": return _pair("у тебя лимит заявок, попробуй в другой день","You have reached the request limit; try another day.")
		"FRIEND LIST FULL": return _pair("список друзей заполнен","The friend list is full.")
		_: return _pair("сейчас добавить в друзья не получится","Can't add a friend right now.")

static func party_reply_text(id: String,result: String,status: String,detail: String,serial: int) -> Dictionary:
	var tone := str(traits(id)["style"])
	var seed := (id+str(serial)+result).hash()
	if original_name(id)=="evilarthas":
		if result=="PARTY INVITATION ACCEPTED": return Special.voice("ACCEPT",seed)
		if result=="PARTY INVITATION DECLINED": return Special.voice("DECLINE",seed)
	var voice: Array = Situations.TONES.get(tone,Situations.TONES["CALM"])
	if result=="PARTY INVITATION ACCEPTED":
		var ru := ["го, залетел в пати","ок, я в лобби, собирай остальных","давай одну, уже в пати","я зашёл, решаем по ролям","го, готов, я в твоём лобби"]
		var en := ["I'm in your party, let's go.","Joined your lobby, get the others.","One game, I'm in.","Joined. Let's sort out roles.","Ready, I'm in your lobby."]
		if original_name(id)=="m0nesy":
			return _pair(_pick(["го бро, я уже в пати)","давай одну, залетел)","окей брат, я в лобби"],seed),_pick(en,seed))
		return _pair(_pick(ru,seed),_pick(en,seed))
	if result=="ALREADY IN PARTY":
		return _pair("я уже в твоей пати","I'm already in your party.")
	if result=="PARTY INVITE COOLDOWN":
		return _pair("я уже ответил, не спамь инвайтами","I've already answered. Don't spam invites.")
	if result=="PARTY ELO GAP TOO LARGE":
		return _pair("не получится, слишком большая разница в эло","Can't queue, our Elo gap is too large.")
	if result=="PARTY FULL":
		return _pair("у тебя уже фулл пати, места нет","Your party is full.")
	if result=="DUPLICATE PLAYER":
		return _pair("этот игрок уже в лобби, второй аккаунт нельзя","That player is already in the lobby; no duplicate accounts.")
	if result=="RELATIONSHIP STRAINED":
		return _pair("не хочу пока играть вместе, сначала нормально пообщаемся","I'd rather not play together yet. Let's sort things out first.")
	if result=="PARTY INVITATION DECLINED":
		var ru := ["не, пока соло","сегодня без пати, сорян","не хочу сейчас вместе катать","пока не готов, может потом","нет, на этот раз пропущу"]
		var en := ["Solo for now.","No party today, sorry.","Not up for playing together now.","Not ready, maybe later.","I'll pass this time."]
		return _pair(str(voice[0])+" "+_pick(ru,seed),str(voice[1])+" "+_pick(en,seed))
	if result in Situations.CONTEXTS:
		var context: Array = Situations.CONTEXTS[result]
		var suffix := " ("+detail+")" if not detail.is_empty() else ""
		if original_name(id)=="deko":
			return _pair(_pick(["да бля, занят щас, ","ёпта, не до каток, ","не могу щас, "],seed)+str(context[0])+suffix,"Not now, "+str(context[1])+suffix)
		return _pair(str(voice[0])+" "+str(context[0])+suffix+". Сейчас не могу в пати.",str(voice[1])+" "+str(context[1])+suffix+". Can't join now.")
	return _pair("сейчас не получится собрать пати","Can't form a party right now.")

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
	# EvilArthas is deliberately laconic. Never promise an invitation, a win,
	# or an online action that the real social/account system has not performed.
	if name=="evilarthas" and status=="ONLINE":
		var response := Special.voice(key,seed,warmth>=65.0)
		if not response.is_empty(): return response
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
	# Personal aspirations only; do not claim a match, invitation or action.
	if key=="GOALS" and status=="ONLINE" and warmth>=30.0:
		var goal := media_goal(id)
		if goal.size()==2:
			return _pair("Моя цель: "+str(goal[0]).to_lower().substr(0,1)+str(goal[0]).substr(1)+".","My goal: "+str(goal[1])+".")
	return Situations.compose(key,status,detail,tone,seed,warmth,friend)
