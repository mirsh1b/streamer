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
      "{name}, that round is gone, focus on our own play"
    ],
    [
      "{name}, флешка в тему, спасибо",
      "{name}, good flash, thanks"
    ],
    [
      "{name}, плотный счёт, надо свою работу делать",
      "{name}, close score, focus on our job"
    ],
    [
      "ничего, {name}, просто следующий",
      "no worries {name}, just next"
    ]
  ],
  "kelien": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/s1mple-vdohnovlyal-i-motiviroval-menya-razvitsya-v-cs-eksklyuzivnoe-intervyu-s-kelien/",
    "Persistence and composure",
    [
      "{name}, спокойно, ещё есть возможность исправить",
      "{name}, stay calm, still a chance to fix it"
    ],
    [
      "{name}, по флешке отлично, держим связь",
      "{name}, great flash, keep comms up"
    ],
    [
      "{name}, при таком счёте рано делать выводы",
      "{name}, too early to draw conclusions at this score"
    ],
    [
      "не переживай, {name}, дальше работаем",
      "don't worry {name}, keep working"
    ]
  ],
  "tried": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/tried-o-tom-kak-podnyat-elo-igrat-v-pachke-i-ne-sgorat-na-timmejtov/",
    "Stack coordination and avoiding tilt",
    [
      "{name}, без тильта, попробуем сыграть вместе",
      "{name}, no tilt, let's play together"
    ],
    [
      "{name}, хорошая флеш, вот так в пачке проще",
      "{name}, nice flash, easier playing together"
    ],
    [
      "{name}, жёсткая катка получается",
      "{name}, this is a tough game"
    ],
    [
      "забей, {name}, не горим друг на друга",
      "forget it {name}, no need to tilt at each other"
    ]
  ],
  "baz": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/eksklyuzivnoe-intervyu-s-baz-pro-cs2/",
    "Quick sound decisions and adapting to teammates",
    [
      "{name}, лучше решать момент быстрее, но не наугад",
      "{name}, decide faster but not blindly"
    ],
    [
      "{name}, хорошо с гранатой, вот это полезная инфа",
      "{name}, good utility, that's useful info"
    ],
    [
      "{name}, тут решения будут важнее красивых цифр",
      "{name}, decisions matter more than flashy stats here"
    ],
    [
      "понял, {name}, подстроимся дальше",
      "got it {name}, we'll adapt"
    ]
  ],
  "shoke": [
    "DIRECT",
    "https://www.offstage.gg/cs2/news/shoke-on-the-loss-at-the-betboom-streamers-battle-in-cs2-i-feel-most-sorry-for-the-team",
    "Team effort and confidence in collective calls",
    [
      "{name}, обидно за раунд, но давайте не бросать друг друга",
      "{name}, rough round, but don't leave each other hanging"
    ],
    [
      "{name}, спасибо за флеш, командная работа",
      "{name}, thanks for the flash, teamwork"
    ],
    [
      "{name}, вот это борьба, ещё не конец",
      "{name}, what a battle, not over yet"
    ],
    [
      "всё хорошо, {name}, никто один не отвечает за весь счёт",
      "all good {name}, nobody owns the whole score alone"
    ]
  ],
  "strogo": [
    "THIRD_PARTY",
    "https://esports.ru/counter-strike-2/news/kensi-o-pererabotke-perezaryadki-v-cs2-vyglyadit-horosho-mne-nravitsya-prosto-privyknut-nuzhno/",
    "KENSI describes atmosphere and utility knowledge; stream transcript is multi-speaker",
    [
      "{name}, пацаны, не киснем, ещё игра идёт",
      "{name}, guys, don't get down, game is still on"
    ],
    [
      "{name}, ооо, вот это флешка, хорош)",
      "{name}, ohh, great flash :)"
    ],
    [
      "{name}, вот это заруба, ахах",
      "{name}, what a battle, haha"
    ],
    [
      "да всё норм, {name}, давай дальше)",
      "all good {name}, keep going :)"
    ]
  ],
  "ct0m": [
    "DIRECT",
    "https://cybersport.metaratings.ru/news/ctom-sobral-komandu-mechty-v-shou-khazyaeva-na-kolyosakh-594389/",
    "Video interview excerpt discusses distinct roles in a lineup",
    [
      "{name}, давайте по ролям нормально сыграем некст",
      "{name}, let's play our roles properly next"
    ],
    [
      "{name}, флеш хорошая, вот такой саппорт нужен",
      "{name}, nice flash, useful support"
    ],
    [
      "{name}, плотная игра, всё решат моменты",
      "{name}, close game, small moments will decide it"
    ],
    [
      "норм, {name}, давай по делу дальше",
      "all good {name}, keep it practical"
    ]
  ],
  "buster": [
    "DIRECT",
    "https://kz.kursiv.media/2025-05-21/mtww-buster/",
    "Public discussion of team roles, positive relationships and supporting a roster",
    [
      "{name}, давайте каждый свою роль отыграет, без ругани",
      "{name}, let's each play our role, no arguing"
    ],
    [
      "{name}, за саппорт отдельный респект)",
      "{name}, extra respect for the support :)"
    ],
    [
      "{name}, вот за такие катки и люблю CS",
      "{name}, games like this are why I love CS"
    ],
    [
      "да забей, {name}, нормально же общаемся",
      "forget it {name}, we're communicating fine"
    ]
  ],
  "recrent": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/eksklyuzivnoe-intervyu-s-recrent-cs2-deadlock/",
    "Team chemistry and ranked competition",
    [
      "{name}, попробуем сыграть чуть синхроннее в следующем",
      "{name}, let's try to sync up a bit more next"
    ],
    [
      "{name}, хорошая поддержка, спасибо",
      "{name}, nice support, thanks"
    ],
    [
      "{name}, ровная катка, интересно получается",
      "{name}, even game, getting interesting"
    ],
    [
      "без проблем, {name}, держим концентрацию",
      "no problem {name}, stay focused"
    ]
  ],
  "shadowkek": [
    "DIRECT",
    "https://esports.ru/counter-strike-2/news/intervyu-s-shadowkek-o-karere-strimera-i-serverah-v-cs/",
    "Collaboration in public discussion of CS community projects; game application is fictional",
    [
      "{name}, одним тут не решить, надо вместе",
      "{name}, can't fix this alone, need to work together"
    ],
    [
      "{name}, полезная флеш, хорошая связка",
      "{name}, useful flash, good coordination"
    ],
    [
      "{name}, ещё всё открыто, норм катка",
      "{name}, still wide open, good game"
    ],
    [
      "окей, {name}, вместе поправим",
      "okay {name}, we'll fix it together"
    ]
  ],
  "launders": [
    "DIRECT",
    "https://blast.tv/article/launders-interview-blast-premier",
    "Fundamentals, roster roles and game structure in caster interview",
    [
      "{name}, лучше вернуться к основам, чем усложнять",
      "{name}, better return to fundamentals than overcomplicate"
    ],
    [
      "{name}, флешка дала хороший шанс, полезная работа",
      "{name}, useful flash, created an opening"
    ],
    [
      "{name}, интересная карта, такой счёт проверяет решения",
      "{name}, interesting map, this score tests decisions"
    ],
    [
      "принял, {name}, разберёмся без лишних выводов",
      "got it {name}, no need to jump to conclusions"
    ]
  ],
  "summit1g": [
    "TRANSCRIPT",
    "https://www.twitchtranscripts.com/channel/summit1g/2776830247",
    "12:44:10–12:44:36 discussion of competitive games and matched opponents; auto transcript",
    [
      "{name}, блин, ну ладно, ещё играем",
      "{name}, damn, alright, still playing"
    ],
    [
      "{name}, хорошая флеш, вот это помогает",
      "{name}, nice flash, that helps"
    ],
    [
      "{name}, вот это нормальная конкурентная игра",
      "{name}, now that's a proper competitive game"
    ],
    [
      "всё ок, {name}, просто играем дальше",
      "all good {name}, just keep playing"
    ]
  ],
  "sdy": [
    "DIRECT",
    "https://www.hltv.org/news/36731/sdy-now-we-have-more-structure-i-can-rely-on-people-not-dying-when-they-dont-need-to",
    "Structure and adapting to individual strengths",
    [
      "{name}, не надо ломать структуру из-за одного раунда",
      "{name}, don't break our structure over one round"
    ],
    [
      "{name}, хорошая флеш, так можно строить взаимодействие",
      "{name}, good flash, something to build coordination on"
    ],
    [
      "{name}, близкий счёт, любая мелочь влияет",
      "{name}, close score, every detail matters"
    ],
    [
      "принял, {name}, будем учитывать",
      "got it {name}, we'll account for it"
    ]
  ],
  "fame": [
    "DIRECT",
    "https://www.hltv.org/news/46186/fame-with-nafany-and-groove-they-give-you-space-so-you-can-come-to-them-and-bring-your-ideas",
    "Discuss mistakes and maintain focus",
    [
      "{name}, давайте без простых ошибок дальше, соберёмся",
      "{name}, avoid simple mistakes next, regroup"
    ],
    [
      "{name}, хорошая флеш, полезно для команды",
      "{name}, nice flash, useful for the team"
    ],
    [
      "{name}, всё ещё близко, напряжённая игра",
      "{name}, still close, tense game"
    ],
    [
      "норм, {name}, разберём и дальше играем",
      "all good {name}, review it and play on"
    ]
  ],
  "fl1t": [
    "DIRECT",
    "https://www.hltv.org/news/45463/fl1t-on-jame-his-ideas-are-even-stronger-and-more-thought-out-than-they-used-to-be",
    "Help teammates with mid and late-round decisions",
    [
      "{name}, давайте подсказывать друг другу по ходу раунда",
      "{name}, help each other with calls during the round"
    ],
    [
      "{name}, спасибо за помощь флешкой",
      "{name}, thanks for helping with the flash"
    ],
    [
      "{name}, близко, интересная концовка может быть",
      "{name}, close, could be an interesting finish"
    ],
    [
      "бывает, {name}, говори если нужна помощь",
      "happens {name}, say if you need help"
    ]
  ],
  "krimbo": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/46193/xizt-on-krimbo-hes-been-a-leader-for-us-since-day-one",
    "Xizt describes frank feedback and leadership",
    [
      "{name}, давайте прямо скажем, что надо изменить",
      "{name}, let's be clear about what needs changing"
    ],
    [
      "{name}, полезная флешка, держим такую связь",
      "{name}, useful flash, keep comms like that"
    ],
    [
      "{name}, ещё ни одна сторона не закрыла игру",
      "{name}, neither side has closed it yet"
    ],
    [
      "принял, {name}, главное конкретно дальше",
      "got it {name}, keep it specific"
    ]
  ],
  "xyp9x": [
    "DIRECT",
    "https://www.hltv.org/news/42589/xyp9x-interview-evolving-at-mouz-working-with-sycrone-and-showing-its-okay-to-be-nervous",
    "Avoid overwhelming teammates; recognize pressure",
    [
      "{name}, не наваливаем всё сразу, один раунд за раз",
      "{name}, don't pile everything on, one round at a time"
    ],
    [
      "{name}, спасибо, полезная помощь",
      "{name}, thanks, useful support"
    ],
    [
      "{name}, плотный матч, не нужно лишнего давления",
      "{name}, close game, no need for extra pressure"
    ],
    [
      "ничего страшного, {name}, спокойно дальше",
      "no big deal {name}, stay calm"
    ]
  ],
  "techno": [
    "DIRECT",
    "https://www.hltv.org/news/45882/techno-it-almost-feels-like-we-are-playing-with-two-igls",
    "Value of additional team voices",
    [
      "{name}, давайте уточним друг другу инфу на следующий",
      "{name}, clarify the info for each other next"
    ],
    [
      "{name}, хорошая флеш, полезная подсказка",
      "{name}, nice flash, useful help"
    ],
    [
      "{name}, счёт близкий, игра ещё открыта",
      "{name}, close score, still open"
    ],
    [
      "всё норм, {name}, продолжаем давать инфу",
      "all good {name}, keep sharing info"
    ]
  ],
  "f0rest": [
    "DIRECT",
    "https://www.hltv.org/news/31544/f0rest-i-think-weve-only-scratched-the-surface-of-what-we-can-do-as-a-team",
    "Practice, consistency and valuing teammates' input",
    [
      "{name}, не теряем стабильность, поправим детали",
      "{name}, stay consistent, fix the details"
    ],
    [
      "{name}, хорошая помощь, ценю",
      "{name}, nice help, appreciate it"
    ],
    [
      "{name}, хороший матч, много чему можно научиться",
      "{name}, good match, lots to learn"
    ],
    [
      "бывает, {name}, дальше спокойно",
      "happens {name}, steady next"
    ]
  ],
  "neo": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/26948/ynk-the-primary-reason-we-added-neo-was-that-we-needed-another-voice",
    "YNk describes multiple voices and concise information",
    [
      "{name}, давайте быстро и ясно по инфе",
      "{name}, quick and clear info please"
    ],
    [
      "{name}, хорошая флеш, держим связь",
      "{name}, good flash, keep comms up"
    ],
    [
      "{name}, обе стороны ещё в игре",
      "{name}, both sides still in this"
    ],
    [
      "понял, {name}, говори если видишь вариант",
      "got it {name}, call if you see an option"
    ]
  ]
}
const CONTEXT_INDEX := {"LOSS":3,"FLASH":4,"CLOSE":5,"APOLOGY":6}
const MOMENT_KEYS := ["HELLO","FAN","ACE","CLUTCH","MULTI","EXACT_MULTI","FLASH","TRADE","DEFUSE","AWP_MULTI","HS_MULTI","PLANT","ECO","PISTOL","STREAK","COMEBACK","LOSS","DRY","HALF","MATCH_POINT","CLOSE","OVERTIME","SAVE","FINISH_WIN","FINISH_LOSS","GG"]
const REPLY_KEYS := ["HELLO","PRAISE","THANKS","APOLOGY","ENCOURAGE","HELP","FRIEND","FAN"]
const STREAMER_ENDINGS := [
	["до следующей","until next time"],["всем спасибо","thanks everyone"],["катка закончилась","game is over"],["спасибо за игру","thanks for the game"],["всё по игре","all in the game"],["хороший матч вышел","good match"],["ну вот и доиграли","played it out"],["есть что вспомнить","one to remember"]
]
const STREAMER_GREET := [
	["ку, {name}, погнали","hey {name}, let's go"],["{name}, хорошей катки)","{name}, have a good one :)"],["gl hf, {name}","gl hf, {name}"],["здорово, {name}, удачи","hey {name}, good luck"],["{name}, гл, играем","{name}, gl, let's play"],["привет, {name}, го","hi {name}, let's go"],["удачи, {name}, хорошей игры","good luck {name}, have a good game"],["{name}, ку всем)","{name}, hey all :)"]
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
