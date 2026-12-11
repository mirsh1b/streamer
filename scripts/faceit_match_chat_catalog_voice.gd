extends RefCounted

# V10 public material themes and original fictional language.
# DIRECT = first-person text/excerpt; THIRD_PARTY = another person's account;
# REPORTED = description of a video interview, not audiovisual analysis;
# OTHER_GAME = fictional adaptation of a public statement about another game.
const Social = preload("res://scripts/faceit_match_chat_social_voice.gd")
const Batch11 = preload("res://scripts/faceit_match_chat_voice_batch11.gd")
const Batch12 = preload("res://scripts/faceit_match_chat_voice_batch12.gd")
const Batch13 = preload("res://scripts/faceit_match_chat_voice_batch13.gd")
const Batch14 = preload("res://scripts/faceit_match_chat_voice_batch14.gd")
const Batch15 = preload("res://scripts/faceit_match_chat_voice_batch15.gd")
const Batch16 = preload("res://scripts/faceit_match_chat_voice_batch16.gd")
const Speech = preload("res://scripts/faceit_match_chat_speech.gd")
const Persona = preload("res://scripts/faceit_match_chat_personas.gd")
const PACKS := {
  "kyousuke": [
    "DIRECT",
    "https://www.hltv.org/news/45612",
    "Discipline and consistency",
    [
      "не надо усложнять, аккуратнее следующий",
      null
    ],
    [
      "хороший размен, так и надо",
      null
    ],
    [
      "норм, просто дальше внимательнее",
      null
    ]
  ],
  "insani": [
    "DIRECT",
    "https://www.hltv.org/news/44661",
    "Adapting communication in a new team",
    [
      "давайте уточнять инфу, чтобы все понимали",
      null
    ],
    [
      "хорошая связка, сыгрались",
      null
    ],
    [
      "понял, давай подстроимся",
      null
    ]
  ],
  "latto": [
    "DIRECT",
    "https://www.hltv.org/news/46158",
    "Helping teammates regain confidence",
    [
      "не зажимаемся, ещё можем сыграть хорошо",
      null
    ],
    [
      "хорошо вышло, верь в свою игру",
      null
    ],
    [
      "бывает, не теряй уверенность",
      null
    ]
  ],
  "yuurih": [
    "DIRECT",
    "https://www.hltv.org/news/43385",
    "Confidence without complacency",
    [
      "свою игру держим, не надо паниковать",
      null
    ],
    [
      "хорошо, но ещё не всё",
      null
    ],
    [
      "всё норм, спокойно дальше",
      null
    ]
  ],
  "dumau": [
    "DIRECT",
    "https://www.hltv.org/news/46194",
    "Coordination, small details, fight to the end",
    [
      "не рассыпаемся, играем вместе до конца",
      null
    ],
    [
      "вот такой синхрон нужен",
      null
    ],
    [
      "разберём мелочи, дальше вместе",
      null
    ]
  ],
  "hobbit": [
    "DIRECT",
    "https://www.hltv.org/news/40978",
    "Combining younger players' potential and experience",
    [
      "давайте спокойнее, подсказывайте друг другу",
      null
    ],
    [
      "полезный момент, запоминаем",
      null
    ],
    [
      "всё хорошо, разберёмся",
      null
    ]
  ],
  "perfecto": [
    "DIRECT",
    "https://www.hltv.org/news/42177",
    "Comfort in anchor and lurker roles",
    [
      "не забываем про позиции, без лишней суеты",
      null
    ],
    [
      "хороший размен, позиционно нормально",
      null
    ],
    [
      "принял, дальше по ситуации",
      null
    ]
  ],
  "electronic": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/42177",
    "Perfecto describes restoring focus amid chaotic calls",
    [
      "стоп, по одной инфе, соберёмся",
      null
    ],
    [
      "вот, нормальная связь",
      null
    ],
    [
      "ок, дальше конкретно по делу",
      null
    ]
  ],
  "coldzera": [
    "DIRECT",
    "https://www.hltv.org/news/33578",
    "Calm information and supporting developing players",
    [
      "без паники, нормальную инфу друг другу",
      null
    ],
    [
      "хороший ответ, продолжай",
      null
    ],
    [
      "бывает, главное не паниковать",
      null
    ]
  ],
  "art": [
    "DIRECT",
    "https://www.hltv.org/news/27315",
    "Purposeful initiative rather than excessive passivity",
    [
      "не зажимаемся, ищем возможность сыграть",
      null
    ],
    [
      "хорошо поддержал контакт",
      null
    ],
    [
      "окей, дальше вместе в контакт",
      null
    ]
  ],
  "ax1le": [
    "DIRECT",
    "https://www.hltv.org/news/38602",
    "Adapting playstyle and gradually recovering form",
    [
      "попробуем другой подход, не упираемся",
      null
    ],
    [
      "хорошо подстроился, размен в тему",
      null
    ],
    [
      "норм, поправим по ходу",
      null
    ]
  ],
  "jabbi": [
    "DIRECT",
    "https://www.hltv.org/news/36472",
    "Trust in teammates",
    [
      "доверяем друг другу, следующий вместе",
      null
    ],
    [
      "вот это взаимная помощь",
      null
    ],
    [
      "не парься, играем вместе",
      null
    ]
  ],
  "teses": [
    "DIRECT",
    "https://www.hltv.org/news/42654",
    "Supporting teammates' initiative",
    [
      "если кто-то предлагает вариант, поддержим",
      null
    ],
    [
      "вот так и подхватываем друг друга",
      null
    ],
    [
      "ничего, помогу если нужно",
      null
    ]
  ],
  "ultimate": [
    "DIRECT",
    "https://www.hltv.org/news/41933",
    "Avoiding overthinking",
    [
      "проще следующий, не крутим всё в голове",
      null
    ],
    [
      "чистый размен, хорошо",
      null
    ],
    [
      "ок, не зацикливаемся",
      null
    ]
  ],
  "rez": [
    "DIRECT",
    "https://www.hltv.org/news/22074",
    "Mental preparation and collective focus",
    [
      "не теряем концентрацию, ещё играем",
      null
    ],
    [
      "хорошая реакция, держим внимание",
      null
    ],
    [
      "бывает, на следующий соберёмся",
      null
    ]
  ],
  "brollan": [
    "DIRECT",
    "https://www.hltv.org/news/42911",
    "Avoiding sloppy mistakes against strong opposition",
    [
      "собраннее с начала следующего",
      null
    ],
    [
      "чётко, вот так надо доигрывать",
      null
    ],
    [
      "норм, больше внимания на детали",
      null
    ]
  ],
  "staehr": [
    "DIRECT",
    "https://www.hltv.org/news/46173",
    "Closing close games after losing a lead",
    [
      "обидный раунд, но не отпускаем игру",
      null
    ],
    [
      "хороший трейд, каждый момент важен",
      null
    ],
    [
      "бывает, ещё есть раунды",
      null
    ]
  ],
  "scream": [
    "DIRECT",
    "https://www.hltv.org/news/10161",
    "Confidence against opponents",
    [
      "не боимся контактов, играем уверенно",
      null
    ],
    [
      "хорошо попал, размен зачёт",
      null
    ],
    [
      "норм, не теряй уверенность",
      null
    ]
  ],
  "senzu": [
    "DIRECT",
    "https://www.hltv.org/news/43528",
    "First top-20 recognition and individual growth; fictional adaptation",
    [
      "работаем дальше, ещё многое можно улучшить",
      null
    ],
    [
      "красивый размен, сильно",
      null
    ],
    [
      "всё нормально, следующий",
      null
    ]
  ],
  "matys": [
    "DIRECT",
    "https://www.hltv.org/news/46144",
    "Small details and rebuilding confidence",
    [
      "смотрим на детали, не сомневаемся во всём сразу",
      null
    ],
    [
      "точный размен, вот такие мелочи решают",
      null
    ],
    [
      "ничего, не накручивай себя",
      null
    ]
  ],
  "dem0n": [
    "DIRECT",
    "https://www.hltv.org/news/46175",
    "Courage in important matches",
    [
      "не теряем смелость, ещё есть игра",
      null
    ],
    [
      "хорошо сыграл, уверенно",
      null
    ],
    [
      "норм, дальше не зажимайся",
      null
    ]
  ],
  "xfl0ud": [
    "DIRECT",
    "https://www.hltv.org/news/46142",
    "Finding common ground across experience levels",
    [
      "давайте найдём вариант, удобный всем",
      null
    ],
    [
      "хорошо сработались в моменте",
      null
    ],
    [
      "понял, подстроимся друг под друга",
      null
    ]
  ],
  "nqz": [
    "DIRECT",
    "https://www.hltv.org/news/46121",
    "Value of a cohesive group",
    [
      "держимся вместе, не расходимся по одному",
      null
    ],
    [
      "спасибо за размен, командная игра",
      null
    ],
    [
      "всё нормально, командой дальше",
      null
    ]
  ],
  "poiii": [
    "DIRECT",
    "https://www.hltv.org/news/46126",
    "Testing progress against strong opposition",
    [
      "ещё один шанс показать свою игру",
      null
    ],
    [
      "хорошо, можем играть на таком уровне",
      null
    ],
    [
      "не проблема, учтём на будущее",
      null
    ]
  ],
  "blitz": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/45882",
    "Techno describes principal calling and local site communication",
    [
      "соберём информацию, потом выберем вариант",
      null
    ],
    [
      "размен хороший, связь держим",
      null
    ],
    [
      "ок, говори коротко по ситуации",
      null
    ]
  ],
  "b1ad3": [
    "DIRECT",
    "https://www.hltv.org/news/46131",
    "Mindset and avoiding complacency",
    [
      "по качеству решений смотрим, не на счёт",
      null
    ],
    [
      "полезный размен, сохраняем подход",
      null
    ],
    [
      "принял, важно исправить саму причину",
      null
    ]
  ],
  "jw": [
    "DIRECT",
    "https://www.hltv.org/news/44062",
    "Contributing to the team",
    [
      "надо приносить пользу друг другу, не по одному",
      null
    ],
    [
      "вот это нужная работа для команды",
      null
    ],
    [
      "нормально, дальше помогаем",
      null
    ]
  ],
  "guardian": [
    "DIRECT",
    "https://www.hltv.org/news/39306",
    "Giving players a chance in suitable roles",
    [
      "играем в удобных ролях, подстроимся",
      null
    ],
    [
      "хороший размен, нужная поддержка",
      null
    ],
    [
      "ничего, подберём вариант дальше",
      null
    ]
  ],
  "shox": [
    "REPORTED",
    "https://www.hltv.org/news/16239",
    "Video interview description: learning from mistakes, communication and calm",
    [
      "спокойно разберём момент, не спорим",
      null
    ],
    [
      "хорошая связка, сохраняем спокойствие",
      null
    ],
    [
      "всё норм, по инфе дальше",
      null
    ]
  ],
  "smooya": [
    "DIRECT",
    "https://www.hltv.org/news/25505",
    "Acknowledging personal ego and team issues",
    [
      "давайте каждый посмотрит на свои решения",
      null
    ],
    [
      "норм размен, полезно",
      null
    ],
    [
      "ладно, без лишних споров",
      null
    ]
  ],
  "olofmeister": [
    "DIRECT",
    "https://www.hltv.org/news/43960",
    "Enjoyment of CS and meaningful competition",
    [
      "ещё играем, не теряем удовольствие от катки",
      null
    ],
    [
      "классный размен, хорошая игра",
      null
    ],
    [
      "бывает, играем дальше спокойно",
      null
    ]
  ],
  "krimz": [
    "DIRECT",
    "https://www.hltv.org/news/40111",
    "Long-term experience through ups and downs",
    [
      "один раунд ничего не решает сам по себе",
      null
    ],
    [
      "стабильный размен, хорошо",
      null
    ],
    [
      "ок, спокойно следующий",
      null
    ]
  ],
  "shroud": [
    "OTHER_GAME",
    "https://www.dexerto.com/entertainment/shroud-explains-why-he-struggles-to-stream-competitive-games-1369190/",
    "Public discussion of competitive focus versus casual play in Valorant",
    [
      "не усложняем, играем на результат",
      null
    ],
    [
      "clean trade, хорошо",
      null
    ],
    [
      "all good, дальше",
      null
    ]
  ],
  "dyrachyo": [
    "OTHER_GAME",
    "https://legalbet.gg/news/dyrachyo-u-menya-est-odno-pravilo-esli-ya-ne-poluchayu-udovolstviya-ya-ne-igrayu/",
    "Dota interview: aggressive style and enjoyment with team support",
    [
      "да ладно, ещё кайфанём от катки",
      null
    ],
    [
      "хорош, вот так вместе и играем",
      null
    ],
    [
      "не парься, ещё катка идёт",
      null
    ]
  ],
  "ns": [
    "OTHER_GAME",
    "https://esports.ru/dota-2/news/ns-esli-v-cs2-mozhno-vyvezti-solo-to-v-dota-2-net/",
    "Commentary comparing team dependence in Dota and CS2",
    [
      "не рассчитываем только на одного человека",
      null
    ],
    [
      "вот полезное командное действие",
      null
    ],
    [
      "норм, дальше взаимодействуем",
      null
    ]
  ],
  "solo": [
    "OTHER_GAME",
    "https://esports.ru/dota-2/news/solo-rasskazal-o-svoej-roli-v-teamyandex/",
    "Dota interview on assembling a team and mixing experience levels",
    [
      "каждый может помочь, распределим задачи",
      null
    ],
    [
      "хорошо друг друга подстраховали",
      null
    ],
    [
      "принял, подстроимся как команда",
      null
    ]
  ],
  "cooman": [
    "OTHER_GAME",
    "https://www.cybersport.ru/amp/tags/dota-2/cooman-dal-sovet-rostislav-999-stroi-svoiu-igru-govori-svoim-sapportam-kak-khochesh-chtoby-oni-igrali",
    "Dota advice: ask teammates for help and communicate needs",
    [
      "если нужна помощь, говорим заранее",
      null
    ],
    [
      "спасибо, вот такая помощь нужна",
      null
    ],
    [
      "всё норм, скажи что тебе нужно",
      null
    ]
  ]
}
const ROLE_BANK := {
	"AWP":[["бережём закуп",null],["по таймингам аккуратнее",null],["не спешим с пиками",null],["сохраняем ресурсы",null],["по инфе следующий",null],["без лишнего риска",null],["точнее с позициями",null],["выбираем момент",null]],
	"IGL":[["согласуем вариант",null],["давайте конкретнее инфу",null],["каждый предложит если есть идея",null],["меняем подход если надо",null],["без лишних коллов",null],["соберём инфу сначала",null],["держим общий план",null],["по одной задаче за раз",null]],
	"ENTRY":[["вместе в контакт",null],["держим размены",null],["не пикаем по одному",null],["согласуем выход",null],["поддерживаем первый контакт",null],["выбираем момент для выхода",null],["не отрываемся друг от друга",null],["по флешке вместе",null]],
	"SUPPORT":[["помогаем гранатами",null],["держим связь",null],["не бросаем тиммейтов",null],["готовим размен",null],["по возможности прикрываем",null],["согласуем флешки",null],["делимся инфой",null],["играем друг от друга",null]],
	"RIFLER":[["аккуратнее по позициям",null],["держим темп",null],["внимательнее в контактах",null],["не теряем фокус",null],["играем по ситуации",null],["следующий отдельно",null],["без одиночных рисков",null],["точнее по инфе",null]]
}
const DELIVERY_BANK := [["ок, дальше",null],["собрались",null],["не зацикливаемся",null],["всё по игре",null],["некст",null],["работаем",null],["без суеты",null],["играем вместе",null]]
const PARTY_BANK := [["всё нормально",null],["бывает",null],["не парься",null],["принял",null],["окей",null],["норм",null],["без проблем",null],["ничего страшного",null]]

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
	var row: Array=Batch16.PACKS.get(handle,Batch15.PACKS.get(handle,Batch14.PACKS.get(handle,Batch13.PACKS.get(handle,Batch12.PACKS.get(handle,Batch11.PACKS.get(handle,PACKS.get(handle,[])))))))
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
			words=Speech._add(Speech._format(["{name}, хороший размен"],name,{}),[words["ru"],words["en"]])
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
			var words := Speech._format([str(pair[0])+", {name}",str(pair[0])+", {name}"],name,{})
			return Persona._cadence(words,voice,name,channel,topic,rng,same_party)
	return Social.reply(voice,topic,channel,name,rng,same_party,same_side)
