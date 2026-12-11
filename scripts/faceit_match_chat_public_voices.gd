extends RefCounted

# Public interview themes and original fictional match dialogue. No real quotes.
# TRANSCRIPT means a text excerpt, not audiovisual review. THIRD_PARTY is
# someone else's description, not a first-person behavioral finding.
const Speech = preload("res://scripts/faceit_match_chat_speech.gd")
const Persona = preload("res://scripts/faceit_match_chat_personas.gd")
const PACKS := {
  "m3wsu": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/ya-prosto-ne-fokusiruyus-na-plokhikh-momentax-ili-oshibkax-m3wsu-ob-uchastii-na-turnirax/",
    "Own task and reset after mistakes",
    [
      "{name}, этот раунд уже ушёл, занимаемся своей игрой",
      null
    ],
    [
      "{name}, флешка в тему, спасибо",
      null
    ],
    [
      "{name}, плотный счёт, надо свою работу делать",
      null
    ],
    [
      "ничего, {name}, просто следующий",
      null
    ]
  ],
  "kelien": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/s1mple-vdohnovlyal-i-motiviroval-menya-razvitsya-v-cs-eksklyuzivnoe-intervyu-s-kelien/",
    "Persistence and composure",
    [
      "{name}, спокойно, ещё есть возможность исправить",
      null
    ],
    [
      "{name}, по флешке отлично, держим связь",
      null
    ],
    [
      "{name}, при таком счёте рано делать выводы",
      null
    ],
    [
      "не переживай, {name}, дальше работаем",
      null
    ]
  ],
  "tried": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/tried-o-tom-kak-podnyat-elo-igrat-v-pachke-i-ne-sgorat-na-timmejtov/",
    "Stack coordination and avoiding tilt",
    [
      "{name}, без тильта, попробуем сыграть вместе",
      null
    ],
    [
      "{name}, хорошая флеш, вот так в пачке проще",
      null
    ],
    [
      "{name}, жёсткая катка получается",
      null
    ],
    [
      "забей, {name}, не горим друг на друга",
      null
    ]
  ],
  "baz": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/eksklyuzivnoe-intervyu-s-baz-pro-cs2/",
    "Quick sound decisions and adapting to teammates",
    [
      "{name}, лучше решать момент быстрее, но не наугад",
      null
    ],
    [
      "{name}, хорошо с гранатой, вот это полезная инфа",
      null
    ],
    [
      "{name}, тут решения будут важнее красивых цифр",
      null
    ],
    [
      "понял, {name}, подстроимся дальше",
      null
    ]
  ],
  "shoke": [
    "DIRECT",
    "https://www.offstage.gg/cs2/news/shoke-on-the-loss-at-the-betboom-streamers-battle-in-cs2-i-feel-most-sorry-for-the-team",
    "Team effort and confidence in collective calls",
    [
      "{name}, обидно за раунд, но давайте не бросать друг друга",
      null
    ],
    [
      "{name}, спасибо за флеш, командная работа",
      null
    ],
    [
      "{name}, вот это борьба, ещё не конец",
      null
    ],
    [
      "всё хорошо, {name}, никто один не отвечает за весь счёт",
      null
    ]
  ],
  "strogo": [
    "THIRD_PARTY",
    "https://esports.ru/counter-strike-2/news/kensi-o-pererabotke-perezaryadki-v-cs2-vyglyadit-horosho-mne-nravitsya-prosto-privyknut-nuzhno/",
    "KENSI describes atmosphere and utility knowledge; stream transcript is multi-speaker",
    [
      "{name}, пацаны, не киснем, ещё игра идёт",
      null
    ],
    [
      "{name}, ооо, вот это флешка, хорош)",
      null
    ],
    [
      "{name}, вот это заруба, ахах",
      null
    ],
    [
      "да всё норм, {name}, давай дальше)",
      null
    ]
  ],
  "ct0m": [
    "DIRECT",
    "https://cybersport.metaratings.ru/news/ctom-sobral-komandu-mechty-v-shou-khazyaeva-na-kolyosakh-594389/",
    "Video interview excerpt discusses distinct roles in a lineup",
    [
      "{name}, давайте по ролям нормально сыграем некст",
      null
    ],
    [
      "{name}, флеш хорошая, вот такой саппорт нужен",
      null
    ],
    [
      "{name}, плотная игра, всё решат моменты",
      null
    ],
    [
      "норм, {name}, давай по делу дальше",
      null
    ]
  ],
  "buster": [
    "DIRECT",
    "https://kz.kursiv.media/2025-05-21/mtww-buster/",
    "Public discussion of team roles, positive relationships and supporting a roster",
    [
      "{name}, давайте каждый свою роль отыграет, без ругани",
      null
    ],
    [
      "{name}, за саппорт отдельный респект)",
      null
    ],
    [
      "{name}, вот за такие катки и люблю CS",
      null
    ],
    [
      "да забей, {name}, нормально же общаемся",
      null
    ]
  ],
  "recrent": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/eksklyuzivnoe-intervyu-s-recrent-cs2-deadlock/",
    "Team chemistry and ranked competition",
    [
      "{name}, попробуем сыграть чуть синхроннее в следующем",
      null
    ],
    [
      "{name}, хорошая поддержка, спасибо",
      null
    ],
    [
      "{name}, ровная катка, интересно получается",
      null
    ],
    [
      "без проблем, {name}, держим концентрацию",
      null
    ]
  ],
  "shadowkek": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/intervyu-s-shadowkek-o-karere-strimera-i-serverah-v-cs/",
    "Collaboration in public discussion of CS community projects; game application is fictional",
    [
      "{name}, одним тут не решить, надо вместе",
      null
    ],
    [
      "{name}, полезная флеш, хорошая связка",
      null
    ],
    [
      "{name}, ещё всё открыто, норм катка",
      null
    ],
    [
      "окей, {name}, вместе поправим",
      null
    ]
  ],
  "launders": [
    "DIRECT",
    "https://blast.tv/article/launders-interview-blast-premier",
    "Fundamentals, roster roles and game structure in caster interview",
    [
      "{name}, лучше вернуться к основам, чем усложнять",
      null
    ],
    [
      "{name}, флешка дала хороший шанс, полезная работа",
      null
    ],
    [
      "{name}, интересная карта, такой счёт проверяет решения",
      null
    ],
    [
      "принял, {name}, разберёмся без лишних выводов",
      null
    ]
  ],
  "summit1g": [
    "TRANSCRIPT",
    "https://www.twitchtranscripts.com/channel/summit1g/2776830247",
    "12:44:10–12:44:36 discussion of competitive games and matched opponents; auto transcript",
    [
      "{name}, блин, ну ладно, ещё играем",
      null
    ],
    [
      "{name}, хорошая флеш, вот это помогает",
      null
    ],
    [
      "{name}, вот это нормальная конкурентная игра",
      null
    ],
    [
      "всё ок, {name}, просто играем дальше",
      null
    ]
  ],
  "sdy": [
    "DIRECT",
    "https://www.hltv.org/news/36731/sdy-now-we-have-more-structure-i-can-rely-on-people-not-dying-when-they-dont-need-to",
    "Structure and adapting to individual strengths",
    [
      "{name}, не надо ломать структуру из-за одного раунда",
      null
    ],
    [
      "{name}, хорошая флеш, так можно строить взаимодействие",
      null
    ],
    [
      "{name}, близкий счёт, любая мелочь влияет",
      null
    ],
    [
      "принял, {name}, будем учитывать",
      null
    ]
  ],
  "fame": [
    "DIRECT",
    "https://www.hltv.org/news/46186/fame-with-nafany-and-groove-they-give-you-space-so-you-can-come-to-them-and-bring-your-ideas",
    "Discuss mistakes and maintain focus",
    [
      "{name}, давайте без простых ошибок дальше, соберёмся",
      null
    ],
    [
      "{name}, хорошая флеш, полезно для команды",
      null
    ],
    [
      "{name}, всё ещё близко, напряжённая игра",
      null
    ],
    [
      "норм, {name}, разберём и дальше играем",
      null
    ]
  ],
  "fl1t": [
    "DIRECT",
    "https://www.hltv.org/news/45463/fl1t-on-jame-his-ideas-are-even-stronger-and-more-thought-out-than-they-used-to-be",
    "Help teammates with mid and late-round decisions",
    [
      "{name}, давайте подсказывать друг другу по ходу раунда",
      null
    ],
    [
      "{name}, спасибо за помощь флешкой",
      null
    ],
    [
      "{name}, близко, интересная концовка может быть",
      null
    ],
    [
      "бывает, {name}, говори если нужна помощь",
      null
    ]
  ],
  "krimbo": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/46193/xizt-on-krimbo-hes-been-a-leader-for-us-since-day-one",
    "Xizt describes frank feedback and leadership",
    [
      "{name}, давайте прямо скажем, что надо изменить",
      null
    ],
    [
      "{name}, полезная флешка, держим такую связь",
      null
    ],
    [
      "{name}, ещё ни одна сторона не закрыла игру",
      null
    ],
    [
      "принял, {name}, главное конкретно дальше",
      null
    ]
  ],
  "xyp9x": [
    "DIRECT",
    "https://www.hltv.org/news/42589/xyp9x-interview-evolving-at-mouz-working-with-sycrone-and-showing-its-okay-to-be-nervous",
    "Avoid overwhelming teammates; recognize pressure",
    [
      "{name}, не наваливаем всё сразу, один раунд за раз",
      null
    ],
    [
      "{name}, спасибо, полезная помощь",
      null
    ],
    [
      "{name}, плотный матч, не нужно лишнего давления",
      null
    ],
    [
      "ничего страшного, {name}, спокойно дальше",
      null
    ]
  ],
  "techno": [
    "DIRECT",
    "https://www.hltv.org/news/45882/techno-it-almost-feels-like-we-are-playing-with-two-igls",
    "Value of additional team voices",
    [
      "{name}, давайте уточним друг другу инфу на следующий",
      null
    ],
    [
      "{name}, хорошая флеш, полезная подсказка",
      null
    ],
    [
      "{name}, счёт близкий, игра ещё открыта",
      null
    ],
    [
      "всё норм, {name}, продолжаем давать инфу",
      null
    ]
  ],
  "f0rest": [
    "DIRECT",
    "https://www.hltv.org/news/31544/f0rest-i-think-weve-only-scratched-the-surface-of-what-we-can-do-as-a-team",
    "Practice, consistency and valuing teammates' input",
    [
      "{name}, не теряем стабильность, поправим детали",
      null
    ],
    [
      "{name}, хорошая помощь, ценю",
      null
    ],
    [
      "{name}, хороший матч, много чему можно научиться",
      null
    ],
    [
      "бывает, {name}, дальше спокойно",
      null
    ]
  ],
  "neo": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/26948/ynk-the-primary-reason-we-added-neo-was-that-we-needed-another-voice",
    "YNk describes multiple voices and concise information",
    [
      "{name}, давайте быстро и ясно по инфе",
      null
    ],
    [
      "{name}, хорошая флеш, держим связь",
      null
    ],
    [
      "{name}, обе стороны ещё в игре",
      null
    ],
    [
      "понял, {name}, говори если видишь вариант",
      null
    ]
  ]
}
const CONTEXT_INDEX := {"LOSS":3,"FLASH":4,"CLOSE":5,"APOLOGY":6}
const MOMENT_KEYS := ["HELLO","FAN","ACE","CLUTCH","MULTI","EXACT_MULTI","FLASH","TRADE","DEFUSE","AWP_MULTI","HS_MULTI","PLANT","ECO","PISTOL","STREAK","COMEBACK","LOSS","DRY","HALF","MATCH_POINT","CLOSE","OVERTIME","SAVE","FINISH_WIN","FINISH_LOSS","GG"]
const REPLY_KEYS := ["HELLO","PRAISE","THANKS","APOLOGY","ENCOURAGE","HELP","FRIEND","FAN"]
const STREAMER_ENDINGS := [
	["до следующей",null],["всем спасибо",null],["катка закончилась",null],["спасибо за игру",null],["всё по игре",null],["хороший матч вышел",null],["ну вот и доиграли",null],["есть что вспомнить",null]
]
const STREAMER_GREET := [
	["ку, {name}, погнали",null],["{name}, хорошей катки)",null],["gl hf, {name}",null],["здорово, {name}, удачи",null],["{name}, гл, играем",null],["привет, {name}, го",null],["удачи, {name}, хорошей игры",null],["{name}, ку всем)",null]
]
static func freeze(account_uid: String,handle: String,category: String) -> Dictionary:
	# Use public handle only after the caller validates original account.
	# Alias/renamed accounts have no named pack or streamer marker.
	var code := (account_uid+"/voice-v7").hash()
	var out := {"axis":[posmod(code,8),posmod((account_uid+"/v7-positive").hash(),8),posmod((account_uid+"/v7-pressure").hash(),8),posmod((account_uid+"/v7-reply").hash(),8)],"streamer":not handle.is_empty() and category=="STREAMER","preference":posmod((account_uid+"/v7-preference").hash(),100)}
	var row: Array=PACKS.get(handle,[])
	if row.size()==7:
		# Freeze original lines only, never URL, source level, real handle or ID.
		out["pack"]=row.slice(3,7).duplicate(true)
	return out

static func _voice_for_topic(voice: Dictionary,topic: String,is_reply: bool) -> Dictionary:
	var out := voice.duplicate()
	var speech: Dictionary=voice.get("speech",{}).duplicate()
	var advanced: Dictionary=voice.get("advanced_voice",{})
	var axes: Array=advanced.get("axis",[])
	if axes.size()!=4: return out
	var topics: Array=REPLY_KEYS if is_reply else MOMENT_KEYS
	var offset := maxi(0,topics.find(topic))
	var axis := 3 if is_reply else (0 if topic in ["HELLO","FAN"] else 1 if topic in Speech.POSITIVE else 2 if topic in Speech.PRESSURE else 3)
	var key := "reply" if axis==3 else "greet" if axis==0 else "positive" if axis==1 else "pressure"
	# Stable individual choice within each event family; even similar roles
	# need not favor the same exact wording in different situations.
	speech[key]=posmod(int(speech.get(key,0))+int(axes[axis])+offset*(1+int(axes[(axis+1)%4])),8)
	out["speech"]=speech
	return out

static func _authored(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,is_reply: bool) -> Dictionary:
	var advanced: Dictionary=voice.get("advanced_voice",{})
	var pack: Array=advanced.get("pack",[])
	if pack.size()!=4 or not CONTEXT_INDEX.has(topic): return {}
	if is_reply!=(topic=="APOLOGY"): return {}
	if topic in ["LOSS","FLASH","APOLOGY"] and channel!="TEAM": return {}
	# Some lines are tactical; apology answers can be public and must remain
	# free of tactical instructions. Close-score remarks are valid for either side.
	if rng.randf()>=0.52: return {}
	var row: Array=pack[int(CONTEXT_INDEX[topic])-3]
	return Persona._cadence(Speech._format(row,name,{}),voice,name,channel,topic,rng,false)

static func moment(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,facts: Dictionary,same_party: bool) -> Dictionary:
	var personal := _voice_for_topic(voice,topic,false)
	var authored := _authored(personal,topic,channel,name,rng,false)
	if not authored.is_empty(): return authored
	var advanced: Dictionary=personal.get("advanced_voice",{})
	# No streamer-chat or audience claim unless actual streaming is known.
	# Streamer-specific vocabulary is fictional social style, not evidence of
	# a real broadcast or private personality.
	if bool(advanced.get("streamer",false)) and topic=="HELLO" and rng.randf()<0.36:
		var speech: Dictionary=personal.get("speech",{})
		var pair := Speech._choose(STREAMER_GREET,int(speech.get("greet",0)),rng)
		return Persona._cadence(Speech._format(pair,name,{}),personal,name,channel,topic,rng,same_party)
	var words := Speech.moment(personal,topic,channel,name,rng,facts,same_party)
	if bool(advanced.get("streamer",false)) and topic in ["FINISH_WIN","FINISH_LOSS"] and rng.randf()<0.18:
		var speech: Dictionary=personal.get("speech",{})
		words=Speech._add(words,Speech._choose(STREAMER_ENDINGS,int(speech.get("reply",0)),rng))
	return words

static func reply(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool) -> Dictionary:
	var personal := _voice_for_topic(voice,topic,true)
	var authored := _authored(personal,topic,channel,name,rng,true)
	return authored if not authored.is_empty() else Speech.reply(personal,topic,channel,name,rng,same_party)
