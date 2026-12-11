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
      "{name}, don't be afraid to suggest a play"
    ],
    [
      "{name}, давай подстроимся друг под друга",
      "{name}, let's adapt to each other"
    ],
    [
      "{name}, хорошая командная работа, ценю",
      "{name}, good teamwork, appreciate it"
    ],
    [
      "{name}, отлично сыграно, респект",
      "{name}, well played, respect"
    ]
  ],
  "blamef": [
    "https://www.hltv.org/news/27143",
    "Shared understanding and avoiding recurring communication mistakes",
    [
      "{name}, надо понять, почему опять потеряли раунд",
      "{name}, work out why we lost that round again"
    ],
    [
      "{name}, давай сверим, что каждый понял по коллу",
      "{name}, let's check we're on the same page"
    ],
    [
      "{name}, спасибо, полезный момент",
      "{name}, thanks, useful play"
    ],
    [
      "{name}, сильный раунд, хорошо сыграл",
      "{name}, strong round, well played"
    ]
  ],
  "zweih": [
    "https://www.hltv.org/news/44326",
    "Accountability for poor results and communication interruptions",
    [
      "{name}, без оправданий, следующий сыграем внимательнее",
      "{name}, no excuses, play next more carefully"
    ],
    [
      "{name}, ок, давай просто по делу",
      "{name}, okay, keep it practical"
    ],
    [
      "спс, {name}, ещё не конец",
      "ty {name}, not done yet"
    ],
    [
      "{name}, норм сыграл",
      "{name}, well played"
    ]
  ],
  "freakazoid": [
    "https://www.hltv.org/news/17033",
    "Focus on own initiative and flexible roles",
    [
      "{name}, играем на победу, а не лишь бы не отдать",
      "{name}, play to win, not just avoid losing"
    ],
    [
      "{name}, давай вместе в следующий контакт",
      "{name}, let's take the next fight together"
    ],
    [
      "{name}, спасибо, хорошие командные действия",
      "{name}, thanks, good teamwork"
    ],
    [
      "{name}, nice play, респект",
      "{name}, nice play, respect"
    ]
  ],
  "evelone": [
    "https://cybersport.metaratings.ru/news/evelone-ya-kak-budto-zhivu-streamers-battle-v-cs-626536/",
    "Enjoyment of competitive media events despite criticism",
    [
      "{name}, ну ладно, ещё интересно будет, играем)",
      "{name}, alright, still an interesting game :)"
    ],
    [
      "{name}, да всё норм, давай дальше катать",
      "{name}, all good, let's keep playing"
    ],
    [
      "ооо, спасибо, {name})",
      "ohh, thanks {name} :)"
    ],
    [
      "{name}, хорош, вот это момент)",
      "{name}, nice, what a play :)"
    ]
  ],
  "worldedit": [
    "https://www.hltv.org/news/15720",
    "Working on individual issues during structured practice",
    [
      "{name}, поправим конкретный момент, не всё сразу",
      "{name}, fix that specific play, not everything at once"
    ],
    [
      "{name}, нормально, повторять ошибку не будем постараемся",
      "{name}, all good, let's try not to repeat it"
    ],
    [
      "спасибо, {name}, полезно",
      "thanks {name}, useful"
    ],
    [
      "{name}, хороший раунд",
      "{name}, good round"
    ]
  ],
  "nitr0": [
    "https://www.hltv.org/news/45526",
    "Practical preparation and team chemistry; taking competition match by match",
    [
      "{name}, не думаем слишком далеко, следующий раунд отдельно",
      "{name}, don't think too far ahead, one round at a time"
    ],
    [
      "{name}, всё ок, дальше сыграемся",
      "{name}, all good, keep building coordination"
    ],
    [
      "спасибо, {name}, это помогает команде",
      "thanks {name}, helps the team"
    ],
    [
      "{name}, well played, удачи",
      "{name}, well played, gl"
    ]
  ],
  "vini": [
    "https://www.hltv.org/news/43253",
    "Talking through setbacks and giving teammates room to play",
    [
      "{name}, давайте искать решение, а не виноватого",
      "{name}, look for a solution, not someone to blame"
    ],
    [
      "{name}, бывает, скажи что тебе нужно от нас",
      "{name}, happens, say what you need from us"
    ],
    [
      "спасибо, {name}, вместе лучше получается",
      "thanks {name}, better together"
    ],
    [
      "{name}, хороший момент, респект",
      "{name}, good play, respect"
    ]
  ],
  "tn1r": [
    "https://www.hltv.org/news/44385",
    "Improving consistency and finding room for individual initiative",
    [
      "{name}, попробуем сыграть проще, но не зажиматься",
      "{name}, try to play simpler without holding back"
    ],
    [
      "{name}, не парься, найдём свой вариант",
      "{name}, don't worry, find our approach"
    ],
    [
      "спасибо, {name}, стараемся стабильнее",
      "thanks {name}, trying to be more consistent"
    ],
    [
      "{name}, хорошо сделал",
      "{name}, well played"
    ]
  ],
  "boombl4": [
    "https://www.hltv.org/news/43935",
    "Finding a coherent team game under changing structure",
    [
      "{name}, надо найти общий вариант на следующий",
      "{name}, need a shared plan for next"
    ],
    [
      "{name}, ладно, подстроимся, играем вместе",
      "{name}, alright, adapt, play together"
    ],
    [
      "спс, {name}, хороший командный момент",
      "ty {name}, good team play"
    ],
    [
      "{name}, красивый раунд",
      "{name}, nice round"
    ]
  ],
  "makazze": [
    "https://www.hltv.org/news/45613",
    "Focus on the present event rather than distant pressure",
    [
      "{name}, не думаем о результате заранее, играем сейчас",
      "{name}, don't think about the result yet, play now"
    ],
    [
      "{name}, всё норм, просто следующий",
      "{name}, all good, just next"
    ],
    [
      "спасибо, {name}, дальше работаем",
      "thanks {name}, keep working"
    ],
    [
      "{name}, nice, сильный момент",
      "{name}, nice, strong play"
    ]
  ],
  "hallzerk": [
    "https://www.hltv.org/news/35096",
    "Maintaining useful communication under pressure",
    [
      "{name}, даже под давлением давайте нормально давать инфу",
      "{name}, keep the info clear even under pressure"
    ],
    [
      "{name}, всё хорошо, скажи только что видел",
      "{name}, all good, just call what you saw"
    ],
    [
      "спс, {name}, хорошая связь",
      "ty {name}, good comms"
    ],
    [
      "{name}, хороший момент, nice",
      "{name}, good play, nice"
    ]
  ],
  "grim": [
    "https://www.hltv.org/news/44141",
    "Communication as an important area of team development",
    [
      "{name}, попробуем больше полезной инфы в следующем",
      "{name}, try more useful comms next"
    ],
    [
      "{name}, норм, держим связь дальше",
      "{name}, all good, keep comms up"
    ],
    [
      "спасибо, {name}, полезно сыграли",
      "thanks {name}, good teamwork"
    ],
    [
      "{name}, nice play",
      "{name}, nice play"
    ]
  ],
  "jks": [
    "https://www.hltv.org/news/44739",
    "Improve results despite limited preparation opportunities",
    [
      "{name}, не бросаем работу из-за одного раунда",
      "{name}, don't drop the work over one round"
    ],
    [
      "{name}, ок, спокойно следующий",
      "{name}, okay, steady next"
    ],
    [
      "ty, {name}, хорошо",
      "ty {name}, nice"
    ],
    [
      "{name}, wp",
      "{name}, wp"
    ]
  ]
}
const PARTY_APOLOGY := [["всё норм, {name}, некст","all good {name}, next"],["не парься, {name}, играем дальше","don't worry {name}, play on"],["бывает, {name}, вместе исправим","happens {name}, fix it together"],["окей, {name}, без суеты","okay {name}, no rush"],["да ладно, {name}, не страшно","it's fine {name}, no big deal"],["{name}, приняли, следующий","{name}, got it, next"],["{name}, не зацикливайся","{name}, don't dwell on it"],["всё ок, {name})","all ok {name} :)"]]
const STRANGER_APOLOGY := [["принято, {name}","understood {name}"],["бывает, {name}","happens {name}"],["ок, {name}, дальше","ok {name}, next"],["без проблем, {name}","no problem {name}"],["нормально, {name}","all fine {name}"],["ничего, {name}","no worries {name}"],["понял, {name}","got it {name}"],["всё в порядке, {name}","all good {name}"]]
const OPPONENT_REPLY := [["спасибо, {name}","thanks {name}"],["ty, {name}","ty {name}"],["респект, {name}","respect {name}"],["ценю, {name}","appreciate it {name}"],["спс, {name}","ty {name}"],["спасибо, {name})","thanks {name} :)"],["приятно, {name}","nice to hear {name}"],["thank you, {name}","thank you {name}"]]
const OPPONENT_PRAISE := [["{name}, хороший клатч","{name}, nice clutch"],["{name}, мощный клатч","{name}, huge clutch"],["{name}, красиво вытащил клатч","{name}, clean clutch"],["{name}, клатч зачёт","{name}, solid clutch"],["{name}, респект за клатч","{name}, respect for that clutch"],["{name}, вот это клатч","{name}, what a clutch"],["{name}, хороший клатч, wp","{name}, nice clutch, wp"],["{name}, сильная концовка клатча","{name}, strong clutch finish"]]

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
