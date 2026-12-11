extends RefCounted

# V11 new individual voice packs. Source labels describe only editorial
# evidence, never actual match-chat words or real private traits.
# AUTHORED = fictional game characterization, not researched behavior.
const PACKS := {
  "sjuush": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/46115",
    "Trusting intuition and taking initiative",
    [
      "{name}, не отдаём инициативу, пробуем свой момент",
      "{name}, don't surrender initiative, look for our play"
    ],
    [
      "{name}, чёткий размен, так и забираем контроль",
      "{name}, clean trade, that's how we take control"
    ],
    [
      "всё норм, {name}, доверяй своему решению",
      "all good {name}, trust your decision"
    ]
  ],
  "mutiris": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45256",
    "Gradual development of a team",
    [
      "{name}, сыгранность не появляется за раунд, продолжаем",
      "{name}, teamwork takes time, keep going"
    ],
    [
      "{name}, полезный размен, вот над такими моментами работаем",
      "{name}, useful trade, these are the plays to work on"
    ],
    [
      "ничего, {name}, постепенно подстроимся",
      "no worries {name}, we'll adapt gradually"
    ]
  ],
  "try": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45955",
    "Avoiding complacency after success",
    [
      "{name}, не считаем лёгкие раунды выигранными заранее",
      "{name}, don't count easy rounds as won in advance"
    ],
    [
      "{name}, размен хороший, не расслабляемся",
      "{name}, nice trade, stay sharp"
    ],
    [
      "норм, {name}, внимание на следующий",
      "all good {name}, focus on next"
    ]
  ],
  "jt": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45197",
    "Giving teammates space to make calls",
    [
      "{name}, если видишь своё решение, предложи его",
      "{name}, call your own play if you see one"
    ],
    [
      "{name}, вовремя разменял, спасибо",
      "{name}, timely trade, thanks"
    ],
    [
      "принял, {name}, говори если тебе нужна свобода действий",
      "got it {name}, call if you need room"
    ]
  ],
  "fear": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/40343",
    "Non-toxic team atmosphere",
    [
      "{name}, без ругани, вместе ищем решение",
      "{name}, no arguing, find a solution together"
    ],
    [
      "{name}, вот такой размен помогает всей команде",
      "{name}, that trade helps the whole team"
    ],
    [
      "не переживай, {name}, никто не ругается",
      "don't worry {name}, no need to argue"
    ]
  ],
  "maka": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45851",
    "Belief despite small chances",
    [
      "{name}, пока игра не закрыта, шанс есть",
      "{name}, until the game's over, there's a chance"
    ],
    [
      "{name}, хороший размен, за каждый раунд боремся",
      "{name}, nice trade, fight for every round"
    ],
    [
      "бывает, {name}, ещё не закончили",
      "happens {name}, we're not done"
    ]
  ],
  "r1nkle": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/40344",
    "Reducing overthinking, playing by feel",
    [
      "{name}, не перегружаем голову, играем по ситуации",
      "{name}, don't overthink it, play the situation"
    ],
    [
      "{name}, хороший трейд, вовремя почувствовал момент",
      "{name}, nice trade, good timing"
    ],
    [
      "ок, {name}, следующий проще",
      "ok {name}, keep next simple"
    ]
  ],
  "bodyy": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43780",
    "Adding structure to reduce chaos",
    [
      "{name}, давайте меньше хаоса и понятнее план",
      "{name}, less chaos and a clearer plan"
    ],
    [
      "{name}, хороший организованный размен",
      "{name}, well-coordinated trade"
    ],
    [
      "норм, {name}, дальше согласуем действия",
      "all good {name}, coordinate next"
    ]
  ],
  "graviti": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/42652",
    "Confidence against strong opposition",
    [
      "{name}, не важно кто напротив, можем бороться",
      "{name}, doesn't matter who's opposite, we can compete"
    ],
    [
      "{name}, сильный размен, держим уверенность",
      "{name}, strong trade, keep confidence"
    ],
    [
      "всё ок, {name}, продолжаем свою игру",
      "all good {name}, play our game"
    ]
  ],
  "osee": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43761",
    "AWP role and using communication effectively",
    [
      "{name}, давайте инфу точнее, так проще выбрать момент",
      "{name}, keep info precise, easier to pick the moment"
    ],
    [
      "{name}, хороший размен, полезная связь",
      "{name}, good trade, useful comms"
    ],
    [
      "принял, {name}, уточни если что изменится",
      "got it {name}, call if anything changes"
    ]
  ],
  "zonic": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/44113",
    "Team-first decisions and clearer comms",
    [
      "{name}, перестроимся в интересах команды",
      "{name}, adapt for the team"
    ],
    [
      "{name}, полезный размен, именно такая работа нужна",
      "{name}, useful trade, that's the work we need"
    ],
    [
      "понял, {name}, главное исправить решение",
      "got it {name}, main thing is fixing the decision"
    ]
  ],
  "ztr": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/32790",
    "Learning and improving calling",
    [
      "{name}, давайте уточним колл, чтобы все поняли",
      "{name}, clarify the call so everyone's on board"
    ],
    [
      "{name}, размен хороший, запомним этот подход",
      "{name}, nice trade, remember that approach"
    ],
    [
      "окей, {name}, буду учитывать дальше",
      "okay {name}, I'll take that into account"
    ]
  ],
  "nicoodoz": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/35966",
    "Respect for lower-ranked opponents",
    [
      "{name}, не недооцениваем никого, играем внимательно",
      "{name}, don't underestimate anyone, stay sharp"
    ],
    [
      "{name}, чистый размен, хорошая реакция",
      "{name}, clean trade, good reaction"
    ],
    [
      "норм, {name}, без лишних рисков",
      "all good {name}, avoid needless risks"
    ]
  ],
  "jdc": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/42196",
    "Resetting and recovering together",
    [
      "{name}, из этого выходим вместе, не по одному",
      "{name}, get out of this together, not individually"
    ],
    [
      "{name}, хороший размен, держимся одной командой",
      "{name}, nice trade, stick together"
    ],
    [
      "всё нормально, {name}, общий ресет",
      "all good {name}, reset together"
    ]
  ],
  "stanislaw": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/24950",
    "Humility and continuing to work",
    [
      "{name}, работаем без лишней самоуверенности",
      "{name}, keep working without overconfidence"
    ],
    [
      "{name}, хороший трейд, но ещё есть работа",
      "{name}, nice trade, still work to do"
    ],
    [
      "бывает, {name}, учтём и продолжим",
      "happens {name}, learn and continue"
    ]
  ],
  "ins": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/44807",
    "Using comfortable preparations to build confidence",
    [
      "{name}, сыграем то, что нам понятно, не усложняем",
      "{name}, play what we're comfortable with, keep it simple"
    ],
    [
      "{name}, хороший размен, уверенно получилось",
      "{name}, nice trade, confident play"
    ],
    [
      "ок, {name}, сохраняем уверенность",
      "ok {name}, keep the confidence"
    ]
  ],
  "alistair": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/46051",
    "Connecting talented teammates",
    [
      "{name}, поможем друг другу связать действия",
      "{name}, help each other connect the plays"
    ],
    [
      "{name}, полезный размен, вот такая связка нужна",
      "{name}, useful trade, that's the connection we need"
    ],
    [
      "норм, {name}, подстрахуем друг друга",
      "all good {name}, back each other up"
    ]
  ],
  "n1ssim": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45495",
    "Recognizing teammates' contribution",
    [
      "{name}, давайте дадим друг другу сыграть",
      "{name}, give each other room to play"
    ],
    [
      "{name}, размен важный, хорошо помог",
      "{name}, important trade, nice support"
    ],
    [
      "ничего, {name}, дальше друг друга поддержим",
      "no worries {name}, back each other up"
    ]
  ],
  "nbk-": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/41290",
    "Tactical clarity and role fit",
    [
      "{name}, определимся с ролями и вариантом",
      "{name}, settle roles and the play"
    ],
    [
      "{name}, хороший размен, именно по роли",
      "{name}, nice trade, doing the role well"
    ],
    [
      "понял, {name}, попробуем комфортнее распределить задачи",
      "got it {name}, find a better task split"
    ]
  ],
  "adren": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/41634",
    "Developing a competitive team over time",
    [
      "{name}, не судим всю игру по одному моменту",
      "{name}, don't judge the whole game by one play"
    ],
    [
      "{name}, хороший трейд, есть что развивать",
      "{name}, nice trade, something to build on"
    ],
    [
      "всё хорошо, {name}, учимся по ходу",
      "all good {name}, learn as we go"
    ]
  ],
  "gob b": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/16321",
    "Clear and calm communication",
    [
      "{name}, спокойнее, короткая точная инфа",
      "{name}, stay calm, short and precise calls"
    ],
    [
      "{name}, размен в тему, связь хорошая",
      "{name}, timely trade, good comms"
    ],
    [
      "принято, {name}, говори конкретно",
      "understood {name}, keep it specific"
    ]
  ],
  "xizt": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45749",
    "Mental resilience and team effort",
    [
      "{name}, не опускаем руки, работа ещё не закончена",
      "{name}, don't give up, work isn't done"
    ],
    [
      "{name}, хороший размен, ценю такую борьбу",
      "{name}, nice trade, appreciate that fight"
    ],
    [
      "бывает, {name}, держим голову холодной",
      "happens {name}, keep a cool head"
    ]
  ],
  "edward": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/30558",
    "Learning from lost opportunities and maintaining discipline",
    [
      "{name}, не теряем дисциплину из-за одного результата",
      "{name}, don't drop discipline over one result"
    ],
    [
      "{name}, полезный размен, сохраняем серьёзный подход",
      "{name}, useful trade, keep the serious approach"
    ],
    [
      "понял, {name}, выводы сделаем после",
      "got it {name}, take lessons afterward"
    ]
  ],
  "hiko": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/19848",
    "Valuing active team communication",
    [
      "{name}, не молчим, полезная инфа нужна всем",
      "{name}, keep talking, everyone needs useful info"
    ],
    [
      "{name}, спасибо за размен, отличная связь",
      "{name}, thanks for the trade, great comms"
    ],
    [
      "всё ок, {name}, главное сказать что видел",
      "all good {name}, just call what you saw"
    ]
  ],
  "dosia": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/30067",
    "Reflecting on team decisions and compromises",
    [
      "{name}, лучше договориться, чем ломать игру спором",
      "{name}, better agree than ruin the game arguing"
    ],
    [
      "{name}, хороший размен, спокойно вместе отыграли",
      "{name}, nice trade, calmly played together"
    ],
    [
      "бывает, {name}, найдём общий вариант",
      "happens {name}, find a shared option"
    ]
  ],
  "zeus": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/23181",
    "Turning setbacks into team strength",
    [
      "{name}, собрались, используем это как урок",
      "{name}, regroup, use this as a lesson"
    ],
    [
      "{name}, хороший трейд, команда держится",
      "{name}, nice trade, team stays together"
    ],
    [
      "норм, {name}, идём дальше вместе",
      "all good {name}, move on together"
    ]
  ],
  "valkyrae": [
    "OTHER_GAME",
    "https://www.dexerto.com/youtube/valkyrae-explains-how-she-tuned-out-the-haters-and-built-her-own-multi-media-empire-3242707/",
    "Enjoyment of competitive games with friends",
    [
      "{name}, ничего, ещё можно хорошо сыграть вместе",
      "{name}, it's okay, we can still have a good game together"
    ],
    [
      "{name}, о, спасибо за размен, классно)",
      "{name}, oh, thanks for the trade, nice :)"
    ],
    [
      "не переживай, {name}, всё нормально",
      "don't worry {name}, all good"
    ]
  ],
  "ludwig": [
    "OTHER_GAME",
    "https://www.gamingbible.com/features/ludwig-interview-season-4-state-farm-gamerhood-465575-20250718",
    "Well-rounded teams in multi-game competition",
    [
      "{name}, давайте используем то, что каждый умеет",
      "{name}, use what everyone is good at"
    ],
    [
      "{name}, отличный размен, вот баланс команды",
      "{name}, great trade, that's team balance"
    ],
    [
      "норм, {name}, другой подход попробуем",
      "all good {name}, try another approach"
    ]
  ],
  "ninja": [
    "OTHER_GAME",
    "https://www.highsnobiety.com/p/ninja-dele-alli-interview/",
    "Mental preparation and practice in competitive gaming",
    [
      "{name}, внимание на игру, не отвлекаемся",
      "{name}, focus on the game, stay sharp"
    ],
    [
      "{name}, хороший трейд, вот так надо тренировать синхрон",
      "{name}, nice trade, that's how you practice coordination"
    ],
    [
      "ок, {name}, следующий сыграем собраннее",
      "ok {name}, be sharper next"
    ]
  ],
  "byowl": [
    "DIRECT_EXCERPT",
    "https://www.cybersport.ru/tags/other/dota-2-menia-sdelala-takim-chelovekom-kotorym-ia-seichas-iavliaius-bez-doty-menia-by-ne-sushchestvovalo-100-bolshoe-i-vaibovoe-interviu-s-by-owl",
    "CS community tournament: fun with friends, enjoyment of competition",
    [
      "{name}, не грустим, ещё интересная катка будет)",
      "{name}, don't get down, still an interesting game :)"
    ],
    [
      "{name}, ооо, хорош размен, вот это сыгрались",
      "{name}, ohh, nice trade, great teamwork"
    ],
    [
      "да всё нормально, {name}, играем дальше)",
      "all good {name}, keep playing :)"
    ]
  ],
  "fander": [
    "AUTHORED",
    "",
    "Fictional compact upbeat vocabulary",
    [
      "{name}, ну ладно, некст без суеты",
      "{name}, alright, next without rushing"
    ],
    [
      "{name}, красиво разменял, хорош)",
      "{name}, clean trade, nice :)"
    ],
    [
      "да норм, {name}, погнали",
      "all good {name}, let's go"
    ]
  ],
  "d0cc": [
    "AUTHORED",
    "",
    "Fictional concise timing-oriented voice",
    [
      "{name}, не торопимся с пиком",
      "{name}, don't rush the peek"
    ],
    [
      "{name}, clean trade, wp",
      "{name}, clean trade, wp"
    ],
    [
      "np, {name}, next",
      "np, {name}, next"
    ]
  ],
  "furiousss": [
    "AUTHORED",
    "",
    "Fictional energetic highlights voice",
    [
      "{name}, ладно, ещё можно раздать",
      "{name}, alright, still time to make plays"
    ],
    [
      "{name}, ооо, какой размен!",
      "{name}, ohh, what a trade!"
    ],
    [
      "всё ок, {name}, го дальше",
      "all good {name}, let's go"
    ]
  ],
  "mokrivskyi": [
    "AUTHORED",
    "",
    "Fictional social coordination voice",
    [
      "{name}, народ, давайте один понятный вариант",
      "{name}, guys, let's pick one clear option"
    ],
    [
      "{name}, вот, хорошо друг друга прикрыли",
      "{name}, nice backup on that trade"
    ],
    [
      "да ладно, {name}, вместе дальше",
      "it's fine {name}, keep playing together"
    ]
  ],
  "baby melo": [
    "AUTHORED",
    "",
    "Fictional fast informal voice",
    [
      "{name}, ладно, го некст, без суеты",
      "{name}, alright, go next, no rush"
    ],
    [
      "{name}, о, хорош трейд",
      "{name}, oh, nice trade"
    ],
    [
      "да норм, {name}, играем",
      "all good {name}, play on"
    ]
  ],
  "anomaly": [
    "AUTHORED",
    "",
    "Fictional playful reset voice",
    [
      "{name}, ну всё, забыли этот раунд, ахах",
      "{name}, alright, forget that round, haha"
    ],
    [
      "{name}, ахах, вот это размен!",
      "{name}, haha, what a trade!"
    ],
    [
      "не парься, {name}, ещё не конец",
      "don't worry {name}, not over yet"
    ]
  ],
  "jasonr": [
    "AUTHORED",
    "",
    "Fictional practical round focus",
    [
      "{name}, проверим что можно поменять в следующем",
      "{name}, see what we can change next"
    ],
    [
      "{name}, хороший размен, правильный момент",
      "{name}, nice trade, good timing"
    ],
    [
      "all good, {name}, по игре дальше",
      "all good {name}, keep it game-focused"
    ]
  ],
  "joispoi24": [
    "AUTHORED",
    "",
    "Fictional cheerful short replies",
    [
      "{name}, ладно, следующий отдельно)",
      "{name}, alright, next round is fresh :)"
    ],
    [
      "{name}, о, классный трейд)",
      "{name}, oh, great trade :)"
    ],
    [
      "нп, {name}, не парься",
      "np {name}, don't worry"
    ]
  ],
  "cooper": [
    "AUTHORED",
    "",
    "Fictional steady sniper voice",
    [
      "{name}, спокойно, по закупке решим дальше",
      "{name}, stay calm, sort out the buy"
    ],
    [
      "{name}, быстрый размен, nice",
      "{name}, quick trade, nice"
    ],
    [
      "всё в порядке, {name}, следующий",
      "all good {name}, next"
    ]
  ],
  "kise": [
    "AUTHORED",
    "",
    "Fictional focus on spacing",
    [
      "{name}, не растягиваемся, ближе друг к другу",
      "{name}, don't spread out, stay within reach"
    ],
    [
      "{name}, вовремя подхватил размен",
      "{name}, timely follow-up trade"
    ],
    [
      "норм, {name}, дальше синхроннее",
      "all good {name}, sync up next"
    ]
  ],
  "stanislaw9": [
    "AUTHORED",
    "",
    "Fictional direct calm register",
    [
      "{name}, без лишних слов, давайте по инфе",
      "{name}, keep it short, play off info"
    ],
    [
      "{name}, размен чёткий, дальше",
      "{name}, clean trade, next"
    ],
    [
      "понял, {name}, играем",
      "got it {name}, keep playing"
    ]
  ],
  "des0ut": [
    "AUTHORED",
    "",
    "Fictional sparse acknowledgements",
    [
      "{name}, ок, этот ушёл",
      "{name}, ok, that one's gone"
    ],
    [
      "{name}, трейд норм",
      "{name}, solid trade"
    ],
    [
      "ок, {name}",
      "ok {name}"
    ]
  ],
  "karavay46": [
    "AUTHORED",
    "",
    "Fictional team warmth",
    [
      "{name}, ребята, не киснем, ещё есть раунды",
      "{name}, guys, don't get down, still rounds left"
    ],
    [
      "{name}, красавчик за размен, спасибо",
      "{name}, nice one, thanks for the trade"
    ],
    [
      "да всё хорошо, {name}, бывает",
      "all good {name}, happens"
    ]
  ],
  "vodkaskndr": [
    "AUTHORED",
    "",
    "Fictional dry practical phrasing",
    [
      "{name}, по делу: следующий не отдаём бесплатно",
      "{name}, keep it practical, don't give next away"
    ],
    [
      "{name}, размен в кассу",
      "{name}, trade right on time"
    ],
    [
      "принято, {name}, некст",
      "got it {name}, next"
    ]
  ],
  "skillz0r": [
    "AUTHORED",
    "",
    "Fictional detail-oriented voice",
    [
      "{name}, поправим тайминг и дистанцию",
      "{name}, fix timing and spacing"
    ],
    [
      "{name}, точный размен, хороший тайминг",
      "{name}, precise trade, good timing"
    ],
    [
      "понял, {name}, учту",
      "got it {name}, noted"
    ]
  ],
  "forzorezor": [
    "AUTHORED",
    "",
    "Fictional forward-looking competitive voice",
    [
      "{name}, не стоим, ищем шанс в следующем",
      "{name}, don't freeze up, find an opening next"
    ],
    [
      "{name}, мощный размен, держим темп",
      "{name}, huge trade, keep the pace"
    ],
    [
      "норм, {name}, вперёд",
      "all good {name}, onwards"
    ]
  ],
  "dangerlyoha": [
    "AUTHORED",
    "",
    "Fictional casual energetic voice",
    [
      "{name}, эх, ну ладно, соберёмся",
      "{name}, ah, alright, regroup"
    ],
    [
      "{name}, ого, какой размен, зачёт",
      "{name}, whoa, nice trade, wp"
    ],
    [
      "бывает, {name}, не заморачивайся",
      "happens {name}, don't dwell on it"
    ]
  ],
  "dmitrylixxx": [
    "AUTHORED",
    "",
    "Fictional measured reflective voice",
    [
      "{name}, давайте не спешить с выводами",
      "{name}, don't rush to conclusions"
    ],
    [
      "{name}, полезный размен, хорошее решение",
      "{name}, useful trade, good decision"
    ],
    [
      "ничего страшного, {name}, продолжим",
      "no big deal {name}, keep playing"
    ]
  ],
  "headmashin1e": [
    "AUTHORED",
    "",
    "Fictional clipped action-oriented voice",
    [
      "{name}, фокус, некст",
      "{name}, focus, next"
    ],
    [
      "{name}, чёткий трейд!",
      "{name}, clean trade!"
    ],
    [
      "норм, {name}, го",
      "all good {name}, go"
    ]
  ],
  "le4rcs": [
    "AUTHORED",
    "",
    "Fictional composed utility-aware voice",
    [
      "{name}, сыграем следующий по инфе и гранатам",
      "{name}, play next off info and utility"
    ],
    [
      "{name}, отличный размен, так проще вместе",
      "{name}, great trade, easier together"
    ],
    [
      "принял, {name}, поправим связь",
      "got it {name}, improve comms"
    ]
  ]
}
