extends RefCounted

# Editorial provenance, not real quotations or psychological assessments.
# All numerical voice knobs are fictional, account-stable and non-gameplay.
const INTERVIEWS := {
  "s1mple": [
    "ACCOUNTABILITY",
    "COMPETITIVE",
    [
      "https://www.hltv.org/news/28907",
      "https://www.hltv.org/news/28912"
    ],
    "Team result and communication as learned skills",
    [
      "дожимаем, не отдаём просто так",
      "close it out, don't give it away"
    ],
    "PRIOR_REFERENCE"
  ],
  "m0nesy": [
    "COORDINATION",
    "WARM",
    [
      "https://www.hltv.org/news/41494",
      "https://www.hltv.org/news/45873"
    ],
    "Mutual understanding, mid-round initiative and fundamentals",
    [
      "бро, давай вместе следующий",
      "bro, let's play the next together"
    ],
    "PRIOR_REFERENCE"
  ],
  "donk": [
    "MOMENTUM",
    "AMBITIOUS",
    [
      "https://www.hltv.org/news/38186"
    ],
    "Competitive motivation and focus on performance",
    [
      "погнали, ещё не всё",
      "let's go, not done yet"
    ],
    "PRIOR_REFERENCE"
  ],
  "zywoo": [
    "COMPOSURE",
    "CALM",
    [
      "https://www.hltv.org/news/32656",
      "https://www.hltv.org/news/36284"
    ],
    "Focus on own game; enjoying play despite pressure",
    [
      "спокойно, играем дальше",
      "stay calm, keep playing"
    ],
    "PRIOR_REFERENCE"
  ],
  "niko": [
    "INITIATIVE",
    "COMPETITIVE",
    [
      "https://www.hltv.org/news/44574"
    ],
    "Shared initiative and communication",
    [
      "если есть идея, сразу говори",
      "if you've got an idea, call it"
    ],
    "PRIOR_REFERENCE"
  ],
  "aleksib": [
    "COMPOSURE",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/24145"
    ],
    "Calm communication",
    [
      "давайте без лишних слов, по делу",
      "keep the comms clear and relevant"
    ],
    "PRIOR_REFERENCE"
  ],
  "ropz": [
    "READING",
    "RESERVED",
    [
      "https://www.hltv.org/news/41213"
    ],
    "Reading play and decisions across roles",
    [
      "по таймингам аккуратнее",
      "watch the timings"
    ],
    "PRIOR_REFERENCE"
  ],
  "sh1ro": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/38092"
    ],
    "Learning from feedback and information",
    [
      "давайте конкретную инфу",
      "give specific info"
    ],
    "PRIOR_REFERENCE"
  ],
  "jame": [
    "DISCIPLINE",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/43911",
      "https://www.hltv.org/news/40014"
    ],
    "Mistakes, decisions and communication",
    [
      "сначала по закупке решим",
      "sort out the buy first"
    ],
    "PRIOR_REFERENCE"
  ],
  "apex": [
    "ACCOUNTABILITY",
    "COMPETITIVE",
    [
      "https://www.hltv.org/news/45982"
    ],
    "Review of own calling and improvement",
    [
      "каждый отвечает за своё, собрались",
      "everyone own their part, regroup"
    ],
    "PRIOR_REFERENCE"
  ],
  "twistzz": [
    "INITIATIVE",
    "LOYAL",
    [
      "https://www.hltv.org/news/42888"
    ],
    "Shared calling responsibility",
    [
      "поддержим друг друга, не по одному",
      "back each other, not one by one"
    ],
    "PRIOR_REFERENCE"
  ],
  "karrigan": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/42271"
    ],
    "Feedback and shared responsibility for comms",
    [
      "что можно поменять? говорите",
      "what can we change? speak up"
    ],
    "PRIOR_REFERENCE"
  ],
  "b1t": [
    "COORDINATION",
    "CALM",
    [
      "https://www.hltv.org/news/46197"
    ],
    "Team quality and recovery in difficult matches",
    [
      "давай вместе сыграем некст",
      "let's play the next together"
    ],
    "PRIOR_REFERENCE"
  ],
  "flamez": [
    "SUPPORT",
    "LOYAL",
    [
      "https://www.hltv.org/news/36779",
      "https://www.hltv.org/news/45684"
    ],
    "Role contribution and active communication",
    [
      "флешки и размены, парни",
      "flashes and trades, guys"
    ],
    "PRIOR_REFERENCE"
  ],
  "xantares": [
    "MOMENTUM",
    "COMPETITIVE",
    [
      "https://www.hltv.org/news/25767",
      "https://www.hltv.org/news/43094"
    ],
    "Ambition and improvement in close games",
    [
      "не сбавляем, можем больше",
      "keep it up, we can do more"
    ],
    "PRIOR_REFERENCE"
  ],
  "frozen": [
    "ACCOUNTABILITY",
    "CALM",
    [
      "https://www.hltv.org/news/45213"
    ],
    "Improvement even after wins",
    [
      "стабильно дальше, раунд за раундом",
      "stay consistent, round by round"
    ],
    "PRIOR_REFERENCE"
  ],
  "device": [
    "ACCOUNTABILITY",
    "CALM",
    [
      "https://www.hltv.org/news/42497"
    ],
    "Review of own round impact",
    [
      "свои ошибки тоже учитываем",
      "account for our own mistakes too"
    ],
    "PRIOR_REFERENCE"
  ],
  "yekindar": [
    "INITIATIVE",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/35579"
    ],
    "Map-control ideas and contributing to calls",
    [
      "вижу вариант — скажу, не молчим",
      "if I see an option I'll call it"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "elige": [
    "ACCOUNTABILITY",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/45790"
    ],
    "Raise baseline level by learning from mistakes",
    [
      "надо сделать такой уровень нашей нормой",
      "need to make this level our baseline"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "fallen": [
    "FEEDBACK",
    "LOYAL",
    [
      "https://www.hltv.org/news/24060"
    ],
    "Leadership develops through collective work",
    [
      "давайте каждый даст свою инфу, соберём решение",
      "everyone give their info, let's build a call"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "kscerato": [
    "COMPOSURE",
    "CALM",
    [
      "https://www.hltv.org/news/40225"
    ],
    "Preparation and utility detail",
    [
      "не забываем про гранаты, спокойно играем",
      "remember the utility, play calmly"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "siuhy": [
    "INITIATIVE",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/32809"
    ],
    "Taking opportunities to call and team potential",
    [
      "если есть идея на раунд, предлагайте",
      "if you've got a round idea, call it"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "torzsi": [
    "COMPOSURE",
    "WARM",
    [
      "https://www.hltv.org/news/44372"
    ],
    "Avoid overanalyzing mistakes mid-game",
    [
      "не зацикливаемся, следующий раунд",
      "don't dwell on it, next round"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "naf": [
    "READING",
    "RESERVED",
    [
      "https://www.hltv.org/news/38942"
    ],
    "Self-sufficient play without demanding resources",
    [
      "играйте свою, я подстроюсь",
      "play your game, I'll adapt"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "hooxi": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/37849"
    ],
    "Consistency and shared mid-round calling",
    [
      "давайте стабильнее, по коллам вместе",
      "let's be more consistent, call together"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "xertion": [
    "SUPPORT",
    "WARM",
    [
      "https://www.hltv.org/news/45443"
    ],
    "Build teammates' confidence",
    [
      "хорошо, поддерживаем друг друга",
      "nice, keep backing each other"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "jimpphat": [
    "COMPOSURE",
    "RESERVED",
    [
      "https://www.hltv.org/news/45427"
    ],
    "Reset after difficult rounds",
    [
      "сбрасываем прошлый раунд",
      "reset the last round"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "mezii": [
    "COORDINATION",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/42609"
    ],
    "Team coordination over messy play",
    [
      "попробуем синхроннее, без хаоса",
      "let's sync up, less chaos"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "malbsmd": [
    "ENTRY",
    "AMBITIOUS",
    [
      "https://www.hltv.org/news/42601"
    ],
    " purposeful opening fights and trades",
    [
      "важно, чтобы контакт дал что-то команде",
      "make the opening count for the team"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "spinx": [
    "SUPPORT",
    "LOYAL",
    [
      "https://www.hltv.org/news/45221"
    ],
    "Team needs before personal enjoyment",
    [
      "сначала раунд, не личные фраги",
      "round first, not personal frags"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "magisk": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/45246"
    ],
    "Adapt habits and improve communication",
    [
      "привычки можно менять, давайте согласуемся",
      "we can change habits, let's coordinate"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "hunter-": [
    "INITIATIVE",
    "LOYAL",
    [
      "https://www.hltv.org/news/45418"
    ],
    "Encourage teammates to offer mid-round ideas",
    [
      "не ждите одного колла, предлагайте",
      "don't wait for one call, offer ideas"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "sunpayus": [
    "FEEDBACK",
    "CALM",
    [
      "https://www.hltv.org/news/44490"
    ],
    "Curiosity rather than judgment",
    [
      "лучше понять момент, чем спорить",
      "better understand the play than argue"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "im": [
    "COORDINATION",
    "WARM",
    [
      "https://www.hltv.org/news/41978"
    ],
    "How to communicate when things go wrong",
    [
      "давайте нормально говорить даже после ошибок",
      "keep comms clear even after mistakes"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "maj3r": [
    "SUPPORT",
    "LOYAL",
    [
      "https://www.hltv.org/news/23947"
    ],
    "Behind-the-scenes teamwork and utility",
    [
      "за фрагами есть флешки и командная работа",
      "frags come with utility and teamwork"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "biguzera": [
    "INITIATIVE",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/35986"
    ],
    "Adapting to leadership",
    [
      "соберём общий вариант на следующий",
      "let's agree on an option for next"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "stewie2k": [
    "INITIATIVE",
    "COMPETITIVE",
    [
      "https://www.hltv.org/news/23606"
    ],
    "Structure versus freedom in team calls",
    [
      "план нужен, но оставим место для инициативы",
      "need a plan, leave room for initiative"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "lobanjica": [
    "MOMENTUM",
    "IMPULSIVE",
    [
      "https://www.hltv.org/news/35921"
    ],
    "FACEIT stack and frank public opinions",
    [
      "обычный фейсит, играем дальше",
      "just FACEIT, keep playing"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "fl0m": [
    "COORDINATION",
    "WARM",
    [
      "https://esports-news.co.uk/2025/12/14/fl0m-interview-starladder-budapest-major/"
    ],
    "Importance of consistency and team cohesion",
    [
      "сыгранность решает, давайте вместе",
      "cohesion matters, let's play together"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "deko": [
    "DISCIPLINE",
    "IMPULSIVE",
    [
      "https://esports.ru/counter-strike-2/news/deko-posle-zaversheniya-karery-ya-poluchi/"
    ],
    "Public discussion of preferred team communication language",
    [
      "ладно, по инфе играем дальше",
      "alright, play off the info"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "aunkere": [
    "MOMENTUM",
    "AMBITIOUS",
    [
      "https://esports.ru/counter-strike-2/news/schitayu-chto-etot-god-provel-na-ura-aunkere-o-realizaczii-v-2025-i-potenczialnom-kaste-mejdzhora/"
    ],
    "Media competition and competitive goals",
    [
      "хорош, давайте ещё раунд",
      "nice, let's get another"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "overdrive": [
    "READING",
    "ANALYTICAL",
    [
      "https://esports.ru/counter-strike-2/news/overdrive-ocenil-donk-v-cs2-2026/"
    ],
    "Analysis of player development and individual skill",
    [
      "смотрим на решение, не только на фраги",
      "look at the decision, not just frags"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "skywhywalker": [
    "READING",
    "IMPULSIVE",
    [
      "https://cybersport.metaratings.ru/news/skywhywalker-cs2-rabotaet-takim-obrazom-chto-popadat-po-knopkam-neobyazatelno-inogda-612282/"
    ],
    "Public discussion of FACEIT duels across Elo",
    [
      "эло раунд не выиграет, играем",
      "elo won't win the round, play it"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "broky": [
    "READING",
    "RESERVED",
    [
      "https://www.hltv.org/news/29130"
    ],
    "AWP role fit and good reads despite mistakes",
    [
      "по инфе нормально, надо точнее закончить",
      "reads are fine, need a cleaner finish"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "woxic": [
    "MOMENTUM",
    "COMPETITIVE",
    [
      "https://www.hltv.org/news/44147"
    ],
    "Keeping communication and morale during deficits",
    [
      "даже если летим, инфу не выключаем",
      "keep the comms going even when we're behind"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "snappi": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/45301"
    ],
    "Communication gaps and inconsistency",
    [
      "давайте уберём путаницу в коллах",
      "let's clear up the calls"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "chopper": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/42012"
    ],
    "Communication and decisions on T side",
    [
      "по решениям давайте конкретнее",
      "let's be more precise about our decisions"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "kyxsan": [
    "INITIATIVE",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/45393"
    ],
    "Combining teammates' information and own reads",
    [
      "дайте инфу, соберём из неё решение",
      "give me the info, we'll build a call"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "nertz": [
    "COMPOSURE",
    "RESERVED",
    [
      "https://www.hltv.org/news/40078"
    ],
    "Less discussion and more play",
    [
      "меньше разговоров, играем следующий",
      "less talk, play the next"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "tabsen": [
    "SUPPORT",
    "LOYAL",
    [
      "https://www.hltv.org/news/30041"
    ],
    "Adapting to what the team needs",
    [
      "давайте сыграем так, как нужно команде",
      "play what the team needs"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "rain": [
    "COMPOSURE",
    "CALM",
    [
      "https://www.hltv.org/news/45268"
    ],
    "Self-described relaxed approach to leadership",
    [
      "норм, без суеты, играем",
      "all good, no rush, keep playing"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "kennys": [
    "MOMENTUM",
    "WARM",
    [
      "https://www.hltv.org/news/29040"
    ],
    "Preparation and confidence",
    [
      "не теряем уверенность после ошибки",
      "don't lose confidence after a mistake"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "w0nderful": [
    "DISCIPLINE",
    "CALM",
    [
      "https://www.hltv.org/news/43440"
    ],
    "Preparation before important games",
    [
      "не забываем про то, что уже работает",
      "remember what's been working"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "snax": [
    "SUPPORT",
    "CALM",
    [
      "https://www.hltv.org/news/21870"
    ],
    "Contribution through communication and support beyond fragging",
    [
      "не только фраги, помогаем инфой",
      "not just frags, help with info"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "get_right": [
    "ACCOUNTABILITY",
    "LOYAL",
    [
      "https://www.hltv.org/news/25805"
    ],
    "Value of effort and improvement",
    [
      "работаем над моментами, не сдаёмся",
      "work on the details, keep trying"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "pimp": [
    "FEEDBACK",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/10187"
    ],
    "Discussion of communication and individual skill",
    [
      "связь и решения важнее спора",
      "comms and decisions beat arguing"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "n0thing": [
    "COMPOSURE",
    "WARM",
    [
      "https://www.hltv.org/news/19943"
    ],
    "Preparation and not getting ahead of the team",
    [
      "не забегаем вперёд, следующий раунд",
      "don't get ahead of ourselves, next round"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "tarik": [
    "COMPOSURE",
    "WARM",
    [
      "https://www.hltv.org/news/22639"
    ],
    "Self-described level-headed approach with exceptional pressure",
    [
      "сбрасываем прошлый раунд, всё норм",
      "reset the last round, we're good"
    ],
    "INTERVIEW_EXCERPT"
  ],
  "dupreeh": [
    "READING",
    "ANALYTICAL",
    [
      "https://www.hltv.org/news/42583"
    ],
    "Public discussion of analysis and the competitive meta",
    [
      "надо смотреть, как они отвечают на наши действия",
      "watch how they react to our plays"
    ],
    "INTERVIEW_EXCERPT"
  ]
}
const ROLE_THEMES := {"AWP":"DISCIPLINE","IGL":"FEEDBACK","ENTRY":"ENTRY","SUPPORT":"SUPPORT","LURK":"READING","LURKER":"READING","RIFLER":"COORDINATION"}
const STREAMER_PEERS := ["s1mple","deko","aunkere","stewie2k","pimp","n0thing","freakazoid","tarik","shroud","jerry","worldedit","fl0m","m0e"]
const TEAM_TOPICS := ["LOSS","DRY","HALF","MATCH_POINT","COMEBACK","STREAK","ECO","PISTOL","FLASH","TRADE","SAVE"]
const SHORT := [["некст","next"],["ок, дальше","ok, next"],["го дальше","keep going"],["собрались","regroup"]]
const PRAISE := [["сильно, {name}","huge, {name}"],["хорош, {name}","nice, {name}"],["{name}, красава","well played, {name}"],["найс {name}","nice {name}"]]
const GREET := [["gl hf, {name}","gl hf, {name}"],["ку, {name}","hey, {name}"],["{name}, удачи","good luck, {name}"],["привет, {name}","hi, {name}"]]

static func is_peer(handle: String) -> bool:
	return handle in STREAMER_PEERS

static func freeze(account_uid: String,handle: String,category: String,role: String,style: String) -> Dictionary:
	var seed := account_uid+"/voice-v4/"
	var row: Array=INTERVIEWS.get(handle,[])
	var out := {
		"theme":str(ROLE_THEMES.get(role,"COORDINATION")),
		"style":style,
		"rhythm":posmod((seed+"rhythm").hash(),8),
		"brevity":posmod((seed+"brevity").hash(),101),
		"initiative":posmod((seed+"initiative").hash(),101),
		"response":posmod((seed+"response").hash(),101),
		"expressiveness":posmod((seed+"expressiveness").hash(),101),
		"familiarity":posmod((seed+"familiarity").hash(),101),
		"addressing":posmod((seed+"addressing").hash(),101),
		"register":posmod((seed+"register").hash(),4),
		"kind":"ROSTER_ONLY" if not handle.is_empty() else "FICTION"
	}
	if not row.is_empty():
		out["theme"]=row[0]
		out["style"]=row[1]
		out["signature"]=row[4].duplicate()
		out["kind"]=row[5]
	# No source URL, real handle or identity key is carried into a match.
	if out.has("ru"): out["en"]=out["ru"]
	return out

static func weight(voice: Dictionary,topic: String,channel: String,same_party: bool) -> float:
	var p: Dictionary=voice.get("persona",{})
	var weight := lerpf(0.75,1.25,float(p.get("initiative",50))/100.0)
	if same_party: weight*=lerpf(1.0,1.35,float(p.get("familiarity",50))/100.0)
	if channel=="ALL" and topic!="FAN": weight*=lerpf(0.75,1.15,float(p.get("expressiveness",50))/100.0)
	return weight

static func response_factor(voice: Dictionary) -> float:
	var p: Dictionary=voice.get("persona",{})
	return lerpf(0.75,1.15,float(p.get("response",50))/100.0)

static func _pair(bank: Array,name: String,rng: RandomNumberGenerator) -> Dictionary:
	var row: Array=bank[rng.randi_range(0,bank.size()-1)]
	var text := str(row[0]).replace("{name}",name)
	return {"ru":text,"en":text}

static func render(words: Dictionary,voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool=false) -> Dictionary:
	var p: Dictionary=voice.get("persona",{})
	if p.is_empty(): return words
	var out := words.duplicate()
	# Short phrases still identify a real subject. No tactical claim is
	# invented by a brevity choice; only generic praise can be shortened.
	var brevity := float(p.get("brevity",50))
	if topic=="HELLO" and rng.randf()<0.45: return _pair(GREET,name,rng)
	if topic in ["ACE","CLUTCH","MULTI"] and rng.randf()<brevity*0.004: return _pair(PRAISE,name,rng)
	if topic=="FAN" or topic=="ACK" or channel!="TEAM" or topic not in TEAM_TOPICS: return out
	var sig: Variant=p.get("signature")
	if sig is Array and sig.size()==2 and rng.randf()<lerpf(0.19,0.42,float(p.get("initiative",50))/100.0):
		# The personal line is a non-specific suggestion, not a quotation.
		# Do not append it to existing long multi-part messages.
		for i in range(1):
			var lang := "ru" if i==0 else "en"
			var current := str(out.get(lang,""))
			if current.length()>70: continue
			var suffix := str(sig[i])
			if current.to_lower().contains(suffix.to_lower()): continue
			out[lang]=current+(" " if current.ends_with(".") or current.ends_with("!") or current.ends_with("?") else ". ")+suffix
	elif topic in ["LOSS","DRY"] and rng.randf()<brevity*0.003:
		return _pair(SHORT,name,rng)
	if out.has("ru"): out["en"]=out["ru"]
	return out

# V5 delivery: use the frozen individual parameters, never current roster
# data. These are fictional language preferences, not real-person diagnoses.
const REPLY_FORMS := {
	"HELLO":[["ку, {name}","hey, {name}"],["gl hf, {name}","gl hf, {name}"],["удачи, {name}","good luck, {name}"]],
	"PRAISE":[["спс, {name}","ty, {name}"],["спасибо, {name}","thanks, {name}"],["ценю, {name}","appreciate it, {name}"]],
	"THANKS":[["нз, {name}","np, {name}"],["без проблем, {name}","no problem, {name}"],["всё норм, {name}","all good, {name}"]],
	"APOLOGY":[["бывает, {name}","happens, {name}"],["всё ок, {name}","all ok, {name}"],["принял, {name}","got it, {name}"]],
	"ENCOURAGE":[["да, {name}, играем","yeah, {name}, keep playing"],["согласен, {name}","agreed, {name}"],["до конца, {name}","play it out, {name}"]],
	"HELP":[["нз, {name}","np, {name}"],["норм, {name}","all good, {name}"],["вместе, {name}","together, {name}"]],
	"FRIEND":[["после игры, {name}","after the game, {name}"],["гляну потом, {name}","I'll check later, {name}"],["пока играем, {name}","playing for now, {name}"]],
	"FAN":[["спасибо, {name}","thanks, {name}"],["ценю, {name}","appreciate it, {name}"],["gl, {name}","gl, {name}"]]
}
const TEAM_CLOSERS := {
	"DISCIPLINE":[["без лишнего риска","avoid unnecessary risks"],["по закупке смотрим","check the buy"]],
	"READING":[["учитываем их реакцию","watch their response"],["не спешим с решением","don't rush the decision"]],
	"ACCOUNTABILITY":[["свои ошибки тоже учитываем","account for our own mistakes"],["по одному моменту исправим","fix one thing at a time"]],
	"COORDINATION":[["давайте вместе","let's play together"],["инфу друг другу","share info with each other"]],
	"COMPOSURE":[["спокойно дальше","stay calm"],["по раунду за раз","one round at a time"]],
	"FEEDBACK":[["по делу, что меняем?","what do we change, specifically?"],["предлагайте варианты","offer options"]],
	"INITIATIVE":[["видите вариант — говорите","call it if you see an option"],["не молчим","keep the comms going"]],
	"MOMENTUM":[["погнали дальше","keep going"],["держим темп","keep the pace"]],
	"SUPPORT":[["помогаем друг другу","help each other"],["держим размены","be ready to trade"]],
	"ENTRY":[["вместе в контакт","take fights together"],["без одиночных пиков","no solo peeks"]]
}
static func _cadence(words: Dictionary,voice: Dictionary,name: String,channel: String,topic: String,rng: RandomNumberGenerator,same_party: bool) -> Dictionary:
	var p: Dictionary=voice.get("persona",{})
	if p.is_empty() or name.is_empty(): return words
	var out := words.duplicate()
	# Protect literal nicknames (including mixed case, punctuation and spaces).
	# Only adjust punctuation around a full message, never its facts.
	var register := int(p.get("register",0))
	var rhythm := int(p.get("rhythm",0))
	var emphasis := float(p.get("expressiveness",50))
	for lang in ["ru"]:
		var line := str(out.get(lang,"")).strip_edges()
		if line.is_empty(): continue
		if register==0 and line.ends_with("."): line=line.left(line.length()-1)
		elif register==1 and not line.ends_with(".") and not line.ends_with("!") and not line.ends_with("?") and not line.ends_with(")"): line+="."
		# Emphatic punctuation is reserved for positive highlights.
		if topic in ["ACE","CLUTCH","MULTI","EXACT_MULTI","COMEBACK"] and rhythm in [2,6] and emphasis>=65.0 and not line.ends_with("?") and not line.ends_with(")"):
			line=line.trim_suffix(".").trim_suffix("!")+"!"
		if channel=="TEAM" and same_party and topic=="HELLO" and float(p.get("familiarity",50))>65.0 and line.length()<65 and not line.ends_with(")") and not line.ends_with("!"): line+=" :)"
		out[lang]=line
	if out.has("ru"): out["en"]=out["ru"]
	return out

static func render_v5(words: Dictionary,voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool) -> Dictionary:
	var p: Dictionary=voice.get("persona",{})
	if p.is_empty(): return words
	var out := words.duplicate()
	var brevity := float(p.get("brevity",50))
	# Keep exact factual praise intact; never replace an ace with a generic
	# remark or turn opponent praise into a team-only tactical suggestion.
	if topic=="HELLO" and rng.randf()<0.45: out=_pair(GREET,name,rng)
	elif topic in TEAM_TOPICS and channel=="TEAM":
		var sig: Variant=p.get("signature")
		var suffix: Array=[]
		var chance := lerpf(0.10,0.35,float(p.get("initiative",50))/100.0)
		if rng.randf()<chance and brevity<75.0:
			if sig is Array and sig.size()==2: suffix=sig
			else:
				var bank: Array=TEAM_CLOSERS.get(str(p.get("theme","COMPOSURE")),TEAM_CLOSERS["COMPOSURE"])
				suffix=bank[rng.randi_range(0,bank.size()-1)]
		if suffix.size()==2:
			for i in range(1):
				var lang := "ru" if i==0 else "en"
				var line := str(out.get(lang,""))
				var extra := str(suffix[i])
				if line.length()+extra.length()>118 or line.to_lower().contains(extra.to_lower()): continue
				out[lang]=line+(" " if line.ends_with(".") or line.ends_with("!") or line.ends_with("?") else ". ")+extra
	return _cadence(out,voice,name,channel,topic,rng,same_party)

static func reply_v5(words: Dictionary,voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool) -> Dictionary:
	var p: Dictionary=voice.get("persona",{})
	if p.is_empty(): return words
	var out := words.duplicate()
	var chance := lerpf(0.12,0.55,float(p.get("brevity",50))/100.0)
	if REPLY_FORMS.has(topic) and rng.randf()<chance:
		var bank: Array=REPLY_FORMS[topic]
		out=_pair(bank,name,rng)
	# Exact recipient still resides in message metadata. Some ordinary
	# acquaintances omit a redundant name in very short acknowledgements.
	if same_party and topic in ["THANKS","PRAISE","APOLOGY","HELP"] and float(p.get("addressing",50))<30.0 and rng.randf()<0.5:
		for lang in ["ru"]:
			var line := str(out.get(lang,""))
			var suffix := ", "+name
			if line.ends_with(suffix): out[lang]=line.trim_suffix(suffix)
	return _cadence(out,voice,name,channel,topic,rng,same_party)
