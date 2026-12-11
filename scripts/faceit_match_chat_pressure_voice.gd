extends RefCounted

# V8 fictional dialogue, informed by public source themes. No private-trait
# claims; OTHER_GAME is an explicitly fictional cross-game adaptation.
const Advanced = preload("res://scripts/faceit_match_chat_public_voices.gd")
const Speech = preload("res://scripts/faceit_match_chat_speech.gd")
const Persona = preload("res://scripts/faceit_match_chat_personas.gd")
const PACKS := {
  "heavygod": [
    "DIRECT",
    "https://www.hltv.org/news/40815",
    "Role flexibility; speak when information is useful",
    [
      "{name}, подстроимся, каждый свою работу делает",
      null
    ],
    [
      "{name}, хороший размен, вот такая помощь нужна",
      null
    ],
    [
      "{name}, давай без лишних слов, если есть инфа — скажи",
      null
    ],
    [
      "спасибо, {name}, главное чтобы команде помогло",
      null
    ]
  ],
  "molodoy": [
    "DIRECT",
    "https://www.hltv.org/news/44473",
    "Confidence and playing for the team rather than individual stats",
    [
      "{name}, не теряем уверенность, вместе дальше",
      null
    ],
    [
      "{name}, хорошо, размен важнее личных фрагов",
      null
    ],
    [
      "{name}, ещё можем всё исправить, играем командой",
      null
    ],
    [
      "спс, {name}, главное раунд для команды",
      null
    ]
  ],
  "npl": [
    "DIRECT",
    "https://www.hltv.org/news/40091",
    "Learning from experienced teammates and taking leadership responsibility",
    [
      "{name}, давайте соберём инфу и решим, как сыграть следующий",
      null
    ],
    [
      "{name}, хороший трейд, запоминаем такие моменты",
      null
    ],
    [
      "{name}, давайте каждый предложит вариант, если есть",
      null
    ],
    [
      "спасибо, {name}, давай дальше по игре",
      null
    ]
  ],
  "n0rb3r7": [
    "DIRECT",
    "https://www.hltv.org/news/40969",
    "Avoid predictable team patterns",
    [
      "{name}, не повторяем одно и то же, надо подстроиться",
      null
    ],
    [
      "{name}, хорошо прочитал момент с разменом",
      null
    ],
    [
      "{name}, попробуем сменить подход, не упираться в одно",
      null
    ],
    [
      "спс, {name}, неплохо вышло",
      null
    ]
  ],
  "wicadia": [
    "DIRECT",
    "https://www.hltv.org/news/45539",
    "Practice closing games and improve mid-round communication",
    [
      "{name}, надо чуть лучше доводить моменты до конца",
      null
    ],
    [
      "{name}, хороший размен, так проще сыграться",
      null
    ],
    [
      "{name}, по ходу раунда давайте понятнее говорить",
      null
    ],
    [
      "спасибо, {name}, продолжаем исправлять ошибки",
      null
    ]
  ],
  "jerry": [
    "DIRECT",
    "https://www.hltv.org/news/32331",
    "Flexible responses and preparation for things going wrong",
    [
      "{name}, нужен запасной вариант, если план не идёт",
      null
    ],
    [
      "{name}, полезный трейд, дальше подстраиваемся",
      null
    ],
    [
      "{name}, не зацикливаемся на одной схеме, есть другие варианты",
      null
    ],
    [
      "спасибо, {name}, по ситуации дальше",
      null
    ]
  ],
  "ohnepixel": [
    "DIRECT",
    "https://www.hltv.org/news/40219",
    "Public discussion of supporting players' opportunities",
    [
      "{name}, ещё играем, давайте друг друга поддержим",
      null
    ],
    [
      "{name}, ооо, вот это размен, хорош)",
      null
    ],
    [
      "{name}, какой матч, ещё всё впереди",
      null
    ],
    [
      "спасибо, {name}, приятно слышать)",
      null
    ]
  ],
  "pch3lk1n": [
    "THIRD_PARTY",
    "https://taverna.gg/cs2/articles/ya-ne-pochuvstvoval-molodoy-razgovor-so-stepanom-iz-cs2news/",
    "CS2NEWS describes his morale-support role",
    [
      "{name}, ребята, без паники, давайте спокойно следующий",
      null
    ],
    [
      "{name}, красавчик, очень полезный размен",
      null
    ],
    [
      "{name}, игра ещё не закончилась, держимся",
      null
    ],
    [
      "спасибо, {name}, молодцы, играем дальше",
      null
    ]
  ],
  "cs2news": [
    "DIRECT",
    "https://taverna.gg/cs2/articles/ya-ne-pochuvstvoval-molodoy-razgovor-so-stepanom-iz-cs2news/",
    "Distinguishes individual skill from structure and team roles",
    [
      "{name}, соло тут не вывезти, нужна структура",
      null
    ],
    [
      "{name}, отличный размен, вот командная работа",
      null
    ],
    [
      "{name}, давайте использовать сильные стороны каждого",
      null
    ],
    [
      "спс, {name}, полезно для команды",
      null
    ]
  ],
  "warowl": [
    "DIRECT",
    "https://www.gameskinny.com/culture/youtuber-interview-counter-strike-content-creator-the-warowl/",
    "Educational content and guidance on improving; fictional application to match chat",
    [
      "{name}, хороший момент для урока: не повторяем ошибку",
      null
    ],
    [
      "{name}, правильный размен, хорошая привычка",
      null
    ],
    [
      "{name}, основы сейчас важнее лишней сложности",
      null
    ],
    [
      "спасибо, {name}, всегда есть куда расти",
      null
    ]
  ],
  "zorte": [
    "DIRECT",
    "https://www.hltv.org/news/45907",
    "Focus on team performance",
    [
      "{name}, не смотрим только на свои фраги, играем вместе",
      null
    ],
    [
      "{name}, хороший размен, вот это командный момент",
      null
    ],
    [
      "{name}, соберёмся и сыграем свою игру",
      null
    ],
    [
      "спс, {name}, дальше командой",
      null
    ]
  ],
  "magnojez": [
    "DIRECT",
    "https://www.hltv.org/news/41719",
    "Progress despite mediocre results",
    [
      "{name}, по одному раунду не судим, исправляем детали",
      null
    ],
    [
      "{name}, зачёт за трейд, прогресс в таких моментах",
      null
    ],
    [
      "{name}, не бросаем то, над чем работаем",
      null
    ],
    [
      "спасибо, {name}, продолжаем работать",
      null
    ]
  ],
  "headtr1ck": [
    "DIRECT",
    "https://www.hltv.org/news/44300",
    "Commit to agreed decisions",
    [
      "{name}, если договорились, давайте уже вместе делать",
      null
    ],
    [
      "{name}, вовремя разменял, спасибо",
      null
    ],
    [
      "{name}, давайте выберем один вариант и сыграем",
      null
    ],
    [
      "спасибо, {name}, по плану дальше",
      null
    ]
  ],
  "nix": [
    "OTHER_GAME",
    "https://esports.ru/dota-2/news/nix-moya-rol-v-kompetitiv-dote-byla-ochen-unikalnoj/",
    "Team-building focus in Dota 2; fictional transfer to CS",
    [
      "{name}, надо понять, как мы взаимодействуем, а не только стрелять",
      null
    ],
    [
      "{name}, вот это полезное взаимодействие",
      null
    ],
    [
      "{name}, разберёмся, как сыграть вместе дальше",
      null
    ],
    [
      "спасибо, {name}, главное коллектив",
      null
    ]
  ],
  "sl4m": [
    "DIRECT",
    "https://cybersport.metaratings.ru/news/sl4m-ty-smotrish-igru-parivision-i-utomlyaeshsya-615073/",
    "Public commentary on repetitive game patterns",
    [
      "{name}, слишком однообразно, давайте попробуем другое",
      null
    ],
    [
      "{name}, вот это своевременный размен",
      null
    ],
    [
      "{name}, по темпу можно что-то поменять",
      null
    ],
    [
      "спс, {name}, неплохой момент",
      null
    ]
  ],
  "mzinho": [
    "DIRECT",
    "https://www.hltv.org/news/44189",
    "Stepping up in decisive matches",
    [
      "{name}, ещё есть шанс сделать полезный раунд",
      null
    ],
    [
      "{name}, хороший трейд, важная помощь",
      null
    ],
    [
      "{name}, давайте до конца, каждый может помочь",
      null
    ],
    [
      "спасибо, {name}, хочется ещё лучше",
      null
    ]
  ]
}
const RECOVER := [["один раунд за раз",null],["не спешим отыгрывать всё сразу",null],["соберёмся на следующий",null],["без споров, по игре",null],["главное не повторять ошибки",null],["попробуем другой подход",null],["по инфе дальше",null],["ещё есть игра",null]]
const LEAD := [["не расслабляемся",null],["держим качество",null],["не отдаём лёгкие раунды",null],["следующий отдельно",null],["без самоуверенности",null],["сохраняем темп",null],["всё ещё играем",null],["дожимаем спокойно",null]]
const TENSE := [["без лишнего риска",null],["точнее по инфе",null],["один момент за раз",null],["не спешим",null],["играем вместе",null],["держим связь",null],["не теряем фокус",null],["решаем по ситуации",null]]
const SAFE_END := [["спасибо за игру",null],["есть что разобрать",null],["до следующей",null],["удачи дальше",null],["сыграли до конца",null],["респект всем",null],["результат есть",null],["gg всем",null]]

static func freeze(account_uid: String,handle: String) -> Dictionary:
	var out := {"pressure":posmod((account_uid+"/v8-pressure").hash(),8),"lead":posmod((account_uid+"/v8-lead").hash(),8),"tight":posmod((account_uid+"/v8-tight").hash(),8),"end":posmod((account_uid+"/v8-end").hash(),8),"sensitivity":posmod((account_uid+"/v8-sensitivity").hash(),101)}
	var row: Array=PACKS.get(handle,[])
	if not handle.is_empty() and row.size()==7:
		out["pack"]=row.slice(3,7).duplicate(true)
	return out

# Match-only state, from completed public rounds. No change to psychology,
# rating, combat, RNG or relationship systems. Speaker's own side only.
static func context(rounds: Array,entry: Dictionary) -> Dictionary:
	var last := str(entry.get("winner",""))
	var streak := 0
	if last in ["YOU","OPPONENT"]:
		for j in range(rounds.size()-1,maxi(-1,rounds.size()-5),-1):
			var round_row: Dictionary=rounds[j]
			if str(round_row.get("winner",""))!=last: break
			streak+=1
	return {"a":int(entry.get("our_score",0)),"b":int(entry.get("enemy_score",0)),"last":last,"streak":streak}

static func _personal(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,replying: bool) -> Dictionary:
	if channel!="TEAM": return {}
	var p: Dictionary=voice.get("pressure_voice",{})
	var pack: Array=p.get("pack",[])
	if pack.size()!=4: return {}
	var index := -1
	if replying:
		if topic=="PRAISE": index=3
	else:
		match topic:
			"LOSS": index=0
			"TRADE": index=1
			"DRY": index=2
	if index<0 or rng.randf()>=0.48: return {}
	return Persona._cadence(Speech._format(pack[index],name,{}),voice,name,channel,topic,rng,false)

static func moment(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,facts: Dictionary,same_party: bool,side: int,match_context: Dictionary) -> Dictionary:
	var words: Dictionary
	if topic=="DRY":
		# Preserve the actual three-round fact, then optionally append the
		# individual reaction as a complete paired clause.
		words=Advanced.moment(voice,topic,channel,name,rng,facts,same_party)
		var personal := _personal(voice,topic,channel,name,rng,false)
		if not personal.is_empty():
			var pair: Array=[str(personal["ru"]),str(personal["en"])]
			words=Speech._add(words,pair)
	else:
		words=_personal(voice,topic,channel,name,rng,false)
		if words.is_empty(): words=Advanced.moment(voice,topic,channel,name,rng,facts,same_party)
	var p: Dictionary=voice.get("pressure_voice",{})
	var personality: Dictionary=voice.get("persona",{})
	if p.is_empty() or channel!="TEAM" or match_context.is_empty(): return words
	if topic in ["FINISH_WIN","FINISH_LOSS"]:
		if rng.randf()<0.18: return Speech._add(words,Speech._choose(SAFE_END,int(p.get("end",0)),rng))
		return words
	# Only non-highlight ongoing team events may acquire a mood suffix.
	if topic not in ["LOSS","DRY","STREAK","MATCH_POINT","HALF","COMEBACK"]: return words
	# A final-round highlight is never routed here; score changes are observed,
	# not used to invent a new match event.
	var own := int(match_context.get("a",0)) if side==0 else int(match_context.get("b",0))
	var other := int(match_context.get("b",0)) if side==0 else int(match_context.get("a",0))
	var streak := int(match_context.get("streak",0))
	var own_win := str(match_context.get("last",""))==("YOU" if side==0 else "OPPONENT")
	var bank: Array=[]
	var index := 0
	if topic in ["LOSS","DRY"] and not own_win and (streak>=3 or other-own>=4):
		bank=RECOVER
		index=int(p.get("pressure",0))
	elif topic=="STREAK" and own_win and own-other>=3:
		bank=LEAD
		index=int(p.get("lead",0))
	elif topic in ["MATCH_POINT","COMEBACK","HALF"] and own+other>=10 and absi(own-other)<=2:
		bank=TENSE
		index=int(p.get("tight",0))
	if bank.is_empty(): return words
	var chance := lerpf(0.10,0.40,float(p.get("sensitivity",50))/100.0)
	if float(personality.get("brevity",50))>75.0: chance*=0.35
	if rng.randf()>=chance: return words
	return Speech._add(words,Speech._choose(bank,index,rng))

static func reply(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool) -> Dictionary:
	var words := _personal(voice,topic,channel,name,rng,true)
	return words if not words.is_empty() else Advanced.reply(voice,topic,channel,name,rng,same_party)
