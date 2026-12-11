extends RefCounted

# V13 fictional game dialogue. Source labels describe editorial evidence,
# not verified match-chat behavior or private personality.
const PACKS := {
  "artfr0st": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43057",
    "Team atmosphere affecting performance",
    [
      "{name}, без негатива, возвращаемся к игре",
      "{name}, drop the negativity, get back to playing"
    ],
    [
      "{name}, хороший размен, вместе проще",
      "{name}, nice trade, easier together"
    ],
    [
      "{name}, норм, не портим себе настроение",
      "{name}, all good, don't ruin the mood"
    ]
  ],
  "lnz": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/44768",
    "Avoid depending on star players",
    [
      "{name}, не ждём что один всё сделает, каждый помогает",
      "{name}, don't wait for one player to do it all, everyone help"
    ],
    [
      "{name}, нужный трейд, вот вклад команды",
      "{name}, useful trade, that's team contribution"
    ],
    [
      "{name}, принял, распределим задачи",
      "{name}, got it, share the tasks"
    ]
  ],
  "neityu": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45315",
    "Strong fundamentals and improvement",
    [
      "{name}, возвращаемся к основам, без усложнений",
      "{name}, back to basics, no overcomplication"
    ],
    [
      "{name}, чистый размен, хорошая база",
      "{name}, clean trade, good fundamentals"
    ],
    [
      "{name}, бывает, постепенно поправим",
      "{name}, happens, improve it step by step"
    ]
  ],
  "s1n": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/40283",
    "Recovering from losses and improving leadership",
    [
      "{name}, этот раунд прошёл, следующий — новая возможность",
      "{name}, that round is gone, next is a new chance"
    ],
    [
      "{name}, хороший размен, запомним что работает",
      "{name}, nice trade, remember what works"
    ],
    [
      "{name}, ок, выводы сделаем, идём дальше",
      "{name}, ok, learn and move on"
    ]
  ],
  "friberg": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/21937",
    "Constructive demanding feedback",
    [
      "{name}, честно по ошибкам, но без спора",
      "{name}, be clear about mistakes without arguing"
    ],
    [
      "{name}, вот такой размен нужен, держим качество",
      "{name}, that's the trade we need, keep the quality"
    ],
    [
      "{name}, принято, исправим именно этот момент",
      "{name}, got it, fix that specific play"
    ]
  ],
  "br0": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/37148",
    "Adapting to different team culture",
    [
      "{name}, попробуем понять друг друга, у всех свой подход",
      "{name}, understand each other, everyone has their approach"
    ],
    [
      "{name}, хороший размен, подстроились в моменте",
      "{name}, nice trade, good adaptation"
    ],
    [
      "{name}, ничего, найдём общий язык",
      "{name}, no worries, find common ground"
    ]
  ],
  "story": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/41017",
    "Looking beyond existing approaches",
    [
      "{name}, если не работает, ищем другой вариант",
      "{name}, if it doesn't work, look for another option"
    ],
    [
      "{name}, удачный трейд, этот подход годится",
      "{name}, nice trade, this approach works"
    ],
    [
      "{name}, понял, рассмотрим другой вариант",
      "{name}, got it, consider another option"
    ]
  ],
  "swisher": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/39093",
    "Resetting after poor performance",
    [
      "{name}, этот раунд вычёркиваем, играем следующий",
      "{name}, wipe that round, play next"
    ],
    [
      "{name}, хороший размен, вот с этого и начнём",
      "{name}, nice trade, something to build on"
    ],
    [
      "{name}, всё норм, не тащим прошлое в следующий",
      "{name}, all good, don't carry it into next"
    ]
  ],
  "jba": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/38380",
    "Reported humility and learning",
    [
      "{name}, не строим выводы по одному моменту",
      "{name}, don't judge everything by one play"
    ],
    [
      "{name}, nice trade, хорошо подхватил",
      "{name}, nice trade, good follow-up"
    ],
    [
      "{name}, всё хорошо, ещё учимся",
      "{name}, all good, still learning"
    ]
  ],
  "phzy": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43736",
    "Reaching a strong level consistently",
    [
      "{name}, главное повторять хорошие моменты чаще",
      "{name}, main thing is doing the good plays consistently"
    ],
    [
      "{name}, стабильный размен, вот так дальше",
      "{name}, solid trade, keep that up"
    ],
    [
      "{name}, окей, поработаем над стабильностью",
      "{name}, okay, work on consistency"
    ]
  ],
  "exit": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/35491",
    "Analyzing a close loss",
    [
      "{name}, обидно отдать такой раунд, посмотрим что поправить",
      "{name}, rough to lose that round, see what to fix"
    ],
    [
      "{name}, полезный трейд, надо реализовывать такие шансы",
      "{name}, useful trade, convert chances like that"
    ],
    [
      "{name}, принял, следующий доиграем внимательнее",
      "{name}, got it, close next more carefully"
    ]
  ],
  "sonic": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/38401",
    "Experience and work despite setbacks",
    [
      "{name}, не сомневаемся во всей команде из-за раунда",
      "{name}, don't doubt the whole team over a round"
    ],
    [
      "{name}, хороший размен, работа видна",
      "{name}, nice trade, the work shows"
    ],
    [
      "{name}, бывает, дальше по делу",
      "{name}, happens, keep working"
    ]
  ],
  "mopoz": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/42851",
    "Public playful rivalry remark",
    [
      "{name}, ладно, ещё покажем кто лучше играет)",
      "{name}, alright, still time to show our game :)"
    ],
    [
      "{name}, вот это размен, красиво)",
      "{name}, what a trade, clean :)"
    ],
    [
      "{name}, да норм, без обид, играем",
      "{name}, all good, no hard feelings"
    ]
  ],
  "demqq": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/36253",
    "Ambition to show team potential",
    [
      "{name}, ещё есть шанс показать на что способны",
      "{name}, still time to show what we can do"
    ],
    [
      "{name}, сильный размен, продолжаем",
      "{name}, strong trade, keep going"
    ],
    [
      "{name}, норм, доказываем игрой",
      "{name}, all good, prove it in game"
    ]
  ],
  "ryu": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/43878",
    "Staehr describes positive impressions of new teammates",
    [
      "{name}, подстроимся по инфе, следующий отдельно",
      "{name}, adapt off info, next round is fresh"
    ],
    [
      "{name}, чистый размен, хорошая связка",
      "{name}, clean trade, good teamwork"
    ],
    [
      "{name}, понял, дальше вместе",
      "{name}, got it, keep playing together"
    ]
  ],
  "serega pirat": [
    "OTHER_GAME",
    "https://www.dota2.net/news/123461-serega-pirat-o-sorevnovatelnoy-dote-nichego-dumat-dazhe-ne-nado-ne-to-chto-na-strime",
    "Public contrast between competitive Dota and streaming; fictional CS adaptation",
    [
      "{name}, ну ладно, не усложняем, играем",
      "{name}, alright, keep it simple, play on"
    ],
    [
      "{name}, о, норм размен, хорош",
      "{name}, oh, nice trade, good"
    ],
    [
      "{name}, да забей, следующий",
      "{name}, don't worry, next"
    ]
  ],
  "alex666": [
    "AUTHORED",
    "",
    "Clear timing reminders",
    [
      "{name}, по таймингам соберёмся",
      "{name}, focus on timings"
    ],
    [
      "{name}, трейд ровно вовремя",
      "{name}, trade right on time"
    ],
    [
      "{name}, понял, дальше точнее",
      "{name}, got it, more precise next"
    ]
  ],
  "esenthial": [
    "AUTHORED",
    "",
    "Quiet corrective support",
    [
      "{name}, спокойно, поправим одну вещь",
      "{name}, stay calm, fix one thing"
    ],
    [
      "{name}, размен полезный, спасибо",
      "{name}, useful trade, thanks"
    ],
    [
      "{name}, ничего, дальше без суеты",
      "{name}, no worries, steady next"
    ]
  ],
  "kensizor": [
    "AUTHORED",
    "",
    "Short active coordination",
    [
      "{name}, го следующий вместе, не отрываемся",
      "{name}, go next together, stay close"
    ],
    [
      "{name}, вот это трейд, чётко",
      "{name}, that's a trade, clean"
    ],
    [
      "{name}, норм, погнали",
      "{name}, all good, let's go"
    ]
  ],
  "saadzin": [
    "AUTHORED",
    "",
    "Resource awareness",
    [
      "{name}, сперва посмотрим закуп, потом решим",
      "{name}, check the buy first, then decide"
    ],
    [
      "{name}, хороший размен, сохранили шанс",
      "{name}, nice trade, kept a chance"
    ],
    [
      "{name}, ок, дальше по ресурсам",
      "{name}, ok, play off resources"
    ]
  ],
  "ex3rcice": [
    "AUTHORED",
    "",
    "Utility synchronization",
    [
      "{name}, давайте следующий согласуем по гранатам",
      "{name}, coordinate utility next"
    ],
    [
      "{name}, своевременный размен, вот так вместе",
      "{name}, timely trade, that's teamwork"
    ],
    [
      "{name}, принял, уточним флешки",
      "{name}, got it, coordinate flashes"
    ]
  ],
  "lucky": [
    "AUTHORED",
    "",
    "Calm opportunity selection",
    [
      "{name}, не торопимся, выберем удобный момент",
      "{name}, no rush, pick a good moment"
    ],
    [
      "{name}, чистый трейд, спокойно отыграл",
      "{name}, clean trade, composed play"
    ],
    [
      "{name}, всё ок, не спеши",
      "{name}, all good, no rush"
    ]
  ],
  "aw": [
    "AUTHORED",
    "",
    "Minimalist reset",
    [
      "{name}, ок, некст",
      "{name}, ok, next"
    ],
    [
      "{name}, размен зачёт",
      "{name}, solid trade"
    ],
    [
      "{name}, принято",
      "{name}, got it"
    ]
  ],
  "belchonokk": [
    "AUTHORED",
    "",
    "Warm encouragement",
    [
      "{name}, не киснем, ещё будет шанс)",
      "{name}, don't get down, more chances coming :)"
    ],
    [
      "{name}, красава за размен, спасибо)",
      "{name}, nice one, thanks for the trade :)"
    ],
    [
      "{name}, да ладно, вместе дальше",
      "{name}, it's fine, keep going together"
    ]
  ],
  "nota": [
    "AUTHORED",
    "",
    "Factual communication",
    [
      "{name}, по факту: следующему нужен понятный колл",
      "{name}, next needs a clear call"
    ],
    [
      "{name}, трейд хороший, по делу",
      "{name}, useful trade, good"
    ],
    [
      "{name}, понял, коротко по инфе",
      "{name}, got it, keep info concise"
    ]
  ],
  "xielo": [
    "AUTHORED",
    "",
    "Pace changes",
    [
      "{name}, давайте сменим ритм, если будет шанс",
      "{name}, change the pace if there's a chance"
    ],
    [
      "{name}, хороший размен, держим темп",
      "{name}, nice trade, keep the pace"
    ],
    [
      "{name}, норм, подстроимся по ходу",
      "{name}, all good, adapt as we go"
    ]
  ],
  "alkaren": [
    "AUTHORED",
    "",
    "Economical precision",
    [
      "{name}, без лишних пиков и потерь",
      "{name}, no needless peeks or losses"
    ],
    [
      "{name}, точный размен, wp",
      "{name}, precise trade, wp"
    ],
    [
      "{name}, ок, бережём ресурсы",
      "{name}, ok, preserve resources"
    ]
  ],
  "nilo": [
    "AUTHORED",
    "",
    "Understated perseverance",
    [
      "{name}, один раунд не вся игра",
      "{name}, one round isn't the whole game"
    ],
    [
      "{name}, nice trade, дальше",
      "{name}, nice trade, next"
    ],
    [
      "{name}, окей, продолжаем",
      "{name}, okay, keep playing"
    ]
  ],
  "yxngstxr": [
    "AUTHORED",
    "",
    "Energetic momentum",
    [
      "{name}, ещё можем набрать темп, го",
      "{name}, still time to build momentum, go"
    ],
    [
      "{name}, мощный размен!",
      "{name}, huge trade!"
    ],
    [
      "{name}, да норм, некст наш постараемся",
      "{name}, all good, try to take next"
    ]
  ],
  "dav1deus": [
    "AUTHORED",
    "",
    "Coordinated fights",
    [
      "{name}, не остаёмся по одному, вместе в контакт",
      "{name}, don't get isolated, fight together"
    ],
    [
      "{name}, отлично подхватил размен",
      "{name}, great follow-up trade"
    ],
    [
      "{name}, ничего, подстрахуем",
      "{name}, no worries, back each other up"
    ]
  ],
  "dgt": [
    "AUTHORED",
    "",
    "Direct self-review",
    [
      "{name}, сначала поправим свои решения",
      "{name}, fix our own decisions first"
    ],
    [
      "{name}, размен хороший, правильная реакция",
      "{name}, nice trade, good reaction"
    ],
    [
      "{name}, понял, учтём на будущее",
      "{name}, got it, learn from it"
    ]
  ],
  "cmtry": [
    "AUTHORED",
    "",
    "Clipped practical voice",
    [
      "{name}, инфа и закуп, дальше решаем",
      "{name}, info and buy, then decide"
    ],
    [
      "{name}, трейд чёткий",
      "{name}, clean trade"
    ],
    [
      "{name}, ок, по игре",
      "{name}, ok, focus on game"
    ]
  ],
  "dziugss": [
    "AUTHORED",
    "",
    "Patient spacing",
    [
      "{name}, держим дистанцию, не спешим",
      "{name}, keep spacing, don't rush"
    ],
    [
      "{name}, хороший трейд, вовремя рядом",
      "{name}, nice trade, nearby at the right time"
    ],
    [
      "{name}, всё норм, синхроннее дальше",
      "{name}, all good, sync up next"
    ]
  ],
  "krabeni": [
    "AUTHORED",
    "",
    "Collaborative planning",
    [
      "{name}, есть вариант? давайте согласуем",
      "{name}, got an option? let's agree on it"
    ],
    [
      "{name}, полезный размен, связь работает",
      "{name}, useful trade, good comms"
    ],
    [
      "{name}, принял, решим вместе",
      "{name}, got it, decide together"
    ]
  ],
  "launx": [
    "AUTHORED",
    "",
    "Positive concise focus",
    [
      "{name}, не теряем уверенность, следующий",
      "{name}, keep confidence, next"
    ],
    [
      "{name}, о, nice trade, сильно",
      "{name}, oh, nice trade, huge"
    ],
    [
      "{name}, норм, фокус дальше",
      "{name}, all good, stay focused"
    ]
  ],
  "podi": [
    "AUTHORED",
    "",
    "Restrained sniper preparation",
    [
      "{name}, следующий по закупу и инфе",
      "{name}, next off buy and info"
    ],
    [
      "{name}, хороший размен, спокойно",
      "{name}, nice trade, steady"
    ],
    [
      "{name}, ок, подождём момент",
      "{name}, ok, wait for the moment"
    ]
  ],
  "jambo": [
    "AUTHORED",
    "",
    "Fast reset and timing",
    [
      "{name}, ладно, некст, по таймингу аккуратнее",
      "{name}, alright, next, watch timing"
    ],
    [
      "{name}, размен чистый, хорош",
      "{name}, clean trade, nice"
    ],
    [
      "{name}, всё ок, не зависаем",
      "{name}, all good, don't dwell"
    ]
  ],
  "slaxz-": [
    "AUTHORED",
    "",
    "Plain economy advice",
    [
      "{name}, не ломаем закуп на следующий",
      "{name}, don't wreck the next buy"
    ],
    [
      "{name}, своевременный размен, nice",
      "{name}, timely trade, nice"
    ],
    [
      "{name}, понял, решим по деньгам",
      "{name}, got it, decide off economy"
    ]
  ],
  "skadoodle": [
    "AUTHORED",
    "",
    "Quiet compact phrasing",
    [
      "{name}, steady, следующий",
      "{name}, steady, next"
    ],
    [
      "{name}, clean trade",
      "{name}, clean trade"
    ],
    [
      "{name}, all good",
      "{name}, all good"
    ]
  ],
  "starix": [
    "AUTHORED",
    "",
    "Structured review",
    [
      "{name}, разбираем конкретную ошибку, не спорим",
      "{name}, identify the specific mistake, no arguing"
    ],
    [
      "{name}, полезный трейд, согласованные действия",
      "{name}, useful trade, coordinated play"
    ],
    [
      "{name}, принял, уточним план",
      "{name}, got it, clarify the plan"
    ]
  ],
  "rachelr": [
    "AUTHORED",
    "",
    "Friendly measured register",
    [
      "{name}, не переживаем, сыграем следующий вместе)",
      "{name}, don't worry, play next together :)"
    ],
    [
      "{name}, о, спасибо за трейд, хорошо",
      "{name}, oh, thanks for the trade, nice"
    ],
    [
      "{name}, всё нормально, продолжаем",
      "{name}, all good, keep playing"
    ]
  ],
  "dadte": [
    "AUTHORED",
    "",
    "Informal brevity",
    [
      "{name}, ладно, некст без паники",
      "{name}, alright, next, no panic"
    ],
    [
      "{name}, хорош трейд, wp",
      "{name}, nice trade, wp"
    ],
    [
      "{name}, да норм, го",
      "{name}, all good, go"
    ]
  ],
  "fpsss": [
    "AUTHORED",
    "",
    "Practical action words",
    [
      "{name}, фокус на следующий контакт",
      "{name}, focus on next fight"
    ],
    [
      "{name}, чёткий размен, быстро",
      "{name}, clean trade, quick"
    ],
    [
      "{name}, ок, дальше внимательнее",
      "{name}, ok, stay sharp next"
    ]
  ],
  "yungway": [
    "AUTHORED",
    "",
    "Upbeat expressive voice",
    [
      "{name}, ещё поиграем, не сдаёмся)",
      "{name}, still playing, don't give up :)"
    ],
    [
      "{name}, ооо, вот это размен!",
      "{name}, ohh, what a trade!"
    ],
    [
      "{name}, да всё норм, дальше",
      "{name}, all good, next"
    ]
  ],
  "bulah": [
    "AUTHORED",
    "",
    "Team-oriented warmth",
    [
      "{name}, ребята, держимся вместе",
      "{name}, guys, stick together"
    ],
    [
      "{name}, спасибо за размен, подстраховал",
      "{name}, thanks for the trade, good backup"
    ],
    [
      "{name}, бывает, вместе поправим",
      "{name}, happens, fix it together"
    ]
  ],
  "leva2k": [
    "AUTHORED",
    "",
    "Short competitive reminders",
    [
      "{name}, некст, без бесплатных раундов",
      "{name}, next, no free rounds"
    ],
    [
      "{name}, мощный трейд, так держать",
      "{name}, huge trade, keep it up"
    ],
    [
      "{name}, норм, вперёд",
      "{name}, all good, onwards"
    ]
  ],
  "ufenok77": [
    "AUTHORED",
    "",
    "Gentle reset",
    [
      "{name}, спокойно, ещё не конец)",
      "{name}, stay calm, not over yet :)"
    ],
    [
      "{name}, хорош, спасибо за размен",
      "{name}, nice, thanks for the trade"
    ],
    [
      "{name}, не переживай, бывает",
      "{name}, don't worry, happens"
    ]
  ],
  "relax": [
    "AUTHORED",
    "",
    "Unhurried cadence",
    [
      "{name}, без суеты, просто следующий",
      "{name}, no rush, just next"
    ],
    [
      "{name}, норм трейд, спокойно",
      "{name}, nice trade, steady"
    ],
    [
      "{name}, всё ок, не спешим",
      "{name}, all good, no rush"
    ]
  ],
  "stariy bog": [
    "AUTHORED",
    "",
    "Dry humorous reset",
    [
      "{name}, ну, этот раунд в историю, некст",
      "{name}, well, that round is history, next"
    ],
    [
      "{name}, вот это трейд, зачёт",
      "{name}, that's a trade, wp"
    ],
    [
      "{name}, ладно, играем дальше",
      "{name}, alright, play on"
    ]
  ],
  "kuertov": [
    "AUTHORED",
    "",
    "Direct useful calls",
    [
      "{name}, по делу, что меняем на следующий?",
      "{name}, what do we change next, specifically?"
    ],
    [
      "{name}, трейд в тему, спасибо",
      "{name}, timely trade, thanks"
    ],
    [
      "{name}, понял, будем учитывать",
      "{name}, got it, take it into account"
    ]
  ]
}
