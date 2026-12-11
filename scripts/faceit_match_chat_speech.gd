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
      null
    ],
    [
      "не отдаём такие раунды бесплатно, {name}",
      null
    ],
    [
      "спс, {name}, главное раунд",
      null
    ],
    [
      "бывает, {name}, дальше внимательнее",
      null
    ]
  ],
  "m0nesy": [
    [
      "ку бро, удачи, {name})",
      null
    ],
    [
      "{name}, давай вместе следующий",
      null
    ],
    [
      "спасибо, бро, {name})",
      null
    ],
    [
      "всё норм, {name}, погнали дальше",
      null
    ]
  ],
  "donk": [
    [
      "ку, {name}, погнали",
      null
    ],
    [
      "некст забираем постараемся, {name}",
      null
    ],
    [
      "спс, {name}, ещё работаем",
      null
    ],
    [
      "забей, {name}, следующий",
      null
    ]
  ],
  "zywoo": [
    [
      "приятной игры, {name}",
      null
    ],
    [
      "ничего, {name}, играем спокойно",
      null
    ],
    [
      "спасибо, {name}, приятно",
      null
    ],
    [
      "без проблем, {name}, бывает",
      null
    ]
  ],
  "jame": [
    [
      "gl, {name}, хорошей игры",
      null
    ],
    [
      "{name}, сперва решим закупку на следующий",
      null
    ],
    [
      "спасибо, {name}",
      null
    ],
    [
      "принял, {name}, подстроимся",
      null
    ]
  ],
  "ropz": [
    [
      null,
      "gl hf, {name}"
    ],
    [
      "{name}, по таймингам надо аккуратнее",
      null
    ],
    [
      null,
      "ty, {name}"
    ],
    [
      null,
      "ok, {name}, next"
    ]
  ],
  "niko": [
    [
      "gl, {name}",
      null
    ],
    [
      "{name}, предлагай если видишь вариант",
      null
    ],
    [
      "спс, {name}, продолжаем",
      null
    ],
    [
      "ничего, {name}, говори что видел",
      null
    ]
  ],
  "karrigan": [
    [
      "gl hf, {name}",
      null
    ],
    [
      "{name}, какие варианты на следующий?",
      null
    ],
    [
      "thanks, {name}",
      null
    ],
    [
      "всё хорошо, {name}, скажи если надо помочь",
      null
    ]
  ],
  "aleksib": [
    [
      "gl hf, {name}, без суеты",
      null
    ],
    [
      "{name}, спокойно, уточним план",
      null
    ],
    [
      "спс, {name}, по делу",
      null
    ],
    [
      "принял, {name}, дальше по плану",
      null
    ]
  ],
  "sh1ro": [
    [
      "привет, {name}, гл",
      null
    ],
    [
      "{name}, давай точнее по инфе",
      null
    ],
    [
      "спасибо, {name}, ценю",
      null
    ],
    [
      "норм, {name}, разберёмся",
      null
    ]
  ],
  "deko": [
    [
      "ку, {name}, го",
      null
    ],
    [
      "блин, {name}, ладно, некст",
      null
    ],
    [
      "спс, {name}",
      null
    ],
    [
      "да норм, {name}, играем",
      null
    ]
  ],
  "strogo": [
    [
      "здорово, {name}, хорошей катки)",
      null
    ],
    [
      "{name}, не унываем, ещё катка идёт",
      null
    ],
    [
      "спасиб, {name}, хорош)",
      null
    ],
    [
      "да всё норм, {name}, некст",
      null
    ]
  ],
  "buster": [
    [
      "ку, {name}, погнали)",
      null
    ],
    [
      "ладно, {name}, без негатива, играем",
      null
    ],
    [
      "ахах, спс, {name}",
      null
    ],
    [
      "да забей, {name}, бывает)",
      null
    ]
  ],
  "evelone": [
    [
      "здорово, {name}, гл всем",
      null
    ],
    [
      "{name}, давай спокойно ещё раунд",
      null
    ],
    [
      "спасибо, {name})",
      null
    ],
    [
      "всё ок, {name}, поехали",
      null
    ]
  ],
  "shadowkek": [
    [
      "ку, {name}, хорошей",
      null
    ],
    [
      "{name}, нужно понять, где просели",
      null
    ],
    [
      "спс, {name}, неплохо вышло",
      null
    ],
    [
      "ок, {name}, дальше исправим",
      null
    ]
  ],
  "skywhywalker": [
    [
      "ку, {name}, гл",
      null
    ],
    [
      "{name}, жесть, ладно, играем",
      null
    ],
    [
      "спс, {name}, ахах",
      null
    ],
    [
      "да бывает, {name}, некст",
      null
    ]
  ],
  "aunkere": [
    [
      "ку, {name}, удачной",
      null
    ],
    [
      "{name}, не сбавляем, отыграем постараемся",
      null
    ],
    [
      "спс, {name}, дальше больше",
      null
    ],
    [
      "норм, {name}, следующий постараемся взять",
      null
    ]
  ],
  "overdrive": [
    [
      "гл, {name}",
      null
    ],
    [
      "{name}, не только стрельба, по решениям смотри",
      null
    ],
    [
      "спс, {name}, момент хороший",
      null
    ],
    [
      "понял, {name}, надо учесть",
      null
    ]
  ],
  "recrent": [
    [
      "привет, {name}, удачи",
      null
    ],
    [
      "{name}, спокойно, не форсируем лишнее",
      null
    ],
    [
      "спасибо, {name}, ценю",
      null
    ],
    [
      "всё в порядке, {name}, дальше",
      null
    ]
  ],
  "evilarthas": [
    [
      "гл, {name}",
      null
    ],
    [
      "{name}, ладно, следующий",
      null
    ],
    [
      "спс, {name}",
      null
    ],
    [
      "ок, {name}",
      null
    ]
  ],
  "pimp": [
    [
      "gl hf, {name}",
      null
    ],
    [
      "{name}, лучше понять ошибку, чем ругаться",
      null
    ],
    [
      "спасибо, {name}",
      null
    ],
    [
      "бывает, {name}, давай полезную инфу дальше",
      null
    ]
  ],
  "fl0m": [
    [
      "gl hf, {name}, хорошей игры",
      null
    ],
    [
      "{name}, давай вместе следующий, без одиночек",
      null
    ],
    [
      "спасибо, {name}, норм связка",
      null
    ],
    [
      "всё норм, {name}, играем вместе",
      null
    ]
  ],
  "ohnepixel": [
    [
      "gl hf, {name})",
      null
    ],
    [
      "{name}, ну бывает, ещё играем",
      null
    ],
    [
      "ооо, спасибо, {name}",
      null
    ],
    [
      "да всё хорошо, {name}",
      null
    ]
  ],
  "anomaly": [
    [
      "привет, {name}, гл всем)",
      null
    ],
    [
      "{name}, ну ладно, ещё есть раунды",
      null
    ],
    [
      "ахах, спасибо, {name}",
      null
    ],
    [
      "не парься, {name}",
      null
    ]
  ],
  "shroud": [
    [
      "gl, {name}",
      null
    ],
    [
      "{name}, не спешим, играем",
      null
    ],
    [
      "ty, {name}",
      null
    ],
    [
      "all good, {name}",
      null
    ]
  ],
  "tarik": [
    [
      "gl hf, {name}, погнали",
      null
    ],
    [
      "{name}, сбросили прошлый, следующий",
      null
    ],
    [
      "thanks, {name})",
      null
    ],
    [
      "всё норм, {name}, играем дальше",
      null
    ]
  ],
  "n0thing": [
    [
      "gl hf, {name}",
      null
    ],
    [
      "{name}, сначала разберёмся с инфой на следующий",
      null
    ],
    [
      "спасибо, {name}",
      null
    ],
    [
      "норм, {name}, скажи что видел",
      null
    ]
  ],
  "lobanjica": [
    [
      "gl, {name}, обычный фейсит)",
      null
    ],
    [
      "{name}, ну что за раунд, некст",
      null
    ],
    [
      "ахах, спс, {name}",
      null
    ],
    [
      "ладно, {name}, играем",
      null
    ]
  ],
  "fallen": [
    [
      "gl hf, {name}",
      null
    ],
    [
      "{name}, давайте по одной идее от каждого",
      null
    ],
    [
      "спасибо, {name}",
      null
    ],
    [
      "не проблема, {name}, вместе исправим",
      null
    ]
  ],
  "apex": [
    [
      "gl, {name}",
      null
    ],
    [
      "{name}, давайте отвечать за свои решения",
      null
    ],
    [
      "спасибо, {name}",
      null
    ],
    [
      "бывает, {name}, внимание на следующий",
      null
    ]
  ]
}
const GREET := [["ку, {name}",null],[null,"gl hf, {name}"],["{name}, удачной катки",null],["привет, {name})",null],["го, {name}, удачи",null],["салют, {name}",null],[null,"gl, {name}"],["хорошей игры, {name}",null]]
const RESET := [["{name}, этот раунд отдали",null],["{name}, не пошло, некст",null],["{name}, надо собраться",null],["обидный раунд, {name}",null],["{name}, ладно, играем дальше",null],["{name}, неприятно, но ещё играем",null],["не наш раунд, {name}",null],["{name}, этот не получился",null]]
const PRAISE_REPLY := [["спс, {name}",null],["спасибо, {name}",null],["ценю, {name}",null],["спасибо, {name})",null],["респект, {name}",null],["спасиб, {name}",null],["приятно, {name}, спасибо",null],[null,"ty, {name}"]]
const APOLOGY := [["бывает, {name}",null],["норм, {name}, некст",null],["не парься, {name}",null],["принял, {name}",null],["всё ок, {name}",null],["да ладно, {name}, играем",null],["окей, {name}, дальше",null],["без обид, {name}",null]]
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
	var line := str(pair[0])
	for key in ["score","previous","kills"]:
		line=line.replace("{"+key+"}",str(facts.get(key,"")))
	line=line.replace("{name}",name)
	return {"ru":line,"en":line}

static func _add(out: Dictionary,pair: Array) -> Dictionary:
	var body := str(out.get("ru",""))
	var extra := str(pair[0])
	if body.length()+extra.length()>118 or body.to_lower().contains(extra.to_lower()): return out
	var result := out.duplicate()
	var line := body+(" " if body.ends_with(".") or body.ends_with("!") or body.ends_with("?") else ". ")+extra
	result["ru"]=line
	result["en"]=line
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
	out["en"]=out["ru"]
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
		for lang in ["ru"]:
			var line := str(out[lang])
			var ending := ", "+name
			if line.ends_with(ending): out[lang]=line.trim_suffix(ending)
	return Persona._cadence(out,voice,name,channel,topic,rng,same_party)
