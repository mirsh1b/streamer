extends RefCounted

# V9: social-context variation. All authored dialogue is fictional.
# Public source themes inspire the wording, never a private personality claim.
const Pressure = preload("res://scripts/faceit_match_chat_pressure_voice.gd")
const Speech = preload("res://scripts/faceit_match_chat_speech.gd")
const Persona = preload("res://scripts/faceit_match_chat_personas.gd")
const PACKS := {
  "taz": [
    "https://www.hltv.org/news/43740",
    "Initiative and mutual understanding across different styles",
    [
      "{name}, не бойся предложить свой вариант",
      null
    ],
    [
      "{name}, давай подстроимся друг под друга",
      null
    ],
    [
      "{name}, хорошая командная работа, ценю",
      null
    ],
    [
      "{name}, отлично сыграно, респект",
      null
    ]
  ],
  "blamef": [
    "https://www.hltv.org/news/27143",
    "Shared understanding and avoiding recurring communication mistakes",
    [
      "{name}, надо понять, почему опять потеряли раунд",
      null
    ],
    [
      "{name}, давай сверим, что каждый понял по коллу",
      null
    ],
    [
      "{name}, спасибо, полезный момент",
      null
    ],
    [
      "{name}, сильный раунд, хорошо сыграл",
      null
    ]
  ],
  "zweih": [
    "https://www.hltv.org/news/44326",
    "Accountability for poor results and communication interruptions",
    [
      "{name}, без оправданий, следующий сыграем внимательнее",
      null
    ],
    [
      "{name}, ок, давай просто по делу",
      null
    ],
    [
      "спс, {name}, ещё не конец",
      null
    ],
    [
      "{name}, норм сыграл",
      null
    ]
  ],
  "freakazoid": [
    "https://www.hltv.org/news/17033",
    "Focus on own initiative and flexible roles",
    [
      "{name}, играем на победу, а не лишь бы не отдать",
      null
    ],
    [
      "{name}, давай вместе в следующий контакт",
      null
    ],
    [
      "{name}, спасибо, хорошие командные действия",
      null
    ],
    [
      "{name}, nice play, респект",
      null
    ]
  ],
  "evelone": [
    "https://cybersport.metaratings.ru/news/evelone-ya-kak-budto-zhivu-streamers-battle-v-cs-626536/",
    "Enjoyment of competitive media events despite criticism",
    [
      "{name}, ну ладно, ещё интересно будет, играем)",
      null
    ],
    [
      "{name}, да всё норм, давай дальше катать",
      null
    ],
    [
      "ооо, спасибо, {name})",
      null
    ],
    [
      "{name}, хорош, вот это момент)",
      null
    ]
  ],
  "worldedit": [
    "https://www.hltv.org/news/15720",
    "Working on individual issues during structured practice",
    [
      "{name}, поправим конкретный момент, не всё сразу",
      null
    ],
    [
      "{name}, нормально, повторять ошибку не будем постараемся",
      null
    ],
    [
      "спасибо, {name}, полезно",
      null
    ],
    [
      "{name}, хороший раунд",
      null
    ]
  ],
  "nitr0": [
    "https://www.hltv.org/news/45526",
    "Practical preparation and team chemistry; taking competition match by match",
    [
      "{name}, не думаем слишком далеко, следующий раунд отдельно",
      null
    ],
    [
      "{name}, всё ок, дальше сыграемся",
      null
    ],
    [
      "спасибо, {name}, это помогает команде",
      null
    ],
    [
      "{name}, well played, удачи",
      null
    ]
  ],
  "vini": [
    "https://www.hltv.org/news/43253",
    "Talking through setbacks and giving teammates room to play",
    [
      "{name}, давайте искать решение, а не виноватого",
      null
    ],
    [
      "{name}, бывает, скажи что тебе нужно от нас",
      null
    ],
    [
      "спасибо, {name}, вместе лучше получается",
      null
    ],
    [
      "{name}, хороший момент, респект",
      null
    ]
  ],
  "tn1r": [
    "https://www.hltv.org/news/44385",
    "Improving consistency and finding room for individual initiative",
    [
      "{name}, попробуем сыграть проще, но не зажиматься",
      null
    ],
    [
      "{name}, не парься, найдём свой вариант",
      null
    ],
    [
      "спасибо, {name}, стараемся стабильнее",
      null
    ],
    [
      "{name}, хорошо сделал",
      null
    ]
  ],
  "boombl4": [
    "https://www.hltv.org/news/43935",
    "Finding a coherent team game under changing structure",
    [
      "{name}, надо найти общий вариант на следующий",
      null
    ],
    [
      "{name}, ладно, подстроимся, играем вместе",
      null
    ],
    [
      "спс, {name}, хороший командный момент",
      null
    ],
    [
      "{name}, красивый раунд",
      null
    ]
  ],
  "makazze": [
    "https://www.hltv.org/news/45613",
    "Focus on the present event rather than distant pressure",
    [
      "{name}, не думаем о результате заранее, играем сейчас",
      null
    ],
    [
      "{name}, всё норм, просто следующий",
      null
    ],
    [
      "спасибо, {name}, дальше работаем",
      null
    ],
    [
      "{name}, nice, сильный момент",
      null
    ]
  ],
  "hallzerk": [
    "https://www.hltv.org/news/35096",
    "Maintaining useful communication under pressure",
    [
      "{name}, даже под давлением давайте нормально давать инфу",
      null
    ],
    [
      "{name}, всё хорошо, скажи только что видел",
      null
    ],
    [
      "спс, {name}, хорошая связь",
      null
    ],
    [
      "{name}, хороший момент, nice",
      null
    ]
  ],
  "grim": [
    "https://www.hltv.org/news/44141",
    "Communication as an important area of team development",
    [
      "{name}, попробуем больше полезной инфы в следующем",
      null
    ],
    [
      "{name}, норм, держим связь дальше",
      null
    ],
    [
      "спасибо, {name}, полезно сыграли",
      null
    ],
    [
      null,
      "{name}, nice play"
    ]
  ],
  "jks": [
    "https://www.hltv.org/news/44739",
    "Improve results despite limited preparation opportunities",
    [
      "{name}, не бросаем работу из-за одного раунда",
      null
    ],
    [
      "{name}, ок, спокойно следующий",
      null
    ],
    [
      "ty, {name}, хорошо",
      null
    ],
    [
      null,
      "{name}, wp"
    ]
  ]
}
const PARTY_APOLOGY := [["всё норм, {name}, некст",null],["не парься, {name}, играем дальше",null],["бывает, {name}, вместе исправим",null],["окей, {name}, без суеты",null],["да ладно, {name}, не страшно",null],["{name}, приняли, следующий",null],["{name}, не зацикливайся",null],["всё ок, {name})",null]]
const STRANGER_APOLOGY := [["принято, {name}",null],["бывает, {name}",null],["ок, {name}, дальше",null],["без проблем, {name}",null],["нормально, {name}",null],["ничего, {name}",null],["понял, {name}",null],["всё в порядке, {name}",null]]
const OPPONENT_REPLY := [["спасибо, {name}",null],["ty, {name}",null],["респект, {name}",null],["ценю, {name}",null],["спс, {name}",null],["спасибо, {name})",null],["приятно, {name}",null],["thank you, {name}",null]]
const OPPONENT_PRAISE := [["{name}, хороший клатч",null],["{name}, мощный клатч",null],["{name}, красиво вытащил клатч",null],["{name}, клатч зачёт",null],["{name}, респект за клатч",null],["{name}, вот это клатч",null],["{name}, хороший клатч, wp",null],["{name}, сильная концовка клатча",null]]

static func freeze(account_uid: String,handle: String) -> Dictionary:
	var out := {"party":posmod((account_uid+"/v9-party").hash(),8),"stranger":posmod((account_uid+"/v9-stranger").hash(),8),"opponent":posmod((account_uid+"/v9-opponent").hash(),8),"openness":posmod((account_uid+"/v9-openness").hash(),101)}
	var row: Array=PACKS.get(handle,[])
	if not handle.is_empty() and row.size()==6:
		out["pack"]=row.slice(2,6).duplicate(true)
	return out

static func weight(voice: Dictionary,topic: String,same_side: bool,same_party: bool) -> float:
	var p: Dictionary=voice.get("social_voice",{})
	if p.is_empty() or topic=="FAN": return 1.0
	var openness := float(p.get("openness",50))/100.0
	if not same_side: return lerpf(0.65,1.10,openness)
	if same_party: return lerpf(1.05,1.25,1.0-openness)
	return lerpf(0.90,1.10,openness)

static func moment(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,facts: Dictionary,same_party: bool,same_side: bool,side: int,match_context: Dictionary) -> Dictionary:
	var p: Dictionary=voice.get("social_voice",{})
	var pack: Array=p.get("pack",[])
	var pair: Array=[]
	if topic=="LOSS" and channel=="TEAM" and same_side and pack.size()==4 and rng.randf()<0.42:
		pair=pack[0]
	elif topic=="CLUTCH" and channel=="ALL" and not same_side and rng.randf()<0.40:
		# Keep the actual event explicitly in the line.
		pair=Speech._choose(OPPONENT_PRAISE,int(p.get("opponent",0)),rng)
	if not pair.is_empty():
		var words := Speech._format(pair,name,facts)
		if topic=="CLUTCH" and pack.size()==4 and rng.randf()<0.35:
			var extra := Speech._format(pack[3],name,{})
			words=Speech._add(words,[extra["ru"],extra["en"]])
		return Persona._cadence(words,voice,name,channel,topic,rng,same_party)
	return Pressure.moment(voice,topic,channel,name,rng,facts,same_party,side,match_context)

static func reply(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool,same_side: bool) -> Dictionary:
	var p: Dictionary=voice.get("social_voice",{})
	var pack: Array=p.get("pack",[])
	var pair: Array=[]
	if topic=="APOLOGY" and same_side:
		if pack.size()==4 and same_party and channel=="TEAM" and rng.randf()<0.48: pair=pack[1]
		elif rng.randf()<0.60:
			var bank: Array=PARTY_APOLOGY if same_party else STRANGER_APOLOGY
			pair=Speech._choose(bank,int(p.get("party" if same_party else "stranger",0)),rng)
	elif topic=="PRAISE":
		if pack.size()==4 and same_side and channel=="TEAM" and rng.randf()<0.48: pair=pack[2]
		elif not same_side and channel=="ALL" and rng.randf()<0.65:
			# This is an acknowledgement, not an assertion that the opponent
			# did something specific or a claim that the two are friends.
			pair=Speech._choose(OPPONENT_REPLY,int(p.get("opponent",0)),rng)
	elif topic=="FAN" and not same_side and channel=="ALL" and rng.randf()<0.50:
		pair=Speech._choose(OPPONENT_REPLY,int(p.get("opponent",0)),rng)
	if not pair.is_empty(): return Persona._cadence(Speech._format(pair,name,{}),voice,name,channel,topic,rng,same_party)
	return Pressure.reply(voice,topic,channel,name,rng,same_party)
