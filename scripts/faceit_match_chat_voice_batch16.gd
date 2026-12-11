extends RefCounted

# V16 original fictional match dialogue. Evidence labels apply only to source themes.
# AUTHORED has no behavioral source. No private personality or real quote claims.
const PACKS := {
  "frontsiderr": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, по первому контакту вместе, не отрываемся",
      "{name}, take first contact together, stay close"
    ],
    [
      "{name}, чётко подхватил размен",
      "{name}, clean follow-up trade"
    ],
    [
      "{name}, норм, держим дистанцию",
      "{name}, all good, keep spacing"
    ]
  ],
  "spavaqu": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, следующий без спешки, сначала инфа",
      "{name}, next without rushing, info first"
    ],
    [
      "{name}, размен в нужную секунду",
      "{name}, trade at the right second"
    ],
    [
      "{name}, понял, не суетимся",
      "{name}, got it, no rush"
    ]
  ],
  "suonko": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не надо всё исправлять одним раундом",
      "{name}, no need to fix everything in one round"
    ],
    [
      "{name}, хороший трейд, уже лучше",
      "{name}, nice trade, that's better"
    ],
    [
      "{name}, бывает, по шагам",
      "{name}, happens, step by step"
    ]
  ],
  "cairne": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, если старый вариант не идёт, поменяем темп",
      "{name}, change the pace if the old play fails"
    ],
    [
      "{name}, размен чёткий, вовремя подстроился",
      "{name}, clean trade, adapted on time"
    ],
    [
      "{name}, ок, сыграем иначе",
      "{name}, ok, try differently"
    ]
  ],
  "dawy": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, собрались, по игре дальше, без разговоров",
      "{name}, regroup, focus on the game, less talk"
    ],
    [
      "{name}, трейд в точку",
      "{name}, spot-on trade"
    ],
    [
      "{name}, принял, некст",
      "{name}, got it, next"
    ]
  ],
  "flierax": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, выберем момент для выхода, не по одному",
      "{name}, pick an entry timing, not one by one"
    ],
    [
      "{name}, сильный трейд, поддержал контакт",
      "{name}, strong trade, backed up the fight"
    ],
    [
      "{name}, норм, дальше вместе",
      "{name}, all good, next together"
    ]
  ],
  "onic": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не паникуем, один понятный колл",
      "{name}, no panic, one clear call"
    ],
    [
      "{name}, размен полезный, спасибо за связь",
      "{name}, useful trade, thanks for comms"
    ],
    [
      "{name}, понял, уточним решение",
      "{name}, got it, clarify the play"
    ]
  ],
  "zerrofix": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, по деталям поправим, не ломаем весь план",
      "{name}, fix the details, keep the plan"
    ],
    [
      "{name}, точный трейд, хорошо",
      "{name}, precise trade, nice"
    ],
    [
      "{name}, окей, учтём этот момент",
      "{name}, okay, account for that play"
    ]
  ],
  "doc": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, сначала закуп и позиции, потом решаем",
      "{name}, buy and positions first, then decide"
    ],
    [
      "{name}, надёжный размен, хорош",
      "{name}, reliable trade, nice"
    ],
    [
      "{name}, принято, бережём ресурсы",
      "{name}, understood, preserve resources"
    ]
  ],
  "gafolo": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, держим голову холодной, ещё есть раунды",
      "{name}, keep a cool head, rounds left"
    ],
    [
      "{name}, чистый размен, спокойно отыграл",
      "{name}, clean trade, composed play"
    ],
    [
      "{name}, всё ок, выберем шанс",
      "{name}, all good, pick a chance"
    ]
  ],
  "koala": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давайте чуть ближе друг к другу, проще разменять",
      "{name}, stay closer, easier to trade"
    ],
    [
      "{name}, спасибо за размен, подстраховал",
      "{name}, thanks for the trade, good backup"
    ],
    [
      "{name}, ничего, дальше прикроем",
      "{name}, no worries, cover next"
    ]
  ],
  "maxxkor": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, следующий точнее по инфе, без лишних пиков",
      "{name}, more precise info next, no needless peeks"
    ],
    [
      "{name}, трейд грамотный, по делу",
      "{name}, smart trade, useful"
    ],
    [
      "{name}, понял, поправим позицию",
      "{name}, got it, adjust position"
    ]
  ],
  "rdnzao": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ещё можно набрать темп, идём вместе",
      "{name}, still time to build momentum, go together"
    ],
    [
      "{name}, вот это размен, держим ритм",
      "{name}, great trade, keep the rhythm"
    ],
    [
      "{name}, да норм, погнали",
      "{name}, all good, let's go"
    ]
  ],
  "spooke": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/42774/lambert-spooke-can-be-a-really-insane-star-player",
    "Lambert describes taking responsibility for calls and site entries",
    [
      "{name}, если видишь окно для выхода, предложи, поддержим",
      "{name}, call an opening if you see one, we'll support"
    ],
    [
      "{name}, отличный трейд, вот это инициатива",
      "{name}, great trade, that's initiative"
    ],
    [
      "{name}, норм, вместе придумаем выход",
      "{name}, all good, work out an entry together"
    ]
  ],
  "icy": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, без лишнего риска, выбираем удобный пик",
      "{name}, avoid needless risk, pick a good peek"
    ],
    [
      "{name}, чистый трейд, nice",
      "{name}, clean trade, nice"
    ],
    [
      "{name}, ок, не спешим",
      "{name}, ok, no rush"
    ]
  ],
  "to0ro": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, проверим расстояние, чтобы не остаться одному",
      "{name}, check spacing so nobody gets isolated"
    ],
    [
      "{name}, хороший размен, держим связку",
      "{name}, nice trade, keep the connection"
    ],
    [
      "{name}, бывает, подстроимся",
      "{name}, happens, adapt"
    ]
  ],
  "kl1m": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, следующий отдельно, этот уже ушёл",
      "{name}, next is fresh, that one's gone"
    ],
    [
      "{name}, размен зачёт, работаем",
      "{name}, solid trade, keep working"
    ],
    [
      "{name}, ок, дальше",
      "{name}, ok, next"
    ]
  ],
  "h1te": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, плотнее по таймингу, без разрозненных действий",
      "{name}, tighter timing, no disconnected plays"
    ],
    [
      "{name}, точно разменял, вовремя",
      "{name}, precise trade, on time"
    ],
    [
      "{name}, принял, синхроннее",
      "{name}, got it, sync up"
    ]
  ],
  "masval": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не спорим о прошлом, выберем вариант",
      "{name}, don't argue about the past, pick a play"
    ],
    [
      "{name}, полезный трейд, хорошая реакция",
      "{name}, useful trade, good reaction"
    ],
    [
      "{name}, понял, по фактам",
      "{name}, got it, stick to facts"
    ]
  ],
  "sfade8": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не сбавляем уверенность, ещё игра идёт",
      "{name}, keep confidence, game is still on"
    ],
    [
      "{name}, о, какой размен, хорош",
      "{name}, oh, what a trade, nice"
    ],
    [
      "{name}, норм, не зависаем",
      "{name}, all good, don't dwell"
    ]
  ],
  "sstinix": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, фокус на следующую задачу, без суеты",
      "{name}, focus on the next task, no rush"
    ],
    [
      "{name}, размен чёткий, wp",
      "{name}, clean trade, wp"
    ],
    [
      "{name}, окей, учтём",
      "{name}, okay, noted"
    ]
  ],
  "tenzy": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, го следующий вместе, не пикаем по одному",
      "{name}, go next together, no solo peeks"
    ],
    [
      "{name}, мощный трейд, поддержал темп",
      "{name}, huge trade, kept the pace"
    ],
    [
      "{name}, да норм, следующий",
      "{name}, all good, next"
    ]
  ],
  "mag1k3y": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, сначала соберём инфу, потом что-то меняем",
      "{name}, collect info first, then adjust"
    ],
    [
      "{name}, точный размен, хороший тайминг",
      "{name}, precise trade, good timing"
    ],
    [
      "{name}, понял, посмотрим по ситуации",
      "{name}, got it, adapt as we go"
    ]
  ],
  "sdaim": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не перегружаем голову, одна задача",
      "{name}, don't overthink, one task"
    ],
    [
      "{name}, чисто разменял, хорош",
      "{name}, clean trade, nice"
    ],
    [
      "{name}, ок, проще дальше",
      "{name}, ok, simpler next"
    ]
  ],
  "sellter": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давайте вернём контроль, не форсируем",
      "{name}, regain control, don't force it"
    ],
    [
      "{name}, размен полезный, вовремя",
      "{name}, useful trade, on time"
    ],
    [
      "{name}, принято, без лишнего риска",
      "{name}, understood, avoid needless risk"
    ]
  ],
  "tex1y": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, поправим исполнение на следующий",
      "{name}, sharper execution next"
    ],
    [
      "{name}, трейд хорош, чётко",
      "{name}, nice trade, clean"
    ],
    [
      "{name}, норм, внимательнее",
      "{name}, all good, stay sharp"
    ]
  ],
  "yiksrezo": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не зависаем на одном, ещё есть шанс",
      "{name}, don't dwell on one round, still a chance"
    ],
    [
      "{name}, вот это размен, сильно",
      "{name}, what a trade, huge"
    ],
    [
      "{name}, да всё ок, погнали",
      "{name}, all good, let's go"
    ]
  ],
  "childking": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, держимся вместе, этот раунд не весь матч",
      "{name}, stick together, one round isn't the match"
    ],
    [
      "{name}, отличный размен, вот так проще",
      "{name}, great trade, easier together"
    ],
    [
      "{name}, не переживай, продолжим",
      "{name}, don't worry, keep playing"
    ]
  ],
  "l1hang": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, аккуратнее с позициями, следующий по инфе",
      "{name}, watch positioning, next off info"
    ],
    [
      "{name}, размен надёжный, спасибо",
      "{name}, reliable trade, thanks"
    ],
    [
      "{name}, понял, держим связь",
      "{name}, got it, keep comms up"
    ]
  ],
  "marek": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, согласуем кто что делает, без лишней путаницы",
      "{name}, agree on tasks, no extra confusion"
    ],
    [
      "{name}, грамотный трейд, всё понятно",
      "{name}, smart trade, good coordination"
    ],
    [
      "{name}, окей, уточним план",
      "{name}, okay, clarify the plan"
    ]
  ],
  "summer": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/17312/tyloo-sign-attacker",
    "Interview: defeats motivate identifying problems and improving",
    [
      "{name}, поражение — повод поправить ошибки, а не бросать игру",
      "{name}, a setback means fix mistakes, not give up"
    ],
    [
      "{name}, размен полезный, запомним этот подход",
      "{name}, useful trade, remember that approach"
    ],
    [
      "{name}, бывает, найдём проблему и исправим",
      "{name}, happens, find the issue and fix it"
    ]
  ],
  "attacker": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/45504/zhoking-in-china-the-player-pool-is-indeed-too-small-this-might-make-the-players-in-our-team-have-a-sense-of-security",
    "zhokiNg describes disciplinary focus in coaching",
    [
      "{name}, внимание на работу, не расслабляемся из-за счёта",
      "{name}, focus on the work, don't relax because of the score"
    ],
    [
      "{name}, хороший трейд, держим качество",
      "{name}, nice trade, keep the quality"
    ],
    [
      "{name}, принято, соберёмся на следующий",
      "{name}, understood, focus on next"
    ]
  ],
  "jee": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/42479/jee-well-be-confident-no-matter-who-we-face",
    "Interview: confidence, enjoyment and taking responsibility for mistakes",
    [
      "{name}, без оправданий, ещё можем показать себя!",
      "{name}, no excuses, still time to show what we can do!"
    ],
    [
      "{name}, ого, отличный размен, спасибо!",
      "{name}, wow, great trade, thanks!"
    ],
    [
      "{name}, всё ок, сильнее сыграем следующий",
      "{name}, all good, play next stronger"
    ]
  ],
  "moseyuh": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не ломаем свой ритм, аккуратно следующий",
      "{name}, keep our rhythm, careful next"
    ],
    [
      "{name}, чистый размен, хорошо подхватил",
      "{name}, clean trade, good follow-up"
    ],
    [
      "{name}, норм, сохраняем фокус",
      "{name}, all good, stay focused"
    ]
  ],
  "beccie": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, один неудачный раунд не отменяет всю работу",
      "{name}, one bad round doesn't undo the work"
    ],
    [
      "{name}, спасибо за трейд, полезная помощь",
      "{name}, thanks for the trade, useful help"
    ],
    [
      "{name}, ничего, продолжим вместе",
      "{name}, no worries, keep going together"
    ]
  ],
  "cabbi": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, выберем понятный вариант, не усложняем",
      "{name}, pick a clear option, keep it simple"
    ],
    [
      "{name}, размен в тему, хорошая связка",
      "{name}, timely trade, good coordination"
    ],
    [
      "{name}, принял, договоримся заранее",
      "{name}, got it, agree beforehand"
    ]
  ],
  "mistr": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не надо сразу отыгрывать всё, спокойно",
      "{name}, don't try to win it all back at once, steady"
    ],
    [
      "{name}, хороший трейд, момент поймал",
      "{name}, nice trade, caught the timing"
    ],
    [
      "{name}, ок, дождёмся шанса",
      "{name}, ok, wait for a chance"
    ]
  ],
  "huasopeek": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, по первому контакту подстрахуем, вместе",
      "{name}, back up first contact, together"
    ],
    [
      "{name}, отличный размен, вот так и давим",
      "{name}, great trade, that's how to pressure"
    ],
    [
      "{name}, норм, дальше с поддержкой",
      "{name}, all good, support next"
    ]
  ],
  "levi": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, по одному моменту исправим, без паники",
      "{name}, fix one play at a time, no panic"
    ],
    [
      "{name}, точный трейд, сохраняем темп",
      "{name}, precise trade, keep the pace"
    ],
    [
      "{name}, окей, шаг за шагом",
      "{name}, okay, step by step"
    ]
  ],
  "urban0": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не застреваем на старом решении, ищем другое",
      "{name}, don't get stuck on the old call, find another"
    ],
    [
      "{name}, размен грамотный, подстроился",
      "{name}, smart trade, good adaptation"
    ],
    [
      "{name}, понял, сменим подход",
      "{name}, got it, adjust approach"
    ]
  ],
  "flayy": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ещё не конец, фокус на следующий контакт",
      "{name}, not over yet, focus on next fight"
    ],
    [
      "{name}, вот это трейд, мощно",
      "{name}, that's a trade, huge"
    ],
    [
      "{name}, да норм, играем",
      "{name}, all good, play on"
    ]
  ],
  "qlocuu": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, сначала точная инфа, без кучи голосов",
      "{name}, precise info first, not too many voices"
    ],
    [
      "{name}, хороший размен, связь есть",
      "{name}, nice trade, good comms"
    ],
    [
      "{name}, принято, коротко по делу",
      "{name}, understood, keep it brief"
    ]
  ],
  "sobol": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, попробуем сыграть от сильных сторон друг друга",
      "{name}, play off each other's strengths"
    ],
    [
      "{name}, полезный трейд, спасибо за помощь",
      "{name}, useful trade, thanks for helping"
    ],
    [
      "{name}, бывает, вместе поправим",
      "{name}, happens, fix it together"
    ]
  ],
  "clax": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не даём им бесплатный следующий, соберёмся",
      "{name}, don't give them next for free, regroup"
    ],
    [
      "{name}, чёткий размен, дальше",
      "{name}, clean trade, next"
    ],
    [
      "{name}, норм, по игре",
      "{name}, all good, keep playing"
    ]
  ],
  "danistzz": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, проверим что не сработало, один вывод на следующий",
      "{name}, check what failed, one lesson for next"
    ],
    [
      "{name}, размен в нужный момент, отлично",
      "{name}, trade at the right moment, great"
    ],
    [
      "{name}, понял, учтём",
      "{name}, got it, noted"
    ]
  ],
  "norwi": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давайте один вариант, все его понимают",
      "{name}, one option everyone understands"
    ],
    [
      "{name}, хороший трейд, вместе отыграли",
      "{name}, nice trade, played together"
    ],
    [
      "{name}, принято, согласуем дальше",
      "{name}, got it, coordinate next"
    ]
  ],
  "r3salt": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45101/r3salt-on-not-earning-enough-vrs-points-at-xpl-well-keep-slogging-through-the-shit",
    "Interview: persistence and focus on winning despite difficult online grind",
    [
      "{name}, ладно, результат нужен, работаем до конца",
      "{name}, alright, need the result, work to the end"
    ],
    [
      "{name}, размен в тему, продолжаем борьбу",
      "{name}, timely trade, keep fighting"
    ],
    [
      "{name}, норм, игра ещё идёт",
      "{name}, all good, game is still on"
    ]
  ],
  "flouzer": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не форсируем ответ, смотрим на инфу",
      "{name}, don't force a response, check info"
    ],
    [
      "{name}, точный трейд, спокойно",
      "{name}, precise trade, steady"
    ],
    [
      "{name}, окей, следующий по ситуации",
      "{name}, okay, adapt next"
    ]
  ],
  "m1quse": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, разберём закуп и не растягиваемся",
      "{name}, sort out the buy and don't spread out"
    ],
    [
      "{name}, хорошо разменял, вовремя рядом",
      "{name}, nice trade, nearby on time"
    ],
    [
      "{name}, принял, держим дистанцию",
      "{name}, got it, keep spacing"
    ]
  ],
  "re1gn": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ещё можно переломить темп, давайте вместе",
      "{name}, still time to change the pace, together"
    ],
    [
      "{name}, сильный размен, не сбавляем",
      "{name}, strong trade, keep the pace"
    ],
    [
      "{name}, да норм, следующий наш постараемся",
      "{name}, all good, try to take next"
    ]
  ],
  "senka": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, спокойно, меньше лишних действий",
      "{name}, stay calm, fewer needless moves"
    ],
    [
      "{name}, размен чёткий, спасибо",
      "{name}, clean trade, thanks"
    ],
    [
      "{name}, ничего, не торопимся",
      "{name}, no worries, no rush"
    ]
  ],
  "z1k4": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, некст, внимательнее на первом контакте",
      "{name}, next, sharper on first contact"
    ],
    [
      "{name}, хорош трейд, wp",
      "{name}, nice trade, wp"
    ],
    [
      "{name}, ок, го",
      "{name}, ok, go"
    ]
  ],
  "heap": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не теряем уверенность из-за одного раунда",
      "{name}, don't lose confidence over one round"
    ],
    [
      "{name}, полезный размен, хорошо сработались",
      "{name}, useful trade, good teamwork"
    ],
    [
      "{name}, всё норм, спокойно дальше",
      "{name}, all good, steady next"
    ]
  ],
  "jocab": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, поправим конкретно тайминг, не весь план",
      "{name}, fix the timing, not the whole plan"
    ],
    [
      "{name}, чистый размен, в нужную секунду",
      "{name}, clean trade, right on time"
    ],
    [
      "{name}, понял, учту",
      "{name}, got it, noted"
    ]
  ],
  "sapec": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, смотрим где можем помочь, не по одному",
      "{name}, see where we can help, no solo fights"
    ],
    [
      "{name}, спасибо за размен, хорошая поддержка",
      "{name}, thanks for the trade, good support"
    ],
    [
      "{name}, бывает, подстрахуем",
      "{name}, happens, back each other up"
    ]
  ],
  "wolffe": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, держим темп, но без лишнего риска",
      "{name}, keep pace without needless risk"
    ],
    [
      "{name}, мощный трейд, держим инициативу",
      "{name}, huge trade, keep initiative"
    ],
    [
      "{name}, норм, вперёд",
      "{name}, all good, onwards"
    ]
  ],
  "mason": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, на следующий простая задача, не усложняем",
      "{name}, simple task next, don't overcomplicate"
    ],
    [
      "{name}, надёжный размен, хорошо",
      "{name}, reliable trade, nice"
    ],
    [
      "{name}, окей, по плану",
      "{name}, okay, stick to plan"
    ]
  ],
  "brett": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, собрались, ещё можно отыграть",
      "{name}, regroup, still can pull it back"
    ],
    [
      "{name}, nice trade, вот так надо",
      "{name}, nice trade, that's it"
    ],
    [
      "{name}, all good, продолжаем",
      "{name}, all good, keep playing"
    ]
  ],
  "andrew": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давайте по одному коллу, без шума",
      "{name}, one call at a time, no noise"
    ],
    [
      "{name}, хороший трейд, связь работает",
      "{name}, nice trade, comms work"
    ],
    [
      "{name}, понял, уточним",
      "{name}, got it, clarify"
    ]
  ],
  "isak": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/38038/isak-were-looking-for-a-fresh-start",
    "Interview: space for individual players balanced with coherent calling",
    [
      "{name}, сохраним свободу действий, но общий план нужен",
      "{name}, keep individual freedom, but stay on a shared plan"
    ],
    [
      "{name}, хороший размен, вот как идея работает",
      "{name}, nice trade, that's how the idea works"
    ],
    [
      "{name}, норм, подстроимся по коллам",
      "{name}, all good, adapt to the calls"
    ]
  ],
  "szejn": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не отдаём следующий без борьбы, держим фокус",
      "{name}, don't give next away without a fight, stay focused"
    ],
    [
      "{name}, точный трейд, респект",
      "{name}, precise trade, respect"
    ],
    [
      "{name}, бывает, дальше внимательнее",
      "{name}, happens, stay sharper next"
    ]
  ],
  "dsn": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/19617/dsn-in-my-heart-i-envy-these-players",
    "Interview: openness to unfamiliar opportunities; fictional transfer to match speech",
    [
      "{name}, попробуем иной вариант, если привычный не работает",
      "{name}, try a different option if the usual one fails"
    ],
    [
      "{name}, хороший размен, полезный опыт",
      "{name}, nice trade, useful experience"
    ],
    [
      "{name}, ничего, учимся по ходу",
      "{name}, no worries, learn as we go"
    ]
  ],
  "walle": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, выберем удобный момент, не рискуем вслепую",
      "{name}, pick a good moment, don't risk blindly"
    ],
    [
      "{name}, чистый трейд, хороший тайминг",
      "{name}, clean trade, good timing"
    ],
    [
      "{name}, окей, спокойно следующий",
      "{name}, okay, steady next"
    ]
  ],
  "allen": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, один раунд отдельно, не теряем дисциплину",
      "{name}, one round at a time, stay disciplined"
    ],
    [
      "{name}, надёжный размен, хорошо отыграл",
      "{name}, reliable trade, well played"
    ],
    [
      "{name}, принято, дальше по делу",
      "{name}, understood, keep it practical"
    ]
  ],
  "tentpole": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давайте поддержим друг друга, не расходимся",
      "{name}, back each other up, stay together"
    ],
    [
      "{name}, размен полезный, командная работа",
      "{name}, useful trade, teamwork"
    ],
    [
      "{name}, ничего, продолжим вместе",
      "{name}, no worries, keep playing together"
    ]
  ],
  "fisker": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, сначала позиции и связь, потом решение",
      "{name}, positions and comms first, then decide"
    ],
    [
      "{name}, хороший трейд, вовремя подстраховал",
      "{name}, nice trade, timely backup"
    ],
    [
      "{name}, понял, поправим взаимодействие",
      "{name}, got it, improve coordination"
    ]
  ],
  "vilden": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, сохраняем ресурсы и голову холодной",
      "{name}, preserve resources and keep a cool head"
    ],
    [
      "{name}, чёткий размен, аккуратно",
      "{name}, clean trade, careful play"
    ],
    [
      "{name}, ок, выберем следующий момент",
      "{name}, ok, pick next moment"
    ]
  ],
  "zet": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не зажимаемся, если есть окно — используем",
      "{name}, don't hold back, take an opening if there is one"
    ],
    [
      "{name}, сильный трейд, хороший контакт",
      "{name}, strong trade, good fight"
    ],
    [
      "{name}, норм, продолжаем",
      "{name}, all good, keep going"
    ]
  ],
  "kapio": [
    "REPORTED",
    "https://www.hltv.org/news/17435/kapio-tried-too-many-anti-strats",
    "Video interview headline and synopsis: excessive anti-strats, composure; no playback",
    [
      "{name}, не переусложняем ответ на чужую игру, сыграем своё",
      "{name}, don't overcomplicate the counterplay, play our game"
    ],
    [
      "{name}, размен хороший, простой вариант сработал",
      "{name}, nice trade, simple play worked"
    ],
    [
      "{name}, принял, без лишних схем",
      "{name}, got it, no extra schemes"
    ]
  ],
  "tixo": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, конкретно по ошибкам, не надо спорить",
      "{name}, be specific about mistakes, no arguing"
    ],
    [
      "{name}, трейд в точку, чётко",
      "{name}, spot-on trade, clean"
    ],
    [
      "{name}, понял, поправим детали",
      "{name}, got it, fix details"
    ]
  ],
  "sunde": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, не спешим с пиком, ждём полезную инфу",
      "{name}, don't rush peeks, wait for useful info"
    ],
    [
      "{name}, хороший размен, момент выбрал",
      "{name}, nice trade, picked the moment"
    ],
    [
      "{name}, ок, без суеты",
      "{name}, ok, no rush"
    ]
  ],
  "руки базуки": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, так, не напрягаемся лишний раз, следующий",
      "{name}, alright, don't tense up, next"
    ],
    [
      "{name}, ого, мощный размен, хорош",
      "{name}, whoa, huge trade, nice"
    ],
    [
      "{name}, да всё нормально, играем",
      "{name}, all good, keep playing"
    ]
  ],
  "олег монгол": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ну что, этот ушёл, дальше играем",
      "{name}, well, that one's gone, play next"
    ],
    [
      "{name}, вот это размен, молодец",
      "{name}, that's a trade, well played"
    ],
    [
      "{name}, ничего, бывает",
      "{name}, no worries, happens"
    ]
  ],
  "иришка чики-пики": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давайте без ссор, ещё катка идёт",
      "{name}, no arguing, game's still on"
    ],
    [
      "{name}, ой, какой хороший размен, спасибо",
      "{name}, oh, nice trade, thanks"
    ],
    [
      "{name}, всё хорошо, не переживай",
      "{name}, all good, don't worry"
    ]
  ],
  "юрий хованский": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, так, этот вариант не зашёл, попробуем проще",
      "{name}, well, that didn't work, try simpler"
    ],
    [
      "{name}, размен вполне годный, респект",
      "{name}, pretty solid trade, respect"
    ],
    [
      "{name}, ладно, без трагедии",
      "{name}, alright, no tragedy"
    ]
  ],
  "дмитрий ларин": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, интересно, где именно потеряли момент, проверим",
      "{name}, interesting, where did the play slip? check it"
    ],
    [
      "{name}, вот, размен вовремя, логично",
      "{name}, there, timely trade, makes sense"
    ],
    [
      "{name}, понял, учтём на будущее",
      "{name}, got it, learn from it"
    ]
  ],
  "сергей дружко": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, неожиданный поворот, но следующий раунд ещё впереди",
      "{name}, unexpected turn, but next round awaits"
    ],
    [
      "{name}, вот это развязка с разменом, красиво",
      "{name}, what a trade finish, nice"
    ],
    [
      "{name}, ничего, продолжение следует",
      "{name}, no worries, more to come"
    ]
  ],
  "александр шпак": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, собрались, держим форму до конца матча",
      "{name}, regroup, keep form until the end"
    ],
    [
      "{name}, хороший размен, уверенно",
      "{name}, nice trade, confident"
    ],
    [
      "{name}, норм, не теряем настрой",
      "{name}, all good, keep the mindset"
    ]
  ],
  "стримерша карина": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ладно, ещё играем, без лишнего негатива",
      "{name}, alright, still playing, no extra negativity"
    ],
    [
      "{name}, ооо, отличный размен, спасибо!",
      "{name}, ohh, great trade, thanks!"
    ],
    [
      "{name}, да всё ок, давай дальше",
      "{name}, all good, keep going"
    ]
  ],
  "дима масленников": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, проверим другой вариант, этот уже не изменить",
      "{name}, try another option, can't change that one"
    ],
    [
      "{name}, размен в нужный момент, классно",
      "{name}, trade at the right moment, great"
    ],
    [
      "{name}, не переживай, найдём решение",
      "{name}, don't worry, find a solution"
    ]
  ],
  "влад а4": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, новая задача на следующий: сыграть вместе",
      "{name}, new challenge next: play together"
    ],
    [
      "{name}, вау, вот это размен!",
      "{name}, wow, what a trade!"
    ],
    [
      "{name}, всё норм, попробуем ещё",
      "{name}, all good, try again"
    ]
  ],
  "литвин": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давай соберёмся, ещё можем побороться",
      "{name}, regroup, still can fight for it"
    ],
    [
      "{name}, мощный размен, хорош!",
      "{name}, huge trade, nice!"
    ],
    [
      "{name}, нормально, следующий",
      "{name}, all good, next"
    ]
  ],
  "ивангай": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, эх, не получилось, ладно, ещё попытка",
      "{name}, ah, didn't work, alright, another try"
    ],
    [
      "{name}, о, классный трейд, красиво",
      "{name}, oh, great trade, nice"
    ],
    [
      "{name}, ничего, продолжаем)",
      "{name}, no worries, keep playing :)"
    ]
  ],
  "сыендук": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ну вот, у раунда вышел не тот сценарий, следующий",
      "{name}, well, wrong script for that round, next"
    ],
    [
      "{name}, размен отлично вписался в момент",
      "{name}, trade fit the play beautifully"
    ],
    [
      "{name}, всё ок, перепишем следующий",
      "{name}, all good, rewrite next"
    ]
  ],
  "mellstroy": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ладно, счёт ещё не финальный, играем",
      "{name}, alright, score isn't final, play on"
    ],
    [
      "{name}, вот это трейд, мощно",
      "{name}, that's a trade, huge"
    ],
    [
      "{name}, норм, давай дальше",
      "{name}, all good, keep going"
    ]
  ],
  "некоглай": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, оо, ладно, не зависаем, некст",
      "{name}, ohh, alright, don't dwell, next"
    ],
    [
      "{name}, хорош трейд, вот это момент!",
      "{name}, nice trade, what a play!"
    ],
    [
      "{name}, да норм, погнали",
      "{name}, all good, let's go"
    ]
  ],
  "эдвард бил": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, внимание, следующий вместе, без лишнего риска",
      "{name}, focus, next together, no needless risks"
    ],
    [
      "{name}, хороший размен, вовремя",
      "{name}, nice trade, right on time"
    ],
    [
      "{name}, всё нормально, продолжаем",
      "{name}, all good, keep playing"
    ]
  ],
  "амиран сардаров": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, давайте по делу, что поправим в следующем?",
      "{name}, keep it practical, what do we fix next?"
    ],
    [
      "{name}, размен хороший, полезное действие",
      "{name}, nice trade, useful play"
    ],
    [
      "{name}, понял, будем учитывать",
      "{name}, got it, take it into account"
    ]
  ],
  "даня милохин": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ну ладно, ещё есть шанс, не грустим)",
      "{name}, alright, still a chance, don't get down :)"
    ],
    [
      "{name}, оо, размен классный, спасибо",
      "{name}, oh, great trade, thanks"
    ],
    [
      "{name}, да всё норм, катим дальше",
      "{name}, all good, keep playing"
    ]
  ],
  "сатир": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, этот раунд неудачный дубль, попробуем следующий",
      "{name}, that round was a bad take, try the next"
    ],
    [
      "{name}, размен получился прямо в нужный момент",
      "{name}, trade landed right on time"
    ],
    [
      "{name}, ладно, следующий дубль",
      "{name}, alright, next take"
    ]
  ],
  "джарахов": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ритм сбился, попробуем собраться на следующий",
      "{name}, lost the rhythm, regroup for next"
    ],
    [
      "{name}, вот это размен, поймали темп",
      "{name}, great trade, found the rhythm"
    ],
    [
      "{name}, норм, держим настрой",
      "{name}, all good, keep the mood"
    ]
  ],
  "big russian boss": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ладно, этот раунд в отчёт, работаем дальше",
      "{name}, alright, that round goes in the report, keep working"
    ],
    [
      "{name}, размен зачёт, уважаю",
      "{name}, solid trade, respect"
    ],
    [
      "{name}, принято, продолжаем",
      "{name}, got it, keep playing"
    ]
  ],
  "данила поперечный": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ну, этот план оказался не самым удачным, следующий",
      "{name}, well, that plan wasn't our best, next"
    ],
    [
      "{name}, размен хорош, вот это вовремя",
      "{name}, nice trade, right on time"
    ],
    [
      "{name}, без трагедии, ещё играем",
      "{name}, no tragedy, still playing"
    ]
  ],
  "николай соболев": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, сначала разберём что реально не сработало",
      "{name}, work out what actually failed first"
    ],
    [
      "{name}, полезный размен, результат виден",
      "{name}, useful trade, the result shows"
    ],
    [
      "{name}, понял, учтём факты",
      "{name}, got it, account for the facts"
    ]
  ],
  "logan paul": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ещё есть время собраться, сыграем следующий как команда",
      "{name}, still time to regroup, play next as a team"
    ],
    [
      "{name}, сильный трейд, вот это поддержка",
      "{name}, strong trade, that's backup"
    ],
    [
      "{name}, всё ок, продолжаем бороться",
      "{name}, all good, keep fighting"
    ]
  ],
  "mark rober": [
    "OTHER_GAME",
    "https://singjupost.com/youtube-superstar-mark-rober-on-the-mel-robbins-podcast-transcript/",
    "Podcast transcript excerpt: experimentation, learning from failure and gaming; fictional non-CS adaptation",
    [
      "{name}, проверим одну гипотезу на следующий, без лишней сложности",
      "{name}, test one idea next, no extra complexity"
    ],
    [
      "{name}, отличный размен, этот подход работает",
      "{name}, great trade, that approach works"
    ],
    [
      "{name}, ничего, ошибка — данные для следующей попытки",
      "{name}, no worries, a mistake is data for next try"
    ]
  ],
  "airrack": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, новый вариант на следующий, попробуем вместе",
      "{name}, new option next, try it together"
    ],
    [
      "{name}, вот это размен, получилось!",
      "{name}, what a trade, it worked!"
    ],
    [
      "{name}, всё нормально, ещё попытка",
      "{name}, all good, another try"
    ]
  ],
  "kai cenat": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ооо, ладно, ещё раунды есть, погнали!",
      "{name}, ohh, alright, rounds left, let's go!"
    ],
    [
      "{name}, YOO, вот это трейд!",
      "{name}, YOO, what a trade!"
    ],
    [
      "{name}, всё норм, давай дальше!",
      "{name}, all good, keep going!"
    ]
  ],
  "dr disrespect": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, собрались, следующий сыграем увереннее",
      "{name}, regroup, play next with confidence"
    ],
    [
      "{name}, чистый размен, вот это уровень",
      "{name}, clean trade, that's the level"
    ],
    [
      "{name}, окей, внимание на следующий",
      "{name}, okay, focus on next"
    ]
  ],
  "asmongold": [
    "AUTHORED",
    "",
    "Original fictional game register; no behavioral evidence",
    [
      "{name}, ну, этот вариант не сработал, попробуем проще",
      "{name}, well, that didn't work, try simpler"
    ],
    [
      "{name}, размен реально хороший, по делу",
      "{name}, genuinely good trade, useful"
    ],
    [
      "{name}, ладно, бывает, дальше",
      "{name}, alright, happens, next"
    ]
  ]
}
