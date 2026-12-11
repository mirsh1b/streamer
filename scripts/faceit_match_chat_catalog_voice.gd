extends RefCounted

# V10 public material themes and original fictional language.
# DIRECT = first-person text/excerpt; THIRD_PARTY = another person's account;
# REPORTED = description of a video interview, not audiovisual analysis;
# OTHER_GAME = fictional adaptation of a public statement about another game.
const Social = preload("res://scripts/faceit_match_chat_social_voice.gd")
const Batch11 = preload("res://scripts/faceit_match_chat_voice_batch11.gd")
const Speech = preload("res://scripts/faceit_match_chat_speech.gd")
const Persona = preload("res://scripts/faceit_match_chat_personas.gd")
const PACKS := {
  "kyousuke": [
    "DIRECT",
    "https://www.hltv.org/news/45612",
    "Discipline and consistency",
    [
      "не надо усложнять, аккуратнее следующий",
      "keep it simple, play next carefully"
    ],
    [
      "хороший размен, так и надо",
      "nice trade, keep that up"
    ],
    [
      "норм, просто дальше внимательнее",
      "all good, more careful next"
    ]
  ],
  "insani": [
    "DIRECT",
    "https://www.hltv.org/news/44661",
    "Adapting communication in a new team",
    [
      "давайте уточнять инфу, чтобы все понимали",
      "clarify the info so everyone understands"
    ],
    [
      "хорошая связка, сыгрались",
      "nice coordination, synced up"
    ],
    [
      "понял, давай подстроимся",
      "got it, let's adapt"
    ]
  ],
  "latto": [
    "DIRECT",
    "https://www.hltv.org/news/46158",
    "Helping teammates regain confidence",
    [
      "не зажимаемся, ещё можем сыграть хорошо",
      "don't tense up, we can still play well"
    ],
    [
      "хорошо вышло, верь в свою игру",
      "nice play, trust your game"
    ],
    [
      "бывает, не теряй уверенность",
      "happens, don't lose confidence"
    ]
  ],
  "yuurih": [
    "DIRECT",
    "https://www.hltv.org/news/43385",
    "Confidence without complacency",
    [
      "свою игру держим, не надо паниковать",
      "stick to our game, no panic"
    ],
    [
      "хорошо, но ещё не всё",
      "nice, but not done yet"
    ],
    [
      "всё норм, спокойно дальше",
      "all good, stay calm"
    ]
  ],
  "dumau": [
    "DIRECT",
    "https://www.hltv.org/news/46194",
    "Coordination, small details, fight to the end",
    [
      "не рассыпаемся, играем вместе до конца",
      "stay together, fight to the end"
    ],
    [
      "вот такой синхрон нужен",
      "that's the coordination we need"
    ],
    [
      "разберём мелочи, дальше вместе",
      "fix the details, keep playing together"
    ]
  ],
  "hobbit": [
    "DIRECT",
    "https://www.hltv.org/news/40978",
    "Combining younger players' potential and experience",
    [
      "давайте спокойнее, подсказывайте друг другу",
      "stay calm, help each other with calls"
    ],
    [
      "полезный момент, запоминаем",
      "useful play, remember it"
    ],
    [
      "всё хорошо, разберёмся",
      "all good, we'll work it out"
    ]
  ],
  "perfecto": [
    "DIRECT",
    "https://www.hltv.org/news/42177",
    "Comfort in anchor and lurker roles",
    [
      "не забываем про позиции, без лишней суеты",
      "keep positions in mind, no rush"
    ],
    [
      "хороший размен, позиционно нормально",
      "nice trade, good positioning"
    ],
    [
      "принял, дальше по ситуации",
      "got it, adapt as we go"
    ]
  ],
  "electronic": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/42177",
    "Perfecto describes restoring focus amid chaotic calls",
    [
      "стоп, по одной инфе, соберёмся",
      "hold on, one call at a time, regroup"
    ],
    [
      "вот, нормальная связь",
      "that's it, good comms"
    ],
    [
      "ок, дальше конкретно по делу",
      "ok, keep it specific next"
    ]
  ],
  "coldzera": [
    "DIRECT",
    "https://www.hltv.org/news/33578",
    "Calm information and supporting developing players",
    [
      "без паники, нормальную инфу друг другу",
      "no panic, give each other clear info"
    ],
    [
      "хороший ответ, продолжай",
      "nice trade, keep it up"
    ],
    [
      "бывает, главное не паниковать",
      "happens, main thing is not panicking"
    ]
  ],
  "art": [
    "DIRECT",
    "https://www.hltv.org/news/27315",
    "Purposeful initiative rather than excessive passivity",
    [
      "не зажимаемся, ищем возможность сыграть",
      "don't freeze up, look for a play"
    ],
    [
      "хорошо поддержал контакт",
      "nice follow-up on the fight"
    ],
    [
      "окей, дальше вместе в контакт",
      "okay, take the next fight together"
    ]
  ],
  "ax1le": [
    "DIRECT",
    "https://www.hltv.org/news/38602",
    "Adapting playstyle and gradually recovering form",
    [
      "попробуем другой подход, не упираемся",
      "try a different approach, don't get stuck"
    ],
    [
      "хорошо подстроился, размен в тему",
      "nice adaptation, good trade"
    ],
    [
      "норм, поправим по ходу",
      "all good, adapt as we go"
    ]
  ],
  "jabbi": [
    "DIRECT",
    "https://www.hltv.org/news/36472",
    "Trust in teammates",
    [
      "доверяем друг другу, следующий вместе",
      "trust each other, play next together"
    ],
    [
      "вот это взаимная помощь",
      "that's good teamwork"
    ],
    [
      "не парься, играем вместе",
      "no worries, play together"
    ]
  ],
  "teses": [
    "DIRECT",
    "https://www.hltv.org/news/42654",
    "Supporting teammates' initiative",
    [
      "если кто-то предлагает вариант, поддержим",
      "if someone calls a play, back it up"
    ],
    [
      "вот так и подхватываем друг друга",
      "that's how to follow up"
    ],
    [
      "ничего, помогу если нужно",
      "no worries, I'll help if needed"
    ]
  ],
  "ultimate": [
    "DIRECT",
    "https://www.hltv.org/news/41933",
    "Avoiding overthinking",
    [
      "проще следующий, не крутим всё в голове",
      "keep next simple, don't overthink it"
    ],
    [
      "чистый размен, хорошо",
      "clean trade, nice"
    ],
    [
      "ок, не зацикливаемся",
      "ok, don't dwell on it"
    ]
  ],
  "rez": [
    "DIRECT",
    "https://www.hltv.org/news/22074",
    "Mental preparation and collective focus",
    [
      "не теряем концентрацию, ещё играем",
      "stay focused, still playing"
    ],
    [
      "хорошая реакция, держим внимание",
      "nice reaction, stay sharp"
    ],
    [
      "бывает, на следующий соберёмся",
      "happens, focus on next"
    ]
  ],
  "brollan": [
    "DIRECT",
    "https://www.hltv.org/news/42911",
    "Avoiding sloppy mistakes against strong opposition",
    [
      "собраннее с начала следующего",
      "be sharper from the start of next"
    ],
    [
      "чётко, вот так надо доигрывать",
      "clean, that's how to finish it"
    ],
    [
      "норм, больше внимания на детали",
      "all good, more attention to details"
    ]
  ],
  "staehr": [
    "DIRECT",
    "https://www.hltv.org/news/46173",
    "Closing close games after losing a lead",
    [
      "обидный раунд, но не отпускаем игру",
      "rough round, but don't let the game slip"
    ],
    [
      "хороший трейд, каждый момент важен",
      "nice trade, every play matters"
    ],
    [
      "бывает, ещё есть раунды",
      "happens, still rounds left"
    ]
  ],
  "scream": [
    "DIRECT",
    "https://www.hltv.org/news/10161",
    "Confidence against opponents",
    [
      "не боимся контактов, играем уверенно",
      "don't fear the fights, play confidently"
    ],
    [
      "хорошо попал, размен зачёт",
      "nice shot, solid trade"
    ],
    [
      "норм, не теряй уверенность",
      "all good, stay confident"
    ]
  ],
  "senzu": [
    "DIRECT",
    "https://www.hltv.org/news/43528",
    "First top-20 recognition and individual growth; fictional adaptation",
    [
      "работаем дальше, ещё многое можно улучшить",
      "keep working, lots to improve"
    ],
    [
      "красивый размен, сильно",
      "clean trade, huge"
    ],
    [
      "всё нормально, следующий",
      "all good, next"
    ]
  ],
  "matys": [
    "DIRECT",
    "https://www.hltv.org/news/46144",
    "Small details and rebuilding confidence",
    [
      "смотрим на детали, не сомневаемся во всём сразу",
      "focus on details, don't doubt everything at once"
    ],
    [
      "точный размен, вот такие мелочи решают",
      "precise trade, details like that matter"
    ],
    [
      "ничего, не накручивай себя",
      "no worries, don't overthink it"
    ]
  ],
  "dem0n": [
    "DIRECT",
    "https://www.hltv.org/news/46175",
    "Courage in important matches",
    [
      "не теряем смелость, ещё есть игра",
      "stay brave, still a game to play"
    ],
    [
      "хорошо сыграл, уверенно",
      "nice play, confident"
    ],
    [
      "норм, дальше не зажимайся",
      "all good, don't hold back"
    ]
  ],
  "xfl0ud": [
    "DIRECT",
    "https://www.hltv.org/news/46142",
    "Finding common ground across experience levels",
    [
      "давайте найдём вариант, удобный всем",
      "find an option that works for everyone"
    ],
    [
      "хорошо сработались в моменте",
      "nice coordination on that play"
    ],
    [
      "понял, подстроимся друг под друга",
      "got it, adapt to each other"
    ]
  ],
  "nqz": [
    "DIRECT",
    "https://www.hltv.org/news/46121",
    "Value of a cohesive group",
    [
      "держимся вместе, не расходимся по одному",
      "stick together, don't split one by one"
    ],
    [
      "спасибо за размен, командная игра",
      "thanks for the trade, teamwork"
    ],
    [
      "всё нормально, командой дальше",
      "all good, keep playing as a team"
    ]
  ],
  "poiii": [
    "DIRECT",
    "https://www.hltv.org/news/46126",
    "Testing progress against strong opposition",
    [
      "ещё один шанс показать свою игру",
      "another chance to show our game"
    ],
    [
      "хорошо, можем играть на таком уровне",
      "nice, we can play at this level"
    ],
    [
      "не проблема, учтём на будущее",
      "no problem, learn from it"
    ]
  ],
  "blitz": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/45882",
    "Techno describes principal calling and local site communication",
    [
      "соберём информацию, потом выберем вариант",
      "collect info, then choose a play"
    ],
    [
      "размен хороший, связь держим",
      "nice trade, keep comms up"
    ],
    [
      "ок, говори коротко по ситуации",
      "ok, brief call on the situation"
    ]
  ],
  "b1ad3": [
    "DIRECT",
    "https://www.hltv.org/news/46131",
    "Mindset and avoiding complacency",
    [
      "по качеству решений смотрим, не на счёт",
      "focus on decisions, not the score"
    ],
    [
      "полезный размен, сохраняем подход",
      "useful trade, keep the approach"
    ],
    [
      "принял, важно исправить саму причину",
      "got it, fix the root cause"
    ]
  ],
  "jw": [
    "DIRECT",
    "https://www.hltv.org/news/44062",
    "Contributing to the team",
    [
      "надо приносить пользу друг другу, не по одному",
      "help each other, not one by one"
    ],
    [
      "вот это нужная работа для команды",
      "that's useful work for the team"
    ],
    [
      "нормально, дальше помогаем",
      "all good, keep helping"
    ]
  ],
  "guardian": [
    "DIRECT",
    "https://www.hltv.org/news/39306",
    "Giving players a chance in suitable roles",
    [
      "играем в удобных ролях, подстроимся",
      "play comfortable roles, adapt"
    ],
    [
      "хороший размен, нужная поддержка",
      "nice trade, needed support"
    ],
    [
      "ничего, подберём вариант дальше",
      "no worries, find a better option"
    ]
  ],
  "shox": [
    "REPORTED",
    "https://www.hltv.org/news/16239",
    "Video interview description: learning from mistakes, communication and calm",
    [
      "спокойно разберём момент, не спорим",
      "calmly review the play, no arguing"
    ],
    [
      "хорошая связка, сохраняем спокойствие",
      "nice teamwork, stay calm"
    ],
    [
      "всё норм, по инфе дальше",
      "all good, keep sharing info"
    ]
  ],
  "smooya": [
    "DIRECT",
    "https://www.hltv.org/news/25505",
    "Acknowledging personal ego and team issues",
    [
      "давайте каждый посмотрит на свои решения",
      "everyone look at their own decisions"
    ],
    [
      "норм размен, полезно",
      "nice trade, useful"
    ],
    [
      "ладно, без лишних споров",
      "alright, no need to argue"
    ]
  ],
  "olofmeister": [
    "DIRECT",
    "https://www.hltv.org/news/43960",
    "Enjoyment of CS and meaningful competition",
    [
      "ещё играем, не теряем удовольствие от катки",
      "still playing, keep enjoying the game"
    ],
    [
      "классный размен, хорошая игра",
      "nice trade, good game"
    ],
    [
      "бывает, играем дальше спокойно",
      "happens, keep playing calmly"
    ]
  ],
  "krimz": [
    "DIRECT",
    "https://www.hltv.org/news/40111",
    "Long-term experience through ups and downs",
    [
      "один раунд ничего не решает сам по себе",
      "one round doesn't decide everything"
    ],
    [
      "стабильный размен, хорошо",
      "solid trade, nice"
    ],
    [
      "ок, спокойно следующий",
      "ok, steady next"
    ]
  ],
  "shroud": [
    "OTHER_GAME",
    "https://www.dexerto.com/entertainment/shroud-explains-why-he-struggles-to-stream-competitive-games-1369190/",
    "Public discussion of competitive focus versus casual play in Valorant",
    [
      "не усложняем, играем на результат",
      "keep it simple, play for the result"
    ],
    [
      "clean trade, хорошо",
      "clean trade, nice"
    ],
    [
      "all good, дальше",
      "all good, next"
    ]
  ],
  "dyrachyo": [
    "OTHER_GAME",
    "https://legalbet.gg/news/dyrachyo-u-menya-est-odno-pravilo-esli-ya-ne-poluchayu-udovolstviya-ya-ne-igrayu/",
    "Dota interview: aggressive style and enjoyment with team support",
    [
      "да ладно, ещё кайфанём от катки",
      "alright, still time to enjoy the game"
    ],
    [
      "хорош, вот так вместе и играем",
      "nice, that's how we play together"
    ],
    [
      "не парься, ещё катка идёт",
      "don't worry, game is still on"
    ]
  ],
  "ns": [
    "OTHER_GAME",
    "https://esports.ru/dota-2/news/ns-esli-v-cs2-mozhno-vyvezti-solo-to-v-dota-2-net/",
    "Commentary comparing team dependence in Dota and CS2",
    [
      "не рассчитываем только на одного человека",
      "don't rely on just one player"
    ],
    [
      "вот полезное командное действие",
      "that's useful teamwork"
    ],
    [
      "норм, дальше взаимодействуем",
      "all good, keep coordinating"
    ]
  ],
  "solo": [
    "OTHER_GAME",
    "https://esports.ru/dota-2/news/solo-rasskazal-o-svoej-roli-v-teamyandex/",
    "Dota interview on assembling a team and mixing experience levels",
    [
      "каждый может помочь, распределим задачи",
      "everyone can help, split the tasks"
    ],
    [
      "хорошо друг друга подстраховали",
      "nice backup for each other"
    ],
    [
      "принял, подстроимся как команда",
      "got it, adapt as a team"
    ]
  ],
  "cooman": [
    "OTHER_GAME",
    "https://www.cybersport.ru/amp/tags/dota-2/cooman-dal-sovet-rostislav-999-stroi-svoiu-igru-govori-svoim-sapportam-kak-khochesh-chtoby-oni-igrali",
    "Dota advice: ask teammates for help and communicate needs",
    [
      "если нужна помощь, говорим заранее",
      "if you need help, call it early"
    ],
    [
      "спасибо, вот такая помощь нужна",
      "thanks, that's the help we need"
    ],
    [
      "всё норм, скажи что тебе нужно",
      "all good, say what you need"
    ]
  ]
}
const ROLE_BANK := {
	"AWP":[["бережём закуп","manage the buy"],["по таймингам аккуратнее","watch the timings"],["не спешим с пиками","don't rush peeks"],["сохраняем ресурсы","preserve resources"],["по инфе следующий","play off info next"],["без лишнего риска","avoid unnecessary risks"],["точнее с позициями","watch positioning"],["выбираем момент","pick the moment"]],
	"IGL":[["согласуем вариант","agree on a play"],["давайте конкретнее инфу","keep info specific"],["каждый предложит если есть идея","offer ideas if you have them"],["меняем подход если надо","adapt if needed"],["без лишних коллов","keep calls concise"],["соберём инфу сначала","collect info first"],["держим общий план","keep a shared plan"],["по одной задаче за раз","one task at a time"]],
	"ENTRY":[["вместе в контакт","take fights together"],["держим размены","be ready to trade"],["не пикаем по одному","no solo peeks"],["согласуем выход","coordinate the entry"],["поддерживаем первый контакт","support the opening fight"],["выбираем момент для выхода","pick the entry timing"],["не отрываемся друг от друга","stay within reach"],["по флешке вместе","play off flashes together"]],
	"SUPPORT":[["помогаем гранатами","help with utility"],["держим связь","keep comms up"],["не бросаем тиммейтов","don't leave teammates behind"],["готовим размен","set up trades"],["по возможности прикрываем","cover when possible"],["согласуем флешки","coordinate flashes"],["делимся инфой","share info"],["играем друг от друга","play off each other"]],
	"RIFLER":[["аккуратнее по позициям","watch positioning"],["держим темп","keep the pace"],["внимательнее в контактах","stay sharp in fights"],["не теряем фокус","stay focused"],["играем по ситуации","adapt to the situation"],["следующий отдельно","next round is separate"],["без одиночных рисков","avoid solo risks"],["точнее по инфе","keep the info precise"]]
}
const DELIVERY_BANK := [["ок, дальше","ok, next"],["собрались","regroup"],["не зацикливаемся","don't dwell on it"],["всё по игре","focus on the game"],["некст","next"],["работаем","keep working"],["без суеты","no rush"],["играем вместе","play together"]]
const PARTY_BANK := [["всё нормально","all good"],["бывает","happens"],["не парься","no worries"],["принял","got it"],["окей","okay"],["норм","fine"],["без проблем","no problem"],["ничего страшного","no big deal"]]

static func freeze(account_uid: String,public_id: String,handle: String,role: String) -> Dictionary:
	var slot := -1
	if public_id.begins_with("npc_") and public_id.trim_prefix("npc_").is_valid_int():
		var n := int(public_id.trim_prefix("npc_"))
		if n>=0 and n<1000: slot=n
		elif n>=900000 and n<903096: slot=1000+n-900000
	var code := posmod(slot*173+91,4096) if slot>=0 else posmod((account_uid+"/v10-lexical").hash(),4096)
	var r := role.to_upper()
	if r=="AWPER": r="AWP"
	if not ROLE_BANK.has(r): r="RIFLER"
	var out := {"role":r,"focus":code%8,"reset":(code>>3)%8,"reply":(code>>6)%8,"rhythm":(code>>9)%8,"variation":posmod((account_uid+"/v10-variation").hash(),100)}
	# Previous revisions retain their already-frozen packs. Only new
	# lobbies resolve the added V11 roster lines.
	var row: Array=Batch11.PACKS.get(handle,PACKS.get(handle,[]))
	if not handle.is_empty() and row.size()==6:
		out["pack"]=row.slice(3,6).duplicate(true)
	return out

static func moment(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,facts: Dictionary,same_party: bool,same_side: bool,side: int,match_context: Dictionary) -> Dictionary:
	var p: Dictionary=voice.get("catalog_voice",{})
	var pack: Array=p.get("pack",[])
	if channel=="TEAM" and same_side and pack.size()==3 and topic in ["LOSS","TRADE"] and rng.randf()<0.45:
		var pair: Array=pack[0 if topic=="LOSS" else 1]
		var line := str(pair[0])
		# Prefix the actual trade event explicitly even for an authored
		# acknowledgement that does not contain the word trade.
		var words := Speech._format(pair,name,facts)
		if topic=="TRADE" and not line.to_lower().contains("размен") and not line.to_lower().contains("трейд"):
			words=Speech._add(Speech._format(["{name}, хороший размен","{name}, nice trade"],name,{}),[words["ru"],words["en"]])
		return Persona._cadence(words,voice,name,channel,topic,rng,same_party)
	var words := Social.moment(voice,topic,channel,name,rng,facts,same_party,same_side,side,match_context)
	if p.is_empty() or channel!="TEAM" or not same_side or topic not in ["LOSS","DRY","HALF","STREAK","MATCH_POINT","ECO","SAVE","TRADE","FLASH","COMEBACK"]: return words
	var personality: Dictionary=voice.get("persona",{})
	var chance := lerpf(0.13,0.28,float(p.get("variation",50))/99.0)
	if float(personality.get("brevity",50))>75: chance*=0.35
	if rng.randf()>=chance: return words
	# All catalogue entries receive distinct preferred focus/reset/reply/
	# rhythm combinations inside reserved slots, not unique single sentences.
	var bank: Array=ROLE_BANK.get(str(p.get("role","RIFLER")),ROLE_BANK["RIFLER"])
	var index := int(p.get("focus",0))
	if topic in ["LOSS","DRY"] and int(p.get("rhythm",0))<4:
		bank=DELIVERY_BANK
		index=int(p.get("reset",0))
	return Speech._add(words,Speech._choose(bank,index,rng))

static func reply(voice: Dictionary,topic: String,channel: String,name: String,rng: RandomNumberGenerator,same_party: bool,same_side: bool) -> Dictionary:
	var p: Dictionary=voice.get("catalog_voice",{})
	var pack: Array=p.get("pack",[])
	if topic=="APOLOGY" and channel=="TEAM" and same_side:
		if pack.size()==3 and rng.randf()<0.48:
			return Persona._cadence(Speech._format(pack[2],name,{}),voice,name,channel,topic,rng,same_party)
		if same_party and rng.randf()<0.35:
			var pair := Speech._choose(PARTY_BANK,int(p.get("reply",0)),rng)
			var words := Speech._format([str(pair[0])+", {name}",str(pair[1])+", {name}"],name,{})
			return Persona._cadence(words,voice,name,channel,topic,rng,same_party)
	return Social.reply(voice,topic,channel,name,rng,same_party,same_side)
