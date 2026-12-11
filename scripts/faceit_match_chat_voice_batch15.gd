extends RefCounted

# V15 fictional match dialogue. Evidence labels apply only to source themes.
# No behavioral claims about real people; AUTHORED has no behavioral source.
const PACKS := {
  "gr1ks": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/44810",
    "Comeback belief and teammate appreciation",
    [
      "{name}, ещё не закрыли, можно отыграть",
      "{name}, not over, can still pull it back"
    ],
    [
      "вот это размен, сильно помог, {name}",
      "huge trade, that really helped, {name}"
    ],
    [
      "бывает, держимся до конца, {name}",
      "happens, stick it out, {name}"
    ]
  ],
  "beastik": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/33667",
    "Adapt structure to teammates' different playing styles",
    [
      "{name}, подстроим план под то, как нам удобно играть",
      "{name}, adapt the plan to how we play best"
    ],
    [
      "размен в тему, структура работает, {name}",
      "timely trade, structure works, {name}"
    ],
    [
      "принято, найдём удобный вариант, {name}",
      "got it, find a comfortable option, {name}"
    ]
  ],
  "zyphon": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/34720",
    "Belief in beating strong teams",
    [
      "{name}, не смотрим на имена напротив, играем свой раунд",
      "{name}, ignore the names opposite, play our round"
    ],
    [
      "чистый размен, можем на таком уровне, {name}",
      "clean trade, we can play at that level, {name}"
    ],
    [
      "окей, верим в следующий, {name}",
      "okay, believe in next, {name}"
    ]
  ],
  "junior": [
    "REPORTED",
    "https://www.hltv.org/news/31218",
    "Profile describes interest in team-based play",
    [
      "{name}, не остаёмся по одному, согласуем следующий",
      "{name}, don't get isolated, coordinate next"
    ],
    [
      "спасибо за размен, вместе проще, {name}",
      "thanks for the trade, easier together, {name}"
    ],
    [
      "норм, играем друг от друга, {name}",
      "all good, play off each other, {name}"
    ]
  ],
  "alex": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/35649",
    "Modest short-term goals during a difficult tournament",
    [
      "{name}, не думаем обо всём матче, заберём один раунд сначала",
      "{name}, don't think about the whole match, take one round first"
    ],
    [
      "полезный размен, маленький шаг вперёд, {name}",
      "useful trade, small step forward, {name}"
    ],
    [
      "понял, следующая задача отдельно, {name}",
      "got it, one task at a time, {name}"
    ]
  ],
  "afro": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/36766",
    "Freedom to make own plays in AWP role",
    [
      "{name}, если видим шанс, можно отойти от шаблона",
      "{name}, if we see a chance, we can leave the script"
    ],
    [
      "хороший размен, вовремя подхватил идею, {name}",
      "nice trade, good follow-up on the idea, {name}"
    ],
    [
      "не страшно, сыграй как видишь момент, {name}",
      "no worries, play it how you see it, {name}"
    ]
  ],
  "innocent": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/40084",
    "Making use of opportunities for a new generation",
    [
      "{name}, не упускаем шанс показать свою игру",
      "{name}, don't waste the chance to show our game"
    ],
    [
      "размен зачёт, из таких моментов и растём, {name}",
      "solid trade, that's how we grow, {name}"
    ],
    [
      "бывает, ещё есть возможность исправить, {name}",
      "happens, still a chance to fix it, {name}"
    ]
  ],
  "tomaszin": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45464",
    "Comfort with teammates and adapting positions",
    [
      "{name}, давайте подстроимся по позициям, каждому нужно место",
      "{name}, adjust positions, everyone needs room"
    ],
    [
      "отличный размен, хорошо друг друга поняли, {name}",
      "great trade, good understanding, {name}"
    ],
    [
      "всё норм, постепенно сыграемся, {name}",
      "all good, we'll sync up, {name}"
    ]
  ],
  "twist": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45115",
    "Making the most of opportunities against stronger teams",
    [
      "{name}, пока есть шанс, показываем что умеем",
      "{name}, while there's a chance, show what we can do"
    ],
    [
      "сильный трейд, вот это уровень, {name}",
      "strong trade, that's the level, {name}"
    ],
    [
      "норм, следующий шанс не упустим постараемся, {name}",
      "all good, try to take the next chance, {name}"
    ]
  ],
  "luken": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/26270",
    "Ambition to face strong opposition and attention to roles",
    [
      "{name}, интересно проверить себя, не зажимаемся",
      "{name}, good test for us, don't hold back"
    ],
    [
      "хороший размен, вот так можно бороться, {name}",
      "nice trade, that's how we compete, {name}"
    ],
    [
      "да всё ок, дальше по ролям, {name}",
      "all good, play our roles next, {name}"
    ]
  ],
  "adamb": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45592",
    "Confidence in team's potential",
    [
      "{name}, одна ошибка не отменяет того, на что способны",
      "{name}, one mistake doesn't erase what we're capable of"
    ],
    [
      "мощный размен, верим в команду, {name}",
      "huge trade, believe in the team, {name}"
    ],
    [
      "ничего, продолжаем свою игру, {name}",
      "no worries, keep playing our game, {name}"
    ]
  ],
  "mercury": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/45609",
    "Practice should enable independent judgment rather than scripted execution",
    [
      "{name}, не только по шаблону, оцениваем ситуацию сами",
      "{name}, don't just follow the script, read the situation"
    ],
    [
      "хороший размен, правильно оценил момент, {name}",
      "nice trade, good judgment, {name}"
    ],
    [
      "принято, если видишь лучшее решение, говори, {name}",
      "got it, call a better option if you see one, {name}"
    ]
  ],
  "ave": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/1174",
    "Public competitive confidence",
    [
      "{name}, собрались, можем сыграть гораздо сильнее",
      "{name}, regroup, we can play much stronger"
    ],
    [
      "чёткий размен, держим этот уровень, {name}",
      "clean trade, keep that level, {name}"
    ],
    [
      "ок, следующий уверенно, {name}",
      "ok, confident next, {name}"
    ]
  ],
  "potti": [
    "REPORTED",
    "https://www.hltv.org/news/40856",
    "Career retrospective describes decisive performances under pressure",
    [
      "{name}, не ждём пока игра уйдёт, ищем возможность",
      "{name}, don't wait for the game to slip, find an opening"
    ],
    [
      "своевременный размен, меняет момент, {name}",
      "timely trade, changes the play, {name}"
    ],
    [
      "бывает, главное не останавливаться, {name}",
      "happens, main thing is not stopping, {name}"
    ]
  ],
  "cogu": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/549",
    "Team interview describes dedication and leadership",
    [
      "{name}, держим общий план, каждый помогает",
      "{name}, keep the shared plan, everyone help"
    ],
    [
      "хороший размен, надёжная помощь, {name}",
      "nice trade, reliable help, {name}"
    ],
    [
      "понял, спокойно распределим задачи, {name}",
      "got it, calmly divide the tasks, {name}"
    ]
  ],
  "brnz4n": [
    "REPORTED",
    "https://www.hltv.org/news/45715",
    "Career report describes versatility across roster iterations",
    [
      "{name}, если надо, перераспределим задачи на следующий",
      "{name}, if needed, reshuffle tasks next"
    ],
    [
      "размен отличный, подстроился вовремя, {name}",
      "great trade, adapted on time, {name}"
    ],
    [
      "принято, найду вариант по ситуации, {name}",
      "got it, find an option as we go, {name}"
    ]
  ],
  "relaxxie": [
    "AUTHORED",
    "",
    "Unhurried reset",
    [
      "{name}, не форсируем ответ, аккуратный следующий",
      "{name}, don't force the response, careful next"
    ],
    [
      "размен спокойный, чётко, {name}",
      "steady trade, clean, {name}"
    ],
    [
      "ничего, не торопимся, {name}",
      "no worries, no rush, {name}"
    ]
  ],
  "x5g7v": [
    "AUTHORED",
    "",
    "Minimal factual cadence",
    [
      "{name}, фокус на следующий контакт",
      "{name}, focus on next fight"
    ],
    [
      "точный трейд, {name}",
      "precise trade, {name}"
    ],
    [
      "ок, учёл, {name}",
      "ok, noted, {name}"
    ]
  ],
  "xeedo": [
    "AUTHORED",
    "",
    "Attention to shared information",
    [
      "{name}, сначала короткая инфа, потом решение",
      "{name}, short info first, then decide"
    ],
    [
      "размен вовремя, хорошая связь, {name}",
      "timely trade, good comms, {name}"
    ],
    [
      "понял, уточняй по ходу, {name}",
      "got it, clarify as we go, {name}"
    ]
  ],
  "bnox": [
    "AUTHORED",
    "",
    "Momentum-oriented reset",
    [
      "{name}, ещё наберём темп, главное вместе",
      "{name}, still time to build pace, together"
    ],
    [
      "мощный трейд, не сбавляем, {name}",
      "huge trade, keep the pace, {name}"
    ],
    [
      "да норм, погнали, {name}",
      "all good, let's go, {name}"
    ]
  ],
  "cej0t": [
    "AUTHORED",
    "",
    "Measured critique",
    [
      "{name}, поправим один конкретный момент, без споров",
      "{name}, fix one specific play, no arguments"
    ],
    [
      "размен грамотный, хорошая реакция, {name}",
      "smart trade, good reaction, {name}"
    ],
    [
      "принято, учту на следующий, {name}",
      "understood, noted for next, {name}"
    ]
  ],
  "kraghen": [
    "AUTHORED",
    "",
    "Coordination through spacing",
    [
      "{name}, держим дистанцию, не теряем друг друга",
      "{name}, maintain spacing, don't lose each other"
    ],
    [
      "хорошо подхватил размен, {name}",
      "good follow-up trade, {name}"
    ],
    [
      "норм, синхроннее дальше, {name}",
      "all good, sync up next, {name}"
    ]
  ],
  "raalz": [
    "AUTHORED",
    "",
    "Compact collective decision",
    [
      "{name}, варианты есть? выберем один и сыграем",
      "{name}, any options? pick one and commit"
    ],
    [
      "размен полезный, план сработал, {name}",
      "useful trade, plan worked, {name}"
    ],
    [
      "окей, уточним колл, {name}",
      "okay, clarify the call, {name}"
    ]
  ],
  "shield": [
    "AUTHORED",
    "",
    "Resource-minded discipline",
    [
      "{name}, смотрим закуп, не отдаём лишнее",
      "{name}, check the buy, don't give away more"
    ],
    [
      "своевременный трейд, полезно, {name}",
      "timely trade, useful, {name}"
    ],
    [
      "ок, бережём ресурсы, {name}",
      "ok, preserve resources, {name}"
    ]
  ],
  "freeze": [
    "AUTHORED",
    "",
    "Low-key patience",
    [
      "{name}, не подгоняем себя, найдём момент",
      "{name}, don't rush ourselves, pick the moment"
    ],
    [
      "чистый размен, спокойно, {name}",
      "clean trade, steady, {name}"
    ],
    [
      "всё нормально, без суеты, {name}",
      "all good, no rush, {name}"
    ]
  ],
  "prosus": [
    "AUTHORED",
    "",
    "Concise follow-through",
    [
      "{name}, до конца доигрываем следующий, без расслабона",
      "{name}, finish the next round properly, stay sharp"
    ],
    [
      "размен в точку, дальше, {name}",
      "spot-on trade, next, {name}"
    ],
    [
      "бывает, внимание на некст, {name}",
      "happens, focus on next, {name}"
    ]
  ],
  "anlelele": [
    "AUTHORED",
    "",
    "Friendly practical voice",
    [
      "{name}, давайте проще, друг друга прикроем",
      "{name}, keep it simple, cover each other"
    ],
    [
      "спасибо за трейд, выручил, {name}",
      "thanks for the trade, nice backup, {name}"
    ],
    [
      "да ладно, поправим вместе, {name}",
      "it's fine, fix it together, {name}"
    ]
  ],
  "nut nut": [
    "AUTHORED",
    "",
    "Playful quick reset",
    [
      "{name}, ну этот не наш, ещё катка идёт)",
      "{name}, well, not our round, game goes on :)"
    ],
    [
      "{name}, о, какой размен, хорош)",
      "{name}, oh, what a trade, nice :)"
    ],
    [
      "не парься, следующий, {name}",
      "don't worry, next, {name}"
    ]
  ],
  "sirah": [
    "AUTHORED",
    "",
    "Disciplined positioning",
    [
      "{name}, следующий по позициям аккуратнее",
      "{name}, watch positions next"
    ],
    [
      "хороший размен, вовремя рядом, {name}",
      "nice trade, there at the right time, {name}"
    ],
    [
      "понял, держим расстояние, {name}",
      "got it, keep spacing, {name}"
    ]
  ],
  "tmb": [
    "AUTHORED",
    "",
    "Straightforward planning",
    [
      "{name}, давайте без пяти разных коллов, один вариант",
      "{name}, not five different calls, one option"
    ],
    [
      "размен хороший, сработались, {name}",
      "nice trade, coordinated well, {name}"
    ],
    [
      "принял, договоримся заранее, {name}",
      "got it, agree beforehand, {name}"
    ]
  ],
  "azuwu": [
    "AUTHORED",
    "",
    "Optimistic energetic tone",
    [
      "{name}, ещё можем разогнаться, играем!",
      "{name}, still time to build momentum, play on!"
    ],
    [
      "{name}, ооо, трейд хорош!",
      "{name}, ohh, great trade!"
    ],
    [
      "всё ок, не зависаем, {name}",
      "all good, don't dwell, {name}"
    ]
  ],
  "gizmy": [
    "AUTHORED",
    "",
    "Factual concise reset",
    [
      "{name}, лишний риск убираем, следующий отдельно",
      "{name}, cut needless risk, next round is fresh"
    ],
    [
      "размен чёткий, правильный момент, {name}",
      "clean trade, right moment, {name}"
    ],
    [
      "окей, поправим, {name}",
      "okay, adjust, {name}"
    ]
  ],
  "decenty": [
    "AUTHORED",
    "",
    "Direct confidence",
    [
      "{name}, не опускаем темп, если есть окно — вместе",
      "{name}, keep pace, take openings together"
    ],
    [
      "сильный размен, хорошая поддержка, {name}",
      "strong trade, good support, {name}"
    ],
    [
      "норм, дальше не зажимайся, {name}",
      "all good, don't hold back, {name}"
    ]
  ],
  "kye": [
    "AUTHORED",
    "",
    "Quiet encouragement",
    [
      "{name}, сосредоточимся на том, что можем исправить",
      "{name}, focus on what we can fix"
    ],
    [
      "хороший трейд, полезный момент, {name}",
      "nice trade, useful play, {name}"
    ],
    [
      "ничего, постепенно поправим, {name}",
      "no worries, step by step, {name}"
    ]
  ],
  "zevy": [
    "AUTHORED",
    "",
    "Timing and restraint",
    [
      "{name}, не спешим с первым пиком, посмотрим инфу",
      "{name}, don't rush first peek, check info"
    ],
    [
      "размен чистый, nice, {name}",
      "clean trade, nice, {name}"
    ],
    [
      "ок, выберем другой момент, {name}",
      "ok, pick another moment, {name}"
    ]
  ],
  "myltsi": [
    "AUTHORED",
    "",
    "Restrained focus",
    [
      "{name}, один раунд за раз, спокойно",
      "{name}, one round at a time, steady"
    ],
    [
      "solid trade, спасибо, {name}",
      "solid trade, thanks, {name}"
    ],
    [
      "all good, дальше, {name}",
      "all good, next, {name}"
    ]
  ],
  "kisserek": [
    "AUTHORED",
    "",
    "Short encouraging style",
    [
      "{name}, давай следующий точнее, можем",
      "{name}, play next cleaner, we can do it"
    ],
    [
      "размен в кассу, хорош, {name}",
      "trade right on time, nice, {name}"
    ],
    [
      "норм, работаем, {name}",
      "all good, keep working, {name}"
    ]
  ],
  "pepo": [
    "AUTHORED",
    "",
    "Warm utility coordination",
    [
      "{name}, давайте помогать гранатами, не по одному",
      "{name}, help with utility, don't go one by one"
    ],
    [
      "спасибо за размен, вот так проще, {name}",
      "thanks for the trade, easier that way, {name}"
    ],
    [
      "бывает, подстрахуем, {name}",
      "happens, back each other up, {name}"
    ]
  ],
  "shock": [
    "AUTHORED",
    "",
    "Dry actionable feedback",
    [
      "{name}, сначала исправим свой колл",
      "{name}, fix our own call first"
    ],
    [
      "хороший трейд, решение правильное, {name}",
      "nice trade, right decision, {name}"
    ],
    [
      "принято, конкретнее дальше, {name}",
      "understood, keep it specific, {name}"
    ]
  ],
  "stressarn": [
    "AUTHORED",
    "",
    "Pace and composure",
    [
      "{name}, не разгоняемся без причины, ждём шанс",
      "{name}, don't rush for no reason, wait for a chance"
    ],
    [
      "трейд в тему, держим контроль, {name}",
      "timely trade, keep control, {name}"
    ],
    [
      "окей, спокойно следующий, {name}",
      "okay, steady next, {name}"
    ]
  ],
  "buda": [
    "AUTHORED",
    "",
    "Group motivation",
    [
      "{name}, не рассыпаемся, ещё вместе отыграем",
      "{name}, don't fall apart, keep playing together"
    ],
    [
      "красивый размен, команда помогла, {name}",
      "clean trade, team helped, {name}"
    ],
    [
      "да норм, держимся, {name}",
      "all good, stick together, {name}"
    ]
  ],
  "cass1n": [
    "AUTHORED",
    "",
    "Methodical timing",
    [
      "{name}, проверим тайминг и закуп на следующий",
      "{name}, check timing and buy for next"
    ],
    [
      "точный размен, вовремя, {name}",
      "precise trade, right on time, {name}"
    ],
    [
      "понял, аккуратнее по моменту, {name}",
      "got it, better timing, {name}"
    ]
  ],
  "noktse": [
    "AUTHORED",
    "",
    "Practical leadership",
    [
      "{name}, дайте по одной идее, решим без шума",
      "{name}, one idea each, decide without noise"
    ],
    [
      "размен полезный, держим связь, {name}",
      "useful trade, keep comms up, {name}"
    ],
    [
      "принял, вариант обсудим, {name}",
      "got it, discuss the option, {name}"
    ]
  ],
  "timo": [
    "AUTHORED",
    "",
    "Compact clear comms",
    [
      "{name}, короткая инфа, без лишних коллов",
      "{name}, brief info, no needless calls"
    ],
    [
      "чёткий трейд, wp, {name}",
      "clean trade, wp, {name}"
    ],
    [
      "ок, некст, {name}",
      "ok, next, {name}"
    ]
  ],
  "avid": [
    "AUTHORED",
    "",
    "Reflective reset",
    [
      "{name}, по одному моменту не судим всю игру",
      "{name}, don't judge the game by one play"
    ],
    [
      "хороший размен, есть что повторять, {name}",
      "nice trade, worth repeating, {name}"
    ],
    [
      "бывает, учтём, {name}",
      "happens, learn from it, {name}"
    ]
  ],
  "eraa": [
    "AUTHORED",
    "",
    "Patience and awareness",
    [
      "{name}, не торопимся открываться, смотрим ситуацию",
      "{name}, don't rush exposure, read the situation"
    ],
    [
      "чистый размен, спокойно отыграл, {name}",
      "clean trade, composed play, {name}"
    ],
    [
      "норм, выберем позицию, {name}",
      "all good, pick a position, {name}"
    ]
  ],
  "upe": [
    "AUTHORED",
    "",
    "Plain economy awareness",
    [
      "{name}, на следующий по деньгам определимся",
      "{name}, sort out money for next"
    ],
    [
      "хороший трейд, сохранил шанс, {name}",
      "nice trade, kept a chance, {name}"
    ],
    [
      "окей, закуп вместе, {name}",
      "okay, buy together, {name}"
    ]
  ],
  "bajmi": [
    "AUTHORED",
    "",
    "Light humor and reassurance",
    [
      "{name}, эх, этот раунд в архив, дальше)",
      "{name}, ah, archive that round, next :)"
    ],
    [
      "о, хороший трейд, красавчик, {name}",
      "oh, nice trade, well played, {name}"
    ],
    [
      "{name}, всё норм, бывает)",
      "{name}, all good, happens :)"
    ]
  ],
  "moonwalk": [
    "AUTHORED",
    "",
    "Flexible movement metaphor",
    [
      "{name}, меняем ритм, если старый не заходит",
      "{name}, change the rhythm if the old one fails"
    ],
    [
      "размен красивый, вовремя сменил темп, {name}",
      "clean trade, good pace change, {name}"
    ],
    [
      "понял, подстроимся, {name}",
      "got it, adapt, {name}"
    ]
  ],
  "olimp": [
    "AUTHORED",
    "",
    "Measured perseverance",
    [
      "{name}, не бросаем работу из-за счёта",
      "{name}, don't abandon the work over the score"
    ],
    [
      "стабильный размен, продолжаем, {name}",
      "solid trade, keep going, {name}"
    ],
    [
      "ничего, шаг за шагом, {name}",
      "no worries, step by step, {name}"
    ]
  ],
  "reiko": [
    "AUTHORED",
    "",
    "Compact execution focus",
    [
      "{name}, на следующем чётче исполнение",
      "{name}, sharper execution next"
    ],
    [
      "трейд точный, nice, {name}",
      "precise trade, nice, {name}"
    ],
    [
      "принято, внимательнее, {name}",
      "understood, stay sharp, {name}"
    ]
  ],
  "samey": [
    "AUTHORED",
    "",
    "Sniper economy and timing",
    [
      "{name}, выбираем момент, закуп не ломаем",
      "{name}, pick the moment, don't wreck the buy"
    ],
    [
      "хороший размен, без суеты, {name}",
      "nice trade, no rush, {name}"
    ],
    [
      "ок, по инфе дальше, {name}",
      "ok, play off info next, {name}"
    ]
  ],
  "alpha": [
    "AUTHORED",
    "",
    "Collective planning",
    [
      "{name}, согласуем, кто что делает в следующем",
      "{name}, agree who does what next"
    ],
    [
      "размен полезный, задачи понятны, {name}",
      "useful trade, tasks clear, {name}"
    ],
    [
      "понял, уточним план, {name}",
      "got it, clarify the plan, {name}"
    ]
  ],
  "bl1x1": [
    "AUTHORED",
    "",
    "Short competitive voice",
    [
      "{name}, собрались, некст наш постараемся",
      "{name}, regroup, try to take next"
    ],
    [
      "{name}, чёткий трейд!",
      "{name}, clean trade!"
    ],
    [
      "норм, го, {name}",
      "all good, go, {name}"
    ]
  ],
  "glowiing": [
    "AUTHORED",
    "",
    "Direct adaptive approach",
    [
      "{name}, не повторяем одно решение, меняем подход",
      "{name}, don't repeat the same decision, adapt"
    ],
    [
      "хороший трейд, вовремя перестроился, {name}",
      "nice trade, timely adjustment, {name}"
    ],
    [
      "принял, дальше по ситуации, {name}",
      "got it, adapt as we go, {name}"
    ]
  ],
  "notineki": [
    "AUTHORED",
    "",
    "Friendly quiet support",
    [
      "{name}, всё поправимо, просто вместе следующий",
      "{name}, we can fix it, next together"
    ],
    [
      "спасибо за размен, помог, {name}",
      "thanks for the trade, helped, {name}"
    ],
    [
      "не переживай, играем, {name}",
      "don't worry, play on, {name}"
    ]
  ],
  "c4llm3su3": [
    "AUTHORED",
    "",
    "Playful clipped register",
    [
      "{name}, ладно, reset, следующий",
      "{name}, alright, reset, next"
    ],
    [
      "оо, трейд хорош, {name}",
      "oh, nice trade, {name}"
    ],
    [
      "all good, некст, {name}",
      "all good, next, {name}"
    ]
  ],
  "emiliaqaq": [
    "AUTHORED",
    "",
    "Soft steady tone",
    [
      "{name}, спокойно, ещё есть раунды",
      "{name}, stay calm, rounds left"
    ],
    [
      "{name}, чистый размен, спасибо)",
      "{name}, clean trade, thanks :)"
    ],
    [
      "{name}, всё ок, продолжаем)",
      "{name}, all good, keep playing :)"
    ]
  ],
  "starry": [
    "AUTHORED",
    "",
    "Focus on precision",
    [
      "{name}, следующий точнее по инфе и позициям",
      "{name}, more precise info and positions next"
    ],
    [
      "размен красивый, хороший тайминг, {name}",
      "clean trade, good timing, {name}"
    ],
    [
      "окей, учтём, {name}",
      "okay, noted, {name}"
    ]
  ],
  "westmelon": [
    "AUTHORED",
    "",
    "Casual team-oriented optimism",
    [
      "{name}, не зажимаемся, вместе ещё можем",
      "{name}, don't hold back, we can still do it together"
    ],
    [
      "отличный размен, вот так сыгрались, {name}",
      "great trade, good teamwork, {name}"
    ],
    [
      "бывает, держим связь, {name}",
      "happens, keep comms up, {name}"
    ]
  ],
  "z4kr": [
    "AUTHORED",
    "",
    "Economical sniper phrasing",
    [
      "{name}, не отдаём закуп, играем по инфе",
      "{name}, protect the buy, play off info"
    ],
    [
      "чёткий трейд, хороший момент, {name}",
      "clean trade, good timing, {name}"
    ],
    [
      "ок, следующий спокойно, {name}",
      "ok, steady next, {name}"
    ]
  ],
  "antyvirus": [
    "AUTHORED",
    "",
    "Systematic correction",
    [
      "{name}, уберём повторяющуюся ошибку, дальше проще",
      "{name}, remove the recurring mistake, simpler next"
    ],
    [
      "размен правильный, сработало, {name}",
      "right trade, it worked, {name}"
    ],
    [
      "понял, исправим причину, {name}",
      "got it, fix the cause, {name}"
    ]
  ],
  "fanatyk": [
    "AUTHORED",
    "",
    "Energetic group encouragement",
    [
      "{name}, ещё можно побороться, го вместе",
      "{name}, still a fight left, go together"
    ],
    [
      "{name}, вот это размен, мощно!",
      "{name}, that's a trade, huge!"
    ],
    [
      "да норм, не сдаёмся, {name}",
      "all good, don't give up, {name}"
    ]
  ],
  "mrbeast": [
    "AUTHORED",
    "",
    "Fictional challenge-oriented enthusiasm",
    [
      "{name}, так, задача на следующий: сыграть вместе",
      "{name}, next challenge: play together"
    ],
    [
      "отличный размен, вот это результат, {name}",
      "great trade, that's a result, {name}"
    ],
    [
      "ничего, попробуем ещё раз, {name}",
      "no worries, try again, {name}"
    ]
  ],
  "ishowspeed": [
    "AUTHORED",
    "",
    "Fictional expressive short reactions",
    [
      "{name}, ооо, ладно, соберёмся, ещё играем!",
      "{name}, ohh, alright, regroup, still playing!"
    ],
    [
      "{name}, ВОТ это трейд!",
      "{name}, NOW that's a trade!"
    ],
    [
      "{name}, окей, го дальше!",
      "{name}, okay, go next!"
    ]
  ],
  "ksi": [
    "AUTHORED",
    "",
    "Fictional light competitive banter",
    [
      "{name}, ладно, этот раунд им, следующий постараемся наш",
      "{name}, alright, their round, let's try to take next"
    ],
    [
      "ха, какой размен, красавчик, {name}",
      "ha, what a trade, nice one, {name}"
    ],
    [
      "не парься, играем до конца, {name}",
      "don't worry, play it out, {name}"
    ]
  ],
  "markiplier": [
    "AUTHORED",
    "",
    "Fictional curious measured humor",
    [
      "{name}, так, это не сработало, попробуем другой вариант",
      "{name}, well, that didn't work, try another option"
    ],
    [
      "о, размен получился отлично, {name}",
      "oh, that trade worked beautifully, {name}"
    ],
    [
      "всё нормально, разберёмся, {name}",
      "all good, we'll figure it out, {name}"
    ]
  ],
  "jacksepticeye": [
    "AUTHORED",
    "",
    "Fictional upbeat encouragement",
    [
      "{name}, эй, ещё не конец, держим настрой",
      "{name}, hey, not over yet, keep the energy"
    ],
    [
      "{name}, оо, отличный размен, хорош!",
      "{name}, oh, great trade, nice!"
    ],
    [
      "всё норм, погнали дальше, {name}",
      "all good, let's keep going, {name}"
    ]
  ],
  "moistcr1tikal": [
    "AUTHORED",
    "",
    "Fictional deadpan register",
    [
      "{name}, ну, раунд вышел не лучшим, дальше",
      "{name}, well, not our best round, next"
    ],
    [
      "размен реально чистый, {name}",
      "genuinely clean trade, {name}"
    ],
    [
      "окей, бывает, {name}",
      "okay, happens, {name}"
    ]
  ],
  "caseoh": [
    "AUTHORED",
    "",
    "Fictional humorous reset",
    [
      "{name}, ну ладно, этот раунд забыли, следующий!",
      "{name}, alright, forget that round, next!"
    ],
    [
      "{name}, ого, вот это размен!",
      "{name}, whoa, what a trade!"
    ],
    [
      "всё нормально, ещё играем, {name}",
      "all good, still playing, {name}"
    ]
  ]
}
