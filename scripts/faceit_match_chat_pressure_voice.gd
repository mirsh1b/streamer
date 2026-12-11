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
      "{name}, let's adapt, everyone do their job"
    ],
    [
      "{name}, хороший размен, вот такая помощь нужна",
      "{name}, nice trade, that's useful support"
    ],
    [
      "{name}, давай без лишних слов, если есть инфа — скажи",
      "{name}, keep it brief, call if you have info"
    ],
    [
      "спасибо, {name}, главное чтобы команде помогло",
      "thanks {name}, main thing is helping the team"
    ]
  ],
  "molodoy": [
    "DIRECT",
    "https://www.hltv.org/news/44473",
    "Confidence and playing for the team rather than individual stats",
    [
      "{name}, не теряем уверенность, вместе дальше",
      "{name}, stay confident, play together"
    ],
    [
      "{name}, хорошо, размен важнее личных фрагов",
      "{name}, nice, the trade matters more than personal frags"
    ],
    [
      "{name}, ещё можем всё исправить, играем командой",
      "{name}, we can still fix this, play as a team"
    ],
    [
      "спс, {name}, главное раунд для команды",
      "ty {name}, the round is what matters for the team"
    ]
  ],
  "npl": [
    "DIRECT",
    "https://www.hltv.org/news/40091",
    "Learning from experienced teammates and taking leadership responsibility",
    [
      "{name}, давайте соберём инфу и решим, как сыграть следующий",
      "{name}, gather info and work out next round"
    ],
    [
      "{name}, хороший трейд, запоминаем такие моменты",
      "{name}, nice trade, remember plays like that"
    ],
    [
      "{name}, давайте каждый предложит вариант, если есть",
      "{name}, everyone offer an option if you have one"
    ],
    [
      "спасибо, {name}, давай дальше по игре",
      "thanks {name}, keep playing"
    ]
  ],
  "n0rb3r7": [
    "DIRECT",
    "https://www.hltv.org/news/40969",
    "Avoid predictable team patterns",
    [
      "{name}, не повторяем одно и то же, надо подстроиться",
      "{name}, don't repeat the same pattern, adapt"
    ],
    [
      "{name}, хорошо прочитал момент с разменом",
      "{name}, good read on that trade"
    ],
    [
      "{name}, попробуем сменить подход, не упираться в одно",
      "{name}, try a different approach, don't get stuck on one"
    ],
    [
      "спс, {name}, неплохо вышло",
      "ty {name}, worked out well"
    ]
  ],
  "wicadia": [
    "DIRECT",
    "https://www.hltv.org/news/45539",
    "Practice closing games and improve mid-round communication",
    [
      "{name}, надо чуть лучше доводить моменты до конца",
      "{name}, need to finish our plays a bit better"
    ],
    [
      "{name}, хороший размен, так проще сыграться",
      "{name}, nice trade, that's how we build coordination"
    ],
    [
      "{name}, по ходу раунда давайте понятнее говорить",
      "{name}, let's keep mid-round calls clear"
    ],
    [
      "спасибо, {name}, продолжаем исправлять ошибки",
      "thanks {name}, keep fixing mistakes"
    ]
  ],
  "jerry": [
    "DIRECT",
    "https://www.hltv.org/news/32331",
    "Flexible responses and preparation for things going wrong",
    [
      "{name}, нужен запасной вариант, если план не идёт",
      "{name}, need a backup if the plan fails"
    ],
    [
      "{name}, полезный трейд, дальше подстраиваемся",
      "{name}, useful trade, keep adapting"
    ],
    [
      "{name}, не зацикливаемся на одной схеме, есть другие варианты",
      "{name}, don't get stuck on one setup, there are other options"
    ],
    [
      "спасибо, {name}, по ситуации дальше",
      "thanks {name}, adapt as we go"
    ]
  ],
  "ohnepixel": [
    "DIRECT",
    "https://www.hltv.org/news/40219",
    "Public discussion of supporting players' opportunities",
    [
      "{name}, ещё играем, давайте друг друга поддержим",
      "{name}, still playing, let's back each other"
    ],
    [
      "{name}, ооо, вот это размен, хорош)",
      "{name}, ohh, nice trade :)"
    ],
    [
      "{name}, какой матч, ещё всё впереди",
      "{name}, what a match, still more to come"
    ],
    [
      "спасибо, {name}, приятно слышать)",
      "thanks {name}, nice to hear :)"
    ]
  ],
  "pch3lk1n": [
    "THIRD_PARTY",
    "https://taverna.gg/cs2/articles/ya-ne-pochuvstvoval-molodoy-razgovor-so-stepanom-iz-cs2news/",
    "CS2NEWS describes his morale-support role",
    [
      "{name}, ребята, без паники, давайте спокойно следующий",
      "{name}, guys, no panic, take next calmly"
    ],
    [
      "{name}, красавчик, очень полезный размен",
      "{name}, nice one, really useful trade"
    ],
    [
      "{name}, игра ещё не закончилась, держимся",
      "{name}, game isn't over, stick together"
    ],
    [
      "спасибо, {name}, молодцы, играем дальше",
      "thanks {name}, good job, keep going"
    ]
  ],
  "cs2news": [
    "DIRECT",
    "https://taverna.gg/cs2/articles/ya-ne-pochuvstvoval-molodoy-razgovor-so-stepanom-iz-cs2news/",
    "Distinguishes individual skill from structure and team roles",
    [
      "{name}, соло тут не вывезти, нужна структура",
      "{name}, can't do this solo, need structure"
    ],
    [
      "{name}, отличный размен, вот командная работа",
      "{name}, great trade, that's teamwork"
    ],
    [
      "{name}, давайте использовать сильные стороны каждого",
      "{name}, use everyone's strengths"
    ],
    [
      "спс, {name}, полезно для команды",
      "ty {name}, useful for the team"
    ]
  ],
  "warowl": [
    "DIRECT",
    "https://www.gameskinny.com/culture/youtuber-interview-counter-strike-content-creator-the-warowl/",
    "Educational content and guidance on improving; fictional application to match chat",
    [
      "{name}, хороший момент для урока: не повторяем ошибку",
      "{name}, a learning moment: don't repeat the mistake"
    ],
    [
      "{name}, правильный размен, хорошая привычка",
      "{name}, good trade, that's a useful habit"
    ],
    [
      "{name}, основы сейчас важнее лишней сложности",
      "{name}, fundamentals matter more than extra complexity"
    ],
    [
      "спасибо, {name}, всегда есть куда расти",
      "thanks {name}, always room to improve"
    ]
  ],
  "zorte": [
    "DIRECT",
    "https://www.hltv.org/news/45907",
    "Focus on team performance",
    [
      "{name}, не смотрим только на свои фраги, играем вместе",
      "{name}, don't just look at personal frags, play together"
    ],
    [
      "{name}, хороший размен, вот это командный момент",
      "{name}, nice trade, that's a team play"
    ],
    [
      "{name}, соберёмся и сыграем свою игру",
      "{name}, regroup and play our own game"
    ],
    [
      "спс, {name}, дальше командой",
      "ty {name}, keep it a team effort"
    ]
  ],
  "magnojez": [
    "DIRECT",
    "https://www.hltv.org/news/41719",
    "Progress despite mediocre results",
    [
      "{name}, по одному раунду не судим, исправляем детали",
      "{name}, don't judge by one round, fix the details"
    ],
    [
      "{name}, зачёт за трейд, прогресс в таких моментах",
      "{name}, nice trade, progress in those plays"
    ],
    [
      "{name}, не бросаем то, над чем работаем",
      "{name}, don't abandon what we're working on"
    ],
    [
      "спасибо, {name}, продолжаем работать",
      "thanks {name}, keep working"
    ]
  ],
  "headtr1ck": [
    "DIRECT",
    "https://www.hltv.org/news/44300",
    "Commit to agreed decisions",
    [
      "{name}, если договорились, давайте уже вместе делать",
      "{name}, if we agree, let's actually commit together"
    ],
    [
      "{name}, вовремя разменял, спасибо",
      "{name}, timely trade, thanks"
    ],
    [
      "{name}, давайте выберем один вариант и сыграем",
      "{name}, pick one option and commit to it"
    ],
    [
      "спасибо, {name}, по плану дальше",
      "thanks {name}, stick to the plan"
    ]
  ],
  "nix": [
    "OTHER_GAME",
    "https://esports.ru/dota-2/news/nix-moya-rol-v-kompetitiv-dote-byla-ochen-unikalnoj/",
    "Team-building focus in Dota 2; fictional transfer to CS",
    [
      "{name}, надо понять, как мы взаимодействуем, а не только стрелять",
      "{name}, work out how we play together, not just shoot"
    ],
    [
      "{name}, вот это полезное взаимодействие",
      "{name}, that's useful coordination"
    ],
    [
      "{name}, разберёмся, как сыграть вместе дальше",
      "{name}, work out how to play together next"
    ],
    [
      "спасибо, {name}, главное коллектив",
      "thanks {name}, team comes first"
    ]
  ],
  "sl4m": [
    "DIRECT",
    "https://cybersport.metaratings.ru/news/sl4m-ty-smotrish-igru-parivision-i-utomlyaeshsya-615073/",
    "Public commentary on repetitive game patterns",
    [
      "{name}, слишком однообразно, давайте попробуем другое",
      "{name}, too repetitive, let's try something different"
    ],
    [
      "{name}, вот это своевременный размен",
      "{name}, that's a timely trade"
    ],
    [
      "{name}, по темпу можно что-то поменять",
      "{name}, we could change the pace"
    ],
    [
      "спс, {name}, неплохой момент",
      "ty {name}, decent play"
    ]
  ],
  "mzinho": [
    "DIRECT",
    "https://www.hltv.org/news/44189",
    "Stepping up in decisive matches",
    [
      "{name}, ещё есть шанс сделать полезный раунд",
      "{name}, still a chance to make an impact"
    ],
    [
      "{name}, хороший трейд, важная помощь",
      "{name}, nice trade, important help"
    ],
    [
      "{name}, давайте до конца, каждый может помочь",
      "{name}, play it out, everyone can contribute"
    ],
    [
      "спасибо, {name}, хочется ещё лучше",
      "thanks {name}, want to do even better"
    ]
  ]
}
const RECOVER := [["один раунд за раз","one round at a time"],["не спешим отыгрывать всё сразу","don't rush to win it all back"],["соберёмся на следующий","regroup for the next"],["без споров, по игре","no arguments, focus on the game"],["главное не повторять ошибки","main thing is avoiding repeat mistakes"],["попробуем другой подход","try a different approach"],["по инфе дальше","play off the info"],["ещё есть игра","still a game to play"]]
const LEAD := [["не расслабляемся","stay sharp"],["держим качество","maintain the quality"],["не отдаём лёгкие раунды","don't give away easy rounds"],["следующий отдельно","next round is separate"],["без самоуверенности","no overconfidence"],["сохраняем темп","keep the pace"],["всё ещё играем","still playing"],["дожимаем спокойно","close it calmly"]]
const TENSE := [["без лишнего риска","avoid unnecessary risks"],["точнее по инфе","keep the info precise"],["один момент за раз","one play at a time"],["не спешим","don't rush"],["играем вместе","play together"],["держим связь","keep comms up"],["не теряем фокус","stay focused"],["решаем по ситуации","adapt to the situation"]]
const SAFE_END := [["спасибо за игру","thanks for the game"],["есть что разобрать","something to review"],["до следующей","until next time"],["удачи дальше","gl next"],["сыграли до конца","played it out"],["респект всем","respect to everyone"],["результат есть","result is in"],["gg всем","gg all"]]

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
