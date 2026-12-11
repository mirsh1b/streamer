extends RefCounted

# V6 original fictional dialogue. No real quotes or private-person claims.
const Voice = preload("res://scripts/faceit_match_chat_voice.gd")
const Context = preload("res://scripts/faceit_match_chat_context.gd")
const Delivery = preload("res://scripts/faceit_match_chat_delivery.gd")
const Persona = preload("res://scripts/faceit_match_chat_personas.gd")
const AUTHORED := {
  "s1mple": [
    [
      "gl hf, {name}, играем до конца",
      "gl hf {name}, play it out"
    ],
    [
      "не отдаём такие раунды бесплатно, {name}",
      "don't give rounds like that away, {name}"
    ],
    [
      "спс, {name}, главное раунд",
      "ty {name}, the round is what matters"
    ],
    [
      "бывает, {name}, дальше внимательнее",
      "happens {name}, stay sharp next"
    ]
  ],
  "m0nesy": [
    [
      "ку бро, удачи, {name})",
      "hey bro, gl {name} :)"
    ],
    [
      "{name}, давай вместе следующий",
      "{name}, let's play next together"
    ],
    [
      "спасибо, бро, {name})",
      "thanks bro, {name} :)"
    ],
    [
      "всё норм, {name}, погнали дальше",
      "all good {name}, keep going"
    ]
  ],
  "donk": [
    [
      "ку, {name}, погнали",
      "hey {name}, let's go"
    ],
    [
      "некст забираем постараемся, {name}",
      "let's try to take next, {name}"
    ],
    [
      "спс, {name}, ещё работаем",
      "ty {name}, keep working"
    ],
    [
      "забей, {name}, следующий",
      "forget it, {name}, next"
    ]
  ],
  "zywoo": [
    [
      "приятной игры, {name}",
      "have a good game, {name}"
    ],
    [
      "ничего, {name}, играем спокойно",
      "it's fine {name}, keep calm"
    ],
    [
      "спасибо, {name}, приятно",
      "thank you {name}, appreciate it"
    ],
    [
      "без проблем, {name}, бывает",
      "no problem {name}, happens"
    ]
  ],
  "jame": [
    [
      "gl, {name}, хорошей игры",
      "gl {name}, have a good one"
    ],
    [
      "{name}, сперва решим закупку на следующий",
      "{name}, sort out next buy first"
    ],
    [
      "спасибо, {name}",
      "thanks, {name}"
    ],
    [
      "принял, {name}, подстроимся",
      "got it {name}, we'll adapt"
    ]
  ],
  "ropz": [
    [
      "gl hf, {name}",
      "gl hf, {name}"
    ],
    [
      "{name}, по таймингам надо аккуратнее",
      "{name}, watch the timings"
    ],
    [
      "ty, {name}",
      "ty, {name}"
    ],
    [
      "ok, {name}, next",
      "ok, {name}, next"
    ]
  ],
  "niko": [
    [
      "gl, {name}",
      "gl {name}"
    ],
    [
      "{name}, предлагай если видишь вариант",
      "{name}, call it if you see an option"
    ],
    [
      "спс, {name}, продолжаем",
      "ty {name}, keep going"
    ],
    [
      "ничего, {name}, говори что видел",
      "it's fine {name}, call what you saw"
    ]
  ],
  "karrigan": [
    [
      "gl hf, {name}",
      "gl hf {name}"
    ],
    [
      "{name}, какие варианты на следующий?",
      "{name}, any ideas for the next round?"
    ],
    [
      "thanks, {name}",
      "thanks {name}"
    ],
    [
      "всё хорошо, {name}, скажи если надо помочь",
      "all good {name}, say if you need help"
    ]
  ],
  "aleksib": [
    [
      "gl hf, {name}, без суеты",
      "gl hf {name}, no rush"
    ],
    [
      "{name}, спокойно, уточним план",
      "{name}, stay calm, clarify the plan"
    ],
    [
      "спс, {name}, по делу",
      "thanks {name}, good stuff"
    ],
    [
      "принял, {name}, дальше по плану",
      "got it {name}, back to the plan"
    ]
  ],
  "sh1ro": [
    [
      "привет, {name}, гл",
      "hey {name}, gl"
    ],
    [
      "{name}, давай точнее по инфе",
      "{name}, more precise info please"
    ],
    [
      "спасибо, {name}, ценю",
      "thanks {name}, appreciate it"
    ],
    [
      "норм, {name}, разберёмся",
      "all good {name}, we'll figure it out"
    ]
  ],
  "deko": [
    [
      "ку, {name}, го",
      "hey {name}, go"
    ],
    [
      "блин, {name}, ладно, некст",
      "damn {name}, alright, next"
    ],
    [
      "спс, {name}",
      "ty {name}"
    ],
    [
      "да норм, {name}, играем",
      "all good {name}, keep playing"
    ]
  ],
  "strogo": [
    [
      "здорово, {name}, хорошей катки)",
      "hey {name}, have a good one :)"
    ],
    [
      "{name}, не унываем, ещё катка идёт",
      "{name}, don't get down, still playing"
    ],
    [
      "спасиб, {name}, хорош)",
      "thanks {name}, nice :)"
    ],
    [
      "да всё норм, {name}, некст",
      "all good {name}, next"
    ]
  ],
  "buster": [
    [
      "ку, {name}, погнали)",
      "hey {name}, let's go :)"
    ],
    [
      "ладно, {name}, без негатива, играем",
      "alright {name}, no negativity, play on"
    ],
    [
      "ахах, спс, {name}",
      "haha thanks {name}"
    ],
    [
      "да забей, {name}, бывает)",
      "don't worry {name}, happens :)"
    ]
  ],
  "evelone": [
    [
      "здорово, {name}, гл всем",
      "hey {name}, gl everyone"
    ],
    [
      "{name}, давай спокойно ещё раунд",
      "{name}, let's stay calm for another round"
    ],
    [
      "спасибо, {name})",
      "thank you {name} :)"
    ],
    [
      "всё ок, {name}, поехали",
      "all good {name}, let's go"
    ]
  ],
  "shadowkek": [
    [
      "ку, {name}, хорошей",
      "hey {name}, gl"
    ],
    [
      "{name}, нужно понять, где просели",
      "{name}, need to work out where we slipped"
    ],
    [
      "спс, {name}, неплохо вышло",
      "thanks {name}, worked out well"
    ],
    [
      "ок, {name}, дальше исправим",
      "ok {name}, fix it next"
    ]
  ],
  "skywhywalker": [
    [
      "ку, {name}, гл",
      "hey {name}, gl"
    ],
    [
      "{name}, жесть, ладно, играем",
      "{name}, wild, alright, play on"
    ],
    [
      "спс, {name}, ахах",
      "ty {name}, haha"
    ],
    [
      "да бывает, {name}, некст",
      "happens {name}, next"
    ]
  ],
  "aunkere": [
    [
      "ку, {name}, удачной",
      "hey {name}, good luck"
    ],
    [
      "{name}, не сбавляем, отыграем постараемся",
      "{name}, keep it up, let's try to get it back"
    ],
    [
      "спс, {name}, дальше больше",
      "ty {name}, more to come"
    ],
    [
      "норм, {name}, следующий постараемся взять",
      "all good {name}, let's try to take next"
    ]
  ],
  "overdrive": [
    [
      "гл, {name}",
      "gl {name}"
    ],
    [
      "{name}, не только стрельба, по решениям смотри",
      "{name}, look at the decisions, not just aim"
    ],
    [
      "спс, {name}, момент хороший",
      "thanks {name}, good play"
    ],
    [
      "понял, {name}, надо учесть",
      "got it {name}, something to account for"
    ]
  ],
  "recrent": [
    [
      "привет, {name}, удачи",
      "hey {name}, gl"
    ],
    [
      "{name}, спокойно, не форсируем лишнее",
      "{name}, stay calm, don't force it"
    ],
    [
      "спасибо, {name}, ценю",
      "thanks {name}, appreciate it"
    ],
    [
      "всё в порядке, {name}, дальше",
      "all good {name}, next"
    ]
  ],
  "evilarthas": [
    [
      "гл, {name}",
      "gl {name}"
    ],
    [
      "{name}, ладно, следующий",
      "{name}, alright, next"
    ],
    [
      "спс, {name}",
      "ty {name}"
    ],
    [
      "ок, {name}",
      "ok {name}"
    ]
  ],
  "pimp": [
    [
      "gl hf, {name}",
      "gl hf {name}"
    ],
    [
      "{name}, лучше понять ошибку, чем ругаться",
      "{name}, understand the mistake rather than argue"
    ],
    [
      "спасибо, {name}",
      "thanks {name}"
    ],
    [
      "бывает, {name}, давай полезную инфу дальше",
      "happens {name}, keep sharing useful info"
    ]
  ],
  "fl0m": [
    [
      "gl hf, {name}, хорошей игры",
      "gl hf {name}, have a good one"
    ],
    [
      "{name}, давай вместе следующий, без одиночек",
      "{name}, play next together, no solos"
    ],
    [
      "спасибо, {name}, норм связка",
      "thanks {name}, good teamwork"
    ],
    [
      "всё норм, {name}, играем вместе",
      "all good {name}, play together"
    ]
  ],
  "ohnepixel": [
    [
      "gl hf, {name})",
      "gl hf {name} :)"
    ],
    [
      "{name}, ну бывает, ещё играем",
      "{name}, happens, still playing"
    ],
    [
      "ооо, спасибо, {name}",
      "ohh, thanks {name}"
    ],
    [
      "да всё хорошо, {name}",
      "all good {name}"
    ]
  ],
  "anomaly": [
    [
      "привет, {name}, гл всем)",
      "hey {name}, gl all :)"
    ],
    [
      "{name}, ну ладно, ещё есть раунды",
      "{name}, oh well, still got rounds"
    ],
    [
      "ахах, спасибо, {name}",
      "haha thanks {name}"
    ],
    [
      "не парься, {name}",
      "don't worry {name}"
    ]
  ],
  "shroud": [
    [
      "gl, {name}",
      "gl {name}"
    ],
    [
      "{name}, не спешим, играем",
      "{name}, no rush, play on"
    ],
    [
      "ty, {name}",
      "ty {name}"
    ],
    [
      "all good, {name}",
      "all good {name}"
    ]
  ],
  "tarik": [
    [
      "gl hf, {name}, погнали",
      "gl hf {name}, let's go"
    ],
    [
      "{name}, сбросили прошлый, следующий",
      "{name}, reset, next round"
    ],
    [
      "thanks, {name})",
      "thanks {name} :)"
    ],
    [
      "всё норм, {name}, играем дальше",
      "all good {name}, keep playing"
    ]
  ],
  "n0thing": [
    [
      "gl hf, {name}",
      "gl hf {name}"
    ],
    [
      "{name}, сначала разберёмся с инфой на следующий",
      "{name}, sort the info for next round"
    ],
    [
      "спасибо, {name}",
      "thanks {name}"
    ],
    [
      "норм, {name}, скажи что видел",
      "all good {name}, call what you saw"
    ]
  ],
  "lobanjica": [
    [
      "gl, {name}, обычный фейсит)",
      "gl {name}, just FACEIT :)"
    ],
    [
      "{name}, ну что за раунд, некст",
      "{name}, what a round, next"
    ],
    [
      "ахах, спс, {name}",
      "haha ty {name}"
    ],
    [
      "ладно, {name}, играем",
      "alright {name}, play on"
    ]
  ],
  "fallen": [
    [
      "gl hf, {name}",
      "gl hf {name}"
    ],
    [
      "{name}, давайте по одной идее от каждого",
      "{name}, let's get an idea from everyone"
    ],
    [
      "спасибо, {name}",
      "thanks {name}"
    ],
    [
      "не проблема, {name}, вместе исправим",
      "no problem {name}, fix it together"
    ]
  ],
  "apex": [
    [
      "gl, {name}",
      "gl {name}"
    ],
    [
      "{name}, давайте отвечать за свои решения",
      "{name}, let's own our decisions"
    ],
    [
      "спасибо, {name}",
      "thanks {name}"
    ],
    [
      "бывает, {name}, внимание на следующий",
      "happens {name}, focus on next"
    ]
  ]
}
const GREET := [["ку, {name}","hey, {name}"],["gl hf, {name}","gl hf, {name}"],["{name}, удачной катки","good luck, {name}"],["привет, {name})","hi, {name} :)"],["го, {name}, удачи","let's go, {name}, gl"],["салют, {name}","hey there, {name}"],["gl, {name}","gl, {name}"],["хорошей игры, {name}","have a good game, {name}"]]
const RESET := [["{name}, этот раунд отдали","{name}, lost that round"],["{name}, не пошло, некст","{name}, didn't work, next"],["{name}, надо собраться","{name}, regroup"],["обидный раунд, {name}","rough round, {name}"],["{name}, ладно, играем дальше","{name}, alright, keep going"],["{name}, неприятно, но ещё играем","{name}, rough, still playing"],["не наш раунд, {name}","not our round, {name}"],["{name}, этот не получился","{name}, that one didn't work"]]
const PRAISE_REPLY := [["спс, {name}","ty, {name}"],["спасибо, {name}","thanks, {name}"],["ценю, {name}","appreciate it, {name}"],["спасибо, {name})","thanks, {name} :)"],["респект, {name}","respect, {name}"],["спасиб, {name}","cheers, {name}"],["приятно, {name}, спасибо","nice to hear, {name}, thanks"],["ty, {name}","ty, {name}"]]
const APOLOGY := [["бывает, {name}","happens, {name}"],["норм, {name}, некст","all good, {name}, next"],["не парься, {name}","no worries, {name}"],["принял, {name}","got it, {name}"],["всё ок, {name}","all ok, {name}"],["да ладно, {name}, играем","it's fine, {name}, keep playing"],["окей, {name}, дальше","okay, {name}, next"],["без обид, {name}","no hard feelings, {name}"]]
const POSITIVE := ["ACE","CLUTCH","MULTI","EXACT_MULTI","FLASH","TRADE","DEFUSE","AWP_MULTI","HS_MULTI","PLANT","ECO","PISTOL","STREAK","COMEBACK"]
const PRESSURE := ["LOSS","DRY","HALF","MATCH_POINT","CLOSE","OVERTIME","SAVE"]
const TEAM_PROGRESS := ["LOSS","DRY","HALF","MATCH_POINT","COMEBACK","STREAK","ECO","PISTOL","FLASH","TRADE","SAVE"]

static func freeze(account_uid: String,public_id: String,handle: String,persona: Dictionary) -> Dictionary:
	var slot := -1
	if public_id.begins_with("npc_") and public_id.trim_prefix("npc_").is_valid_int():
		var n := int(public_id.trim_prefix("npc_"))
		if n>=0 and n<1000: slot=n
		elif n>=900000 and n<903096: slot=1000+n-900000
	# Odd multiplication permutes 4096 slots. Four lexical axes identify
	# public roster preferences; aliases use account-local hashes instead.
	var fingerprint := posmod(slot*137+87,4096) if slot>=0 else posmod((account_uid+"/speech-v6").hash(),4096)
	var result := {"greet":fingerprint%8,"positive":(fingerprint>>3)%8,"pressure":(fingerprint>>6)%8,"reply":(fingerprint>>9)%8,"tempo":posmod((account_uid+"/tempo-v6").hash(),4),"theme":str(persona.get("theme","COMPOSURE"))}
	var lines: Array=AUTHORED.get(handle,[])
	if not handle.is_empty() and lines.size()==4: result["lines"]=lines.duplicate(true)
	return result

static func _pref(speech: Dictionary,topic: String,is_reply: bool=false) -> int:
	if is_reply: return int(speech.get("reply",0))
	if topic=="HELLO" or topic=="FAN": return int(speech.get("greet",0))
	if topic in POSITIVE: return int(speech.get("positive",0))
	if topic in PRESSURE: return int(speech.get("pressure",0))
	return int(speech.get("reply",0))

static func _choose(bank: Array,index: int,rng: RandomNumberGenerator) -> Array:
	var offset := 0
	var roll := rng.randf()
	if roll>=0.58: offset=1 if roll<0.88 else rng.randi_range(0,bank.size()-1)
	return bank[posmod(index+offset,bank.size())]

static func _format(pair: Array,name: String,facts: Dictionary) -> Dictionary:
	var result := {}
	for i in range(2):
		var line := str(pair[i])
		for key in ["score","previous","kills"]:
			line=line.replace("{"+key+"}",str(facts.get(key,"")))
		result["ru" if i==0 else "en"]=line.replace("{name}",name)
	return result

static func _add(out: Dictionary,pair: Array) -> Dictionary:
	var result := out.duplicate()
	for i in range(2):
		var lang := "ru" if i==0 else "en"
		var body := str(result.get(lang,""))
		var extra := str(pair[i])
		if body.length()+extra.length()>118 or body.to_lower().contains(extra.to_lower()): return out
		result[lang]=body+(" " if body.ends_with(".") or body.ends_with("!") or body.ends_with("?") else ". ")+extra
	return result

static func moment(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,facts: Dictionary,same_party: bool) -> Dictionary:
	var speech: Dictionary=voice.get("speech",{})
	var persona: Dictionary=voice.get("persona",{})
	var index := _pref(speech,topic)
	var lines: Array=speech.get("lines",[])
	var pair: Array=[]
	if topic=="FAN":
		var quiet: bool=str(voice.get("style","")) in ["RESERVED","ANALYTICAL","CALM"] or float(voice.get("sociability",50))<45.0
		pair=_choose(Delivery.FAN_LOW if quiet else Delivery.FAN_HIGH,index,rng)
	elif topic=="HELLO":
		pair=lines[0] if lines.size()==4 and rng.randf()<0.45 else _choose(GREET,index,rng)
	elif topic=="LOSS" and channel=="TEAM":
		pair=lines[1] if lines.size()==4 and rng.randf()<0.48 else _choose(RESET,index,rng)
	elif Context.MOMENTS.has(topic):
		pair=_choose(Context.MOMENTS[topic],index,rng)
	elif Voice.CORE.has(topic):
		pair=_choose(Voice.CORE[topic],index,rng)
	else: return Context.moment(topic,str(voice.get("style","CALM")),name,rng,channel,facts)
	var out := _format(pair,name,facts)
	var brevity := float(persona.get("brevity",50))
	var tempo := int(speech.get("tempo",0))
	if channel=="TEAM" and topic in TEAM_PROGRESS and brevity<78.0 and str(voice.get("style",""))!="RESERVED" and rng.randf()<0.20+0.07*tempo:
		var signature: Variant=persona.get("signature")
		if signature is Array and signature.size()==2 and rng.randf()<0.45:
			out=_add(out,signature)
		else:
			var bank: Array=Persona.TEAM_CLOSERS.get(str(speech.get("theme","COMPOSURE")),Persona.TEAM_CLOSERS["COMPOSURE"])
			out=_add(out,_choose(bank,index,rng))
	return Persona._cadence(out,voice,name,channel,topic,rng,same_party)

static func reply(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool) -> Dictionary:
	var speech: Dictionary=voice.get("speech",{})
	var persona: Dictionary=voice.get("persona",{})
	var index := _pref(speech,topic,true)
	var lines: Array=speech.get("lines",[])
	var pair: Array=[]
	if topic=="PRAISE":
		pair=lines[2] if lines.size()==4 and rng.randf()<0.55 else _choose(PRAISE_REPLY,index,rng)
	elif topic=="APOLOGY":
		pair=lines[3] if lines.size()==4 and rng.randf()<0.55 else _choose(APOLOGY,index,rng)
	elif topic=="HELLO":
		pair=lines[0] if lines.size()==4 and rng.randf()<0.45 else _choose(GREET,int(speech.get("greet",index)),rng)
	elif Context.REPLIES.has(topic):
		pair=_choose(Context.REPLIES[topic],index,rng)
	else: return Context.reply(topic,str(voice.get("style","CALM")),name,rng,channel)
	var out := _format(pair,name,{})
	if same_party and topic in ["THANKS","PRAISE","APOLOGY","HELP"] and float(persona.get("addressing",50))<30.0 and rng.randf()<0.5:
		for lang in ["ru","en"]:
			var line := str(out[lang])
			var ending := ", "+name
			if line.ends_with(ending): out[lang]=line.trim_suffix(ending)
	return Persona._cadence(out,voice,name,channel,topic,rng,same_party)
