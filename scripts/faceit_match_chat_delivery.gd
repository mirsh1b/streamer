extends RefCounted

# Interview-inspired fictional dialogue policies. Sources document public
# discussion themes, never private temperament, toxicity or actual match chat.
# The same role/trait policy is available for every generated participant.
const PROFILES := {
  "s1mple": [
    "ACCOUNTABILITY",
    "COMPETITIVE",
    [
      "28907",
      "28912"
    ],
    "Team result and communication as learned skills"
  ],
  "m0nesy": [
    "COORDINATION",
    "WARM",
    [
      "41494",
      "45873"
    ],
    "Mutual understanding, mid-round initiative and fundamentals"
  ],
  "donk": [
    "MOMENTUM",
    "AMBITIOUS",
    [
      "38186"
    ],
    "Competitive motivation and focus on performance"
  ],
  "zywoo": [
    "COMPOSURE",
    "CALM",
    [
      "32656",
      "36284"
    ],
    "Focus on own game; enjoying play despite pressure"
  ],
  "niko": [
    "INITIATIVE",
    "COMPETITIVE",
    [
      "44574"
    ],
    "Shared initiative and communication"
  ],
  "aleksib": [
    "COMPOSURE",
    "ANALYTICAL",
    [
      "24145"
    ],
    "Calm communication"
  ],
  "ropz": [
    "READING",
    "RESERVED",
    [
      "41213"
    ],
    "Reading play and decisions across roles"
  ],
  "sh1ro": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "38092"
    ],
    "Learning from feedback and information"
  ],
  "jame": [
    "DISCIPLINE",
    "ANALYTICAL",
    [
      "43911",
      "40014"
    ],
    "Mistakes, decisions and communication"
  ],
  "apex": [
    "ACCOUNTABILITY",
    "COMPETITIVE",
    [
      "45982"
    ],
    "Review of own calling and improvement"
  ],
  "twistzz": [
    "INITIATIVE",
    "LOYAL",
    [
      "42888"
    ],
    "Shared calling responsibility"
  ],
  "karrigan": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "42271"
    ],
    "Feedback and shared responsibility for comms"
  ],
  "b1t": [
    "COORDINATION",
    "CALM",
    [
      "46197"
    ],
    "Team quality and recovery in difficult matches"
  ],
  "flamez": [
    "SUPPORT",
    "LOYAL",
    [
      "36779",
      "45684"
    ],
    "Role contribution and active communication"
  ],
  "xantares": [
    "MOMENTUM",
    "COMPETITIVE",
    [
      "25767",
      "43094"
    ],
    "Ambition and improvement in close games"
  ],
  "frozen": [
    "ACCOUNTABILITY",
    "CALM",
    [
      "45213"
    ],
    "Improvement even after wins"
  ],
  "device": [
    "ACCOUNTABILITY",
    "CALM",
    [
      "42497"
    ],
    "Review of own round impact"
  ]
}
const THEMES := {
  "ACCOUNTABILITY": {
    "good": [
      [
        "хорошо довели момент",
        null
      ],
      [
        "важно закрепить результат",
        null
      ],
      [
        "вот так надо заканчивать раунд",
        null
      ]
    ],
    "bad": [
      [
        "свою игру тоже надо поправить",
        null
      ],
      [
        "давайте каждый подумает, что улучшить",
        null
      ],
      [
        "разберём свои решения после игры",
        null
      ]
    ]
  },
  "COORDINATION": {
    "good": [
      [
        "вместе проще играть",
        null
      ],
      [
        "хорошо чувствуем друг друга",
        null
      ],
      [
        "такие связки надо сохранять",
        null
      ]
    ],
    "bad": [
      [
        "давайте больше инфы друг другу",
        null
      ],
      [
        "надо понимать, кто что делает",
        null
      ],
      [
        "попробуем сыграть более вместе",
        null
      ]
    ]
  },
  "MOMENTUM": {
    "good": [
      [
        "погнали дальше",
        null
      ],
      [
        "не сбавляем",
        null
      ],
      [
        "ещё раунд заберём постараемся",
        null
      ]
    ],
    "bad": [
      [
        "ещё ничего не закончено",
        null
      ],
      [
        "давайте следующий заберём",
        null
      ],
      [
        "надо собраться и дальше работать",
        null
      ]
    ]
  },
  "COMPOSURE": {
    "good": [
      [
        "спокойно продолжаем",
        null
      ],
      [
        "не торопимся дальше",
        null
      ],
      [
        "играем свою игру",
        null
      ]
    ],
    "bad": [
      [
        "без паники, один раунд за раз",
        null
      ],
      [
        "ничего, продолжаем спокойно",
        null
      ],
      [
        "не надо давить друг на друга",
        null
      ]
    ]
  },
  "INITIATIVE": {
    "good": [
      [
        "хорошо, что не молчим",
        null
      ],
      [
        "так и подсказываем друг другу",
        null
      ],
      [
        "каждый может помочь решить раунд",
        null
      ]
    ],
    "bad": [
      [
        "предлагайте варианты, не молчите",
        null
      ],
      [
        "если видите возможность, говорите",
        null
      ],
      [
        "не ждём, что один всё решит",
        null
      ]
    ]
  },
  "READING": {
    "good": [
      [
        "решения тоже важны",
        null
      ],
      [
        "надо и дальше читать игру",
        null
      ],
      [
        "не только стрельба решает",
        null
      ]
    ],
    "bad": [
      [
        "посмотрим, что можно прочитать иначе",
        null
      ],
      [
        "надо учитывать их ответы",
        null
      ],
      [
        "не повторяем одно решение на автомате",
        null
      ]
    ]
  },
  "FEEDBACK": {
    "good": [
      [
        "отмечаем полезную инфу",
        null
      ],
      [
        "продолжаем подсказывать",
        null
      ],
      [
        "вот так и учимся",
        null
      ]
    ],
    "bad": [
      [
        "давайте конкретно, что не сработало",
        null
      ],
      [
        "говорите, если план не получается",
        null
      ],
      [
        "лучше полезная инфа, чем спор",
        null
      ]
    ]
  },
  "DISCIPLINE": {
    "good": [
      [
        "закупку тоже учитываем",
        null
      ],
      [
        "без лишних рисков",
        null
      ],
      [
        "сохраняем ресурсы",
        null
      ]
    ],
    "bad": [
      [
        "посмотрим общий банк",
        null
      ],
      [
        "не усложняем следующий раунд",
        null
      ],
      [
        "сначала решаем по закупу",
        null
      ]
    ]
  },
  "SUPPORT": {
    "good": [
      [
        "помогаем друг другу",
        null
      ],
      [
        "гранаты и размены важны",
        null
      ],
      [
        "держимся вместе",
        null
      ]
    ],
    "bad": [
      [
        "попробуем лучше поддержать друг друга",
        null
      ],
      [
        "согласуем флешки заранее",
        null
      ],
      [
        "не остаёмся по одному",
        null
      ]
    ]
  },
  "ENTRY": {
    "good": [
      [
        "заходим под размен",
        null
      ],
      [
        "держим темп",
        null
      ],
      [
        "пользуемся моментом",
        null
      ]
    ],
    "bad": [
      [
        "не пикаем по одному",
        null
      ],
      [
        "лучше заходить вместе",
        null
      ],
      [
        "не форсируем лишние дуэли",
        null
      ]
    ]
  }
}
const TOPIC_GOOD := ["ACE","CLUTCH","MULTI","EXACT_MULTI","FLASH","TRADE","DEFUSE","ECO","STREAK","COMEBACK","PISTOL","MATCH_POINT"]
const TOPIC_BAD := ["LOSS","DRY"]
const ROLE_THEMES := {"IGL":"FEEDBACK","SUPPORT":"SUPPORT","ENTRY":"ENTRY","AWP":"DISCIPLINE","LURKER":"READING","LURK":"READING","RIFLER":"COORDINATION"}
const STYLE_THEMES := {"CALM":"COMPOSURE","COMPETITIVE":"ACCOUNTABILITY","WARM":"COORDINATION","RESERVED":"READING","ANALYTICAL":"DISCIPLINE","IMPULSIVE":"MOMENTUM","LOYAL":"SUPPORT","AMBITIOUS":"INITIATIVE"}

# The caller must pass a verified, publicly recognizable handle; private
# aliases receive generic vocabulary, never a recognizable named signature.
static func freeze(voice: Dictionary,account_id: String,public_handle: String) -> Dictionary:
	var row: Array=PROFILES.get(public_handle.to_lower(),[])
	var out := {"theme":str(STYLE_THEMES.get(str(voice.get("style","CALM")),"COMPOSURE")),"rhythm":posmod((account_id+"/chat-rhythm").hash(),4),"brevity":posmod((account_id+"/chat-brevity").hash(),100)}
	if not row.is_empty():
		out["theme"]=row[0]
		out["style"]=row[1]
		out["researched"]=true
	return out

static func _theme(p: Dictionary,voice: Dictionary) -> String:
	var data: Dictionary=voice.get("delivery",{})
	if bool(data.get("researched",false)): return str(data.get("theme","COMPOSURE"))
	var role := str(p.get("role",""))
	if int(data.get("rhythm",0))%2==0 and ROLE_THEMES.has(role): return str(ROLE_THEMES[role])
	return str(data.get("theme","COMPOSURE"))

static func weight(p: Dictionary,voice: Dictionary,topic: String,channel: String,teammate: bool) -> float:
	var theme := _theme(p,voice)
	var role := str(p.get("role",""))
	var weight := 1.0
	if teammate and channel=="TEAM":
		if role=="IGL" and topic in ["HALF","DRY","LOSS","MATCH_POINT","COMEBACK"]: weight*=1.6
		if role=="SUPPORT" and topic in ["FLASH","TRADE"]: weight*=1.5
		if role=="AWP" and topic in ["ECO","SAVE"]: weight*=1.5
		if role=="ENTRY" and topic in ["ACE","EXACT_MULTI","TRADE"]: weight*=1.25
		if theme in ["FEEDBACK","INITIATIVE","ACCOUNTABILITY"] and topic in TOPIC_BAD: weight*=1.35
		if theme=="COMPOSURE" and topic in ["CLOSE","DRY","LOSS"]: weight*=1.25
	if topic=="FAN":
		# Distinguish restrained respect from eager requests without increasing
		# the chance of a professional initiating fan dialogue.
		weight*=0.65 if str(voice.get("style","")) in ["RESERVED","ANALYTICAL"] else 1.0
	return weight

static func decorate(words: Dictionary,p: Dictionary,voice: Dictionary,topic: String,channel: String,rng: RandomNumberGenerator) -> Dictionary:
	var out := words.duplicate()
	var delivery: Dictionary=voice.get("delivery",{})
	# Tactical follow-up is team-only. Never add a forward-looking phrase
	# to the end of a completed match, or a claim about a hidden identity.
	if channel!="TEAM" or (topic not in TOPIC_GOOD and topic not in TOPIC_BAD): return out
	var brevity := int(delivery.get("brevity",50))
	if str(voice.get("style",""))=="RESERVED" or rng.randf()>=lerpf(0.14,0.42,float(brevity)/99.0): return out
	var bank: Dictionary=THEMES.get(_theme(p,voice),THEMES["COMPOSURE"])
	var options: Array=bank["good" if topic in TOPIC_GOOD else "bad"]
	var pair: Array=options[rng.randi_range(0,options.size()-1)]
	for i in range(1):
		var lang := "ru" if i==0 else "en"
		var current := str(out.get(lang,""))
		var extra := str(pair[i])
		if current.length()+extra.length()>145 or current.to_lower().contains(extra.to_lower()): continue
		var separator := " " if current.ends_with(".") or current.ends_with("!") or current.ends_with("?") else ". "
		out[lang]=current+separator+extra
	if out.has("ru"): out["en"]=out["ru"]
	return out

# Fan language reflects fictional individual restraint, not pro status (which
# remains a hard gate in the caller). No friendship is actually created.
const FAN_LOW := [["{name}, респект за игру",null],["{name}, приятно встретить на сервере",null],["gl hf, {name}",null],["{name}, удачной игры",null]]
const FAN_HIGH := [["ебать, {name}, можно после игры в друзья?",null],["{name}, не ожидал тебя встретить, жесть",null],["{name}, легенда, можно потом добавить?",null],["{name}, вот это лобби, ахах",null],["{name}, реально рад, что попались вместе",null],["{name}, можно после катки написать?",null]]
static func fan(name: String,voice: Dictionary,rng: RandomNumberGenerator) -> Dictionary:
	var quiet: bool=str(voice.get("style","")) in ["RESERVED","ANALYTICAL","CALM"] or float(voice.get("sociability",50))<45.0
	var bank: Array=FAN_LOW if quiet else FAN_HIGH
	var pair: Array=bank[rng.randi_range(0,bank.size()-1)]
	var text := str(pair[0]).replace("{name}",name)
	return {"ru":text,"en":text}
