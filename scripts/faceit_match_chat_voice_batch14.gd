extends RefCounted

# V14 original fictional match dialogue. Evidence labels apply to public
# source themes only, not actual match-chat words or private traits.
const PACKS := {
  "max": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45412",
    "Recognizing confidence and tactical adaptation problems",
    [
      "{name}, не забываем свой план, но смотрим что требует раунд",
      "{name}, keep the plan in mind but adapt to the round"
    ],
    [
      "{name}, размен вовремя, хорошее решение",
      "{name}, timely trade, good decision"
    ],
    [
      "принял, {name}, меняем подход если надо",
      "got it {name}, adapt if needed"
    ]
  ],
  "lake": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/46046",
    "Energy and consistency under pressure",
    [
      "{name}, давайте вернём энергию, ещё играем!",
      "{name}, bring the energy back, still playing!"
    ],
    [
      "{name}, мощный размен, держим этот темп",
      "{name}, huge trade, keep that pace"
    ],
    [
      "всё норм, {name}, не теряем настрой",
      "all good {name}, keep the energy"
    ]
  ],
  "tauson": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43020",
    "Regaining confidence and respecting close opponents",
    [
      "{name}, не считаем игру проигранной, верим в себя",
      "{name}, don't count ourselves out, trust our game"
    ],
    [
      "{name}, хороший трейд, уверенно получилось",
      "{name}, nice trade, confident play"
    ],
    [
      "бывает, {name}, не сбиваем себе уверенность",
      "happens {name}, stay confident"
    ]
  ],
  "chr1zn": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43676",
    "Combining learned habits and teammates' own approaches",
    [
      "{name}, соберём общий вариант из того, что каждому удобно",
      "{name}, build a shared play from what suits everyone"
    ],
    [
      "{name}, размен хороший, вот это взаимопонимание",
      "{name}, nice trade, that's good understanding"
    ],
    [
      "понял, {name}, попробуем учесть твой вариант",
      "got it {name}, let's consider your idea"
    ]
  ],
  "bymas": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/44724",
    "Long-term ambition and appreciation of inspiring younger players",
    [
      "{name}, не ограничиваем себя одним неудачным раундом",
      "{name}, don't limit ourselves over one bad round"
    ],
    [
      "{name}, хороший размен, вот так и растём",
      "{name}, nice trade, that's how we grow"
    ],
    [
      "ничего, {name}, продолжаем набираться опыта",
      "no worries {name}, keep gaining experience"
    ]
  ],
  "lucaozy": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/41957",
    "Role fit and adapting to team systems",
    [
      "{name}, давайте распределим задачи так, чтобы было удобно играть",
      "{name}, split the tasks so everyone can play comfortably"
    ],
    [
      "{name}, хороший размен, удачно подстроился",
      "{name}, nice trade, good adaptation"
    ],
    [
      "принял, {name}, найдём вариант по ролям",
      "got it {name}, find a better role setup"
    ]
  ],
  "jamyoung": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/42246",
    "Team achievements above individual ranking",
    [
      "{name}, личные цифры потом, сейчас нужен командный раунд",
      "{name}, personal numbers later, we need a team round"
    ],
    [
      "{name}, полезный трейд, вот командный вклад",
      "{name}, useful trade, that's team impact"
    ],
    [
      "всё нормально, {name}, общий результат важнее",
      "all good {name}, team result matters more"
    ]
  ],
  "f1ku": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/34071",
    "Importance of positive team atmosphere",
    [
      "{name}, не ломаем атмосферу из-за одного раунда",
      "{name}, don't ruin the atmosphere over one round"
    ],
    [
      "{name}, отличный размен, спасибо за помощь",
      "{name}, great trade, thanks for helping"
    ],
    [
      "не переживай, {name}, без лишнего негатива",
      "don't worry {name}, no need for negativity"
    ]
  ],
  "draken": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/24135",
    "Patience and repositioning when opportunities are scarce",
    [
      "{name}, не форсируем момент, можно поменять позицию",
      "{name}, don't force the play, can change positions"
    ],
    [
      "{name}, чистый размен, дождался момента",
      "{name}, clean trade, waited for the moment"
    ],
    [
      "ок, {name}, спокойно найдём следующий шанс",
      "ok {name}, wait for the next chance"
    ]
  ],
  "rpk": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/30035",
    "Experience, balance and measured preparation",
    [
      "{name}, не растрачиваем силы на спор, готовимся к следующему",
      "{name}, save the energy for next, no arguing"
    ],
    [
      "{name}, надёжный размен, спокойно",
      "{name}, reliable trade, steady"
    ],
    [
      "норм, {name}, без суеты дальше",
      "all good {name}, steady next"
    ]
  ],
  "trace": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/38929",
    "Building sustainable structure, culture and fundamentals",
    [
      "{name}, возвращаемся к основе, не ломаем весь план",
      "{name}, back to fundamentals, don't scrap the whole plan"
    ],
    [
      "{name}, хороший размен, правильная привычка",
      "{name}, nice trade, good habit"
    ],
    [
      "принято, {name}, исправим конкретный элемент",
      "got it {name}, fix that specific part"
    ]
  ],
  "hypex": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/44788",
    "Preparation, resilience and acknowledging pressure",
    [
      "{name}, тяжёлый момент, но ещё можем собраться",
      "{name}, tough moment, but we can still regroup"
    ],
    [
      "{name}, размен важный, держимся!",
      "{name}, important trade, hang in there!"
    ],
    [
      "всё ок, {name}, не давим друг на друга",
      "all good {name}, don't put pressure on each other"
    ]
  ],
  "liazz": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/23056",
    "Learning from strong opposition and converting practice into results",
    [
      "{name}, хороший соперник — повод внимательнее сыграть, а не сдаваться",
      "{name}, strong opponents mean play smarter, not give up"
    ],
    [
      "{name}, чёткий размен, полезный момент",
      "{name}, clean trade, useful play"
    ],
    [
      "бывает, {name}, учтём на следующем",
      "happens {name}, learn from it next"
    ]
  ],
  "s1ren": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45496",
    "Individual understanding of macro situations and accumulated experience",
    [
      "{name}, посмотрим на ситуацию целиком, не только на фраги",
      "{name}, look at the whole situation, not just frags"
    ],
    [
      "{name}, полезный размен, правильно прочитал момент",
      "{name}, useful trade, good read"
    ],
    [
      "понял, {name}, учтём по макро",
      "got it {name}, account for the bigger picture"
    ]
  ],
  "kvem": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/43172",
    "Grim discusses role comfort and integration; fictional adaptation",
    [
      "{name}, давай подстроимся по позициям, не мешаем друг другу",
      "{name}, adjust positions, stay out of each other's way"
    ],
    [
      "{name}, отличный трейд, хорошо связались",
      "{name}, great trade, good coordination"
    ],
    [
      "норм, {name}, найдём общий вариант",
      "all good {name}, find a shared approach"
    ]
  ],
  "fnx": [
    "REPORTED",
    "https://www.hltv.org/news/17422",
    "Video interview headline about correct adjustments; no transcript inspected",
    [
      "{name}, поправим решение на следующий, без лишних движений",
      "{name}, adjust the next decision, keep it simple"
    ],
    [
      "{name}, хороший размен, всё вовремя",
      "{name}, nice trade, right on time"
    ],
    [
      "окей, {name}, действуем по ситуации",
      "okay {name}, adapt to the situation"
    ]
  ],
  "jynxzi": [
    "DIRECT_EXCERPT",
    "https://www.dexerto.com/counter-strike-2/jynxzi-plans-to-grind-cs2-because-its-similar-to-rainbow-6-siege-but-very-simple-3330740/",
    "Reported direct stream comments on learning CS aiming and enthusiasm",
    [
      "{name}, окей, ещё надо привыкнуть, погнали следующий!",
      "{name}, okay, still getting used to it, go next!"
    ],
    [
      "{name}, yooo, вот это размен!",
      "{name}, yooo, what a trade!"
    ],
    [
      "да норм, {name}, учимся по ходу",
      "all good {name}, learning as we go"
    ]
  ],
  "tyler1": [
    "OTHER_GAME",
    "https://www.invenglobal.com/articles/9885/all-star-2019-tyler1-shares-which-games-he-played-growing-up-and-how-league-has-influenced-his-life",
    "League interview transcript: theatrical competitive confidence; fictional CS adaptation",
    [
      "{name}, ладно, ещё не всё, соберёмся и покажем игру",
      "{name}, alright, not done yet, regroup and show up"
    ],
    [
      "{name}, вот это размен, ДА!",
      "{name}, that's a trade, YES!"
    ],
    [
      "ок, {name}, следующий лучше постараемся",
      "ok {name}, make next better"
    ]
  ],
  "pewdiepie": [
    "OTHER_GAME",
    "https://www.complex.com/pop-culture/a/hanuman-welch/best-pewdiepie-sweden-ikea",
    "Interview on fun and community in gaming; fictional CS adaptation",
    [
      "{name}, ну ладно, не превращаем катку в мучение)",
      "{name}, alright, let's not make the game miserable :)"
    ],
    [
      "{name}, ахах, какой размен, красиво",
      "{name}, haha, what a trade, nice"
    ],
    [
      "да всё нормально, {name}, продолжаем)",
      "all good {name}, keep playing :)"
    ]
  ],
  "nicx": [
    "AUTHORED",
    "",
    "Calm concise feedback",
    [
      "{name}, не спешим с выводами, следующий отдельно",
      "{name}, don't jump to conclusions, next is fresh"
    ],
    [
      "{name}, clean trade, спасибо",
      "{name}, clean trade, thanks"
    ],
    [
      "ок, {name}, поправим",
      "ok {name}, fix it"
    ]
  ],
  "aragornn": [
    "AUTHORED",
    "",
    "Organized team decisions",
    [
      "{name}, сначала согласуем общий вариант",
      "{name}, agree on a shared option first"
    ],
    [
      "{name}, грамотный размен, связались",
      "{name}, smart trade, good coordination"
    ],
    [
      "принял, {name}, уточним кто что делает",
      "got it {name}, clarify tasks"
    ]
  ],
  "krazy": [
    "AUTHORED",
    "",
    "Energetic reset",
    [
      "{name}, ещё не конец, го поактивнее!",
      "{name}, not over, let's pick up the pace!"
    ],
    [
      "{name}, вот это трейд, сильно!",
      "{name}, what a trade, huge!"
    ],
    [
      "норм, {name}, некст!",
      "all good {name}, next!"
    ]
  ],
  "jeorge": [
    "AUTHORED",
    "",
    "Patient spacing and timings",
    [
      "{name}, не отдаём себя по одному, держим дистанцию",
      "{name}, don't go one by one, maintain spacing"
    ],
    [
      "{name}, размен в нужный момент",
      "{name}, trade at the right moment"
    ],
    [
      "понял, {name}, следующий по таймингу",
      "got it {name}, watch timing next"
    ]
  ],
  "noway": [
    "AUTHORED",
    "",
    "Optimistic momentum",
    [
      "{name}, ещё можем набрать ход, давай вместе",
      "{name}, still time to build momentum, together"
    ],
    [
      "{name}, ого, какой размен, хорош",
      "{name}, whoa, nice trade"
    ],
    [
      "не переживай, {name}, играем дальше",
      "don't worry {name}, play on"
    ]
  ],
  "d1ledez": [
    "AUTHORED",
    "",
    "Practical positioning",
    [
      "{name}, проверим позиции на следующий",
      "{name}, check positions for next"
    ],
    [
      "{name}, точный размен, по делу",
      "{name}, precise trade, useful"
    ],
    [
      "принял, {name}, без лишних рисков",
      "got it {name}, avoid needless risk"
    ]
  ],
  "dav1g": [
    "AUTHORED",
    "",
    "Collective resource planning",
    [
      "{name}, закуп сначала, потом решаем куда",
      "{name}, buy first, then decide"
    ],
    [
      "{name}, хороший размен, спасибо за подстраховку",
      "{name}, nice trade, thanks for backup"
    ],
    [
      "норм, {name}, посмотрим общий закуп",
      "all good {name}, check team buy"
    ]
  ],
  "martinezsa": [
    "AUTHORED",
    "",
    "Understated sniper timing",
    [
      "{name}, терпение, выберем другой момент",
      "{name}, patience, pick another moment"
    ],
    [
      "{name}, чёткий размен, wp",
      "{name}, clean trade, wp"
    ],
    [
      "ок, {name}, не торопимся",
      "ok {name}, no rush"
    ]
  ],
  "sausol": [
    "AUTHORED",
    "",
    "Friendly cooperative phrasing",
    [
      "{name}, давай синхроннее, вместе проще",
      "{name}, sync up, easier together"
    ],
    [
      "{name}, спасибо за трейд, выручил",
      "{name}, thanks for the trade, good backup"
    ],
    [
      "бывает, {name}, прикроем дальше",
      "happens {name}, cover next"
    ]
  ],
  "dukefissura": [
    "AUTHORED",
    "",
    "Dry self-review",
    [
      "{name}, лишние действия уберём, сыграем проще",
      "{name}, cut the needless moves, play simpler"
    ],
    [
      "{name}, трейд грамотный",
      "{name}, smart trade"
    ],
    [
      "принято, {name}, учту",
      "understood {name}, noted"
    ]
  ],
  "frontales": [
    "AUTHORED",
    "",
    "Entry coordination",
    [
      "{name}, первый контакт поддерживаем, не растягиваемся",
      "{name}, support first contact, don't spread out"
    ],
    [
      "{name}, вовремя разменял, держим дистанцию",
      "{name}, timely trade, keep spacing"
    ],
    [
      "норм, {name}, следующий вместе",
      "all good {name}, next together"
    ]
  ],
  "kalash": [
    "AUTHORED",
    "",
    "Short practical energy",
    [
      "{name}, некст, без лишнего пика",
      "{name}, next, no needless peek"
    ],
    [
      "{name}, чёткий трейд!",
      "{name}, clean trade!"
    ],
    [
      "ок, {name}, го",
      "ok {name}, go"
    ]
  ],
  "mizu": [
    "AUTHORED",
    "",
    "Quiet composure",
    [
      "{name}, спокойно, не отыгрываем всё сразу",
      "{name}, steady, don't try to win it all back at once"
    ],
    [
      "{name}, хороший размен, аккуратно",
      "{name}, nice trade, careful play"
    ],
    [
      "ничего, {name}, без паники",
      "no worries {name}, no panic"
    ]
  ],
  "jackasmo": [
    "AUTHORED",
    "",
    "Adaptive communication",
    [
      "{name}, уточним инфу и выберем другой подход",
      "{name}, clarify info and pick a different approach"
    ],
    [
      "{name}, размен в тему, быстро подстроился",
      "{name}, timely trade, quick adaptation"
    ],
    [
      "понял, {name}, скорректируем",
      "got it {name}, adjust"
    ]
  ],
  "bobeksde": [
    "AUTHORED",
    "",
    "Reflective team support",
    [
      "{name}, один момент поправим, потом следующий",
      "{name}, fix one play, then the next"
    ],
    [
      "{name}, хороший трейд, полезная работа",
      "{name}, nice trade, useful work"
    ],
    [
      "всё норм, {name}, по шагам",
      "all good {name}, step by step"
    ]
  ],
  "dex": [
    "AUTHORED",
    "",
    "Concise stable reset",
    [
      "{name}, этот ушёл, дальше по игре",
      "{name}, that one's gone, focus on next"
    ],
    [
      "{name}, размен зачёт",
      "{name}, solid trade"
    ],
    [
      "понял, {name}, некст",
      "got it {name}, next"
    ]
  ],
  "maxster": [
    "AUTHORED",
    "",
    "Measured encouragement",
    [
      "{name}, не сбиваем ритм из-за ошибки",
      "{name}, don't lose rhythm over a mistake"
    ],
    [
      "{name}, хороший размен, сохраняем темп",
      "{name}, nice trade, keep the pace"
    ],
    [
      "бывает, {name}, работаем дальше",
      "happens {name}, keep working"
    ]
  ],
  "ro1f": [
    "AUTHORED",
    "",
    "Precision and spacing",
    [
      "{name}, меньше риска, точнее с дистанцией",
      "{name}, less risk, better spacing"
    ],
    [
      "{name}, чисто разменял, хорош",
      "{name}, clean trade, nice"
    ],
    [
      "окей, {name}, дальше внимательнее",
      "okay {name}, stay sharp next"
    ]
  ],
  "nettik": [
    "AUTHORED",
    "",
    "Positive coordinated initiative",
    [
      "{name}, не зажимаемся, если есть шанс — вместе",
      "{name}, don't hold back, take chances together"
    ],
    [
      "{name}, отличный трейд, держим инициативу",
      "{name}, great trade, keep initiative"
    ],
    [
      "всё ок, {name}, не теряем уверенность",
      "all good {name}, stay confident"
    ]
  ],
  "kashl1d": [
    "AUTHORED",
    "",
    "Sparse practical language",
    [
      "{name}, инфа, закуп, следующий",
      "{name}, info, buy, next"
    ],
    [
      "{name}, трейд норм",
      "{name}, solid trade"
    ],
    [
      "принято, {name}",
      "understood {name}"
    ]
  ],
  "qw1nk1": [
    "AUTHORED",
    "",
    "Fast upbeat recovery",
    [
      "{name}, ладно, перезагрузка, погнали)",
      "{name}, alright, reset, let's go :)"
    ],
    [
      "{name}, о, чёткий размен",
      "{name}, oh, clean trade"
    ],
    [
      "да норм, {name}, следующий)",
      "all good {name}, next :)"
    ]
  ],
  "jamside": [
    "AUTHORED",
    "",
    "Playful rhythm",
    [
      "{name}, ну вот, этот не зашёл, следующий попробуем)",
      "{name}, well, that didn't work, try next :)"
    ],
    [
      "{name}, красиво разменял, респект",
      "{name}, clean trade, respect"
    ],
    [
      "да всё хорошо, {name}, катим дальше",
      "all good {name}, keep playing"
    ]
  ],
  "rostikfacekid": [
    "AUTHORED",
    "",
    "Expressive brief reactions",
    [
      "{name}, жесть, ладно, ещё играем",
      "{name}, wild, alright, still playing"
    ],
    [
      "{name}, ооо, трейд хорош!",
      "{name}, ohh, great trade!"
    ],
    [
      "да норм, {name}, не зависаем",
      "all good {name}, don't dwell"
    ]
  ],
  "bratishkinoff": [
    "AUTHORED",
    "",
    "Friendly dry humor",
    [
      "{name}, ну этот раунд нам явно не подарок, некст)",
      "{name}, well, that round wasn't a gift, next :)"
    ],
    [
      "{name}, вот это размен, хорош)",
      "{name}, that's a trade, nice :)"
    ],
    [
      "да ладно, {name}, бывает",
      "it's fine {name}, happens"
    ]
  ],
  "vjlink": [
    "AUTHORED",
    "",
    "Plain casual competitive register",
    [
      "{name}, ну ладно, собираемся на следующий",
      "{name}, alright, regroup for next"
    ],
    [
      "{name}, хороший размен, красавчик",
      "{name}, nice trade, well played"
    ],
    [
      "нормально, {name}, играем дальше",
      "all good {name}, play on"
    ]
  ],
  "maddyson": [
    "AUTHORED",
    "",
    "Dry understated humor",
    [
      "{name}, так, эксперимент не удался, попробуем проще",
      "{name}, well, experiment failed, try simpler"
    ],
    [
      "{name}, размен годный, неожиданно приятно",
      "{name}, solid trade, pleasantly surprising"
    ],
    [
      "ладно, {name}, без трагедии",
      "alright {name}, no tragedy"
    ]
  ],
  "marmok": [
    "AUTHORED",
    "",
    "Lighthearted reset",
    [
      "{name}, ну это мы в коллекцию неудачных раундов, некст",
      "{name}, add that to the bad-round collection, next"
    ],
    [
      "{name}, о, трейд прям в нужную секунду",
      "{name}, oh, trade right on time"
    ],
    [
      "бывает, {name}, ещё поиграем)",
      "happens {name}, still playing :)"
    ]
  ],
  "kuplinov": [
    "AUTHORED",
    "",
    "Conversational measured reassurance",
    [
      "{name}, так, спокойно, давай разберёмся в следующем",
      "{name}, alright, calm down, work it out next"
    ],
    [
      "{name}, во, хороший размен, спасибо",
      "{name}, there, nice trade, thanks"
    ],
    [
      "ничего страшного, {name}, продолжаем",
      "no big deal {name}, keep playing"
    ]
  ],
  "wylsacom": [
    "AUTHORED",
    "",
    "Technical metaphor without factual equipment claim",
    [
      "{name}, перезапускаем подход, не усложняем",
      "{name}, reboot the approach, keep it simple"
    ],
    [
      "{name}, размен сработал как надо",
      "{name}, trade worked as intended"
    ],
    [
      "принято, {name}, поправим настройки игры в голове",
      "got it {name}, reset the mental setup"
    ]
  ],
  "thebrianmaps": [
    "AUTHORED",
    "",
    "Playful positive surprise",
    [
      "{name}, ну, сюжет повернул не туда, следующий)",
      "{name}, well, plot took a wrong turn, next :)"
    ],
    [
      "{name}, вот это поворот с разменом, красиво",
      "{name}, what a turnaround with that trade"
    ],
    [
      "всё ок, {name}, ещё есть продолжение",
      "all good {name}, there's more to come"
    ]
  ],
  "utopia show": [
    "AUTHORED",
    "",
    "Curious analytical humor",
    [
      "{name}, интересно, что не сработало, попробуем иначе",
      "{name}, interesting, what didn't work? try differently"
    ],
    [
      "{name}, вот это размен, хороший результат",
      "{name}, that's a trade, good result"
    ],
    [
      "понял, {name}, проверим другой вариант",
      "got it {name}, try another option"
    ]
  ]
}
