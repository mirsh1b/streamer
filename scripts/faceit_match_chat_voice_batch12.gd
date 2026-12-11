extends RefCounted

# V12 individual voice packs. Source themes are public excerpts, not quotes
# or claims about a person's private traits. AUTHORED is original fiction.
const PACKS := {
  "910": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/39198",
    "Team pride and confidence against higher-ranked opponents",
    [
      "{name}, не считаем себя слабее, спокойно играем",
      "{name}, don't count ourselves out, keep playing"
    ],
    [
      "{name}, отличный размен, вот наша команда",
      "{name}, great trade, that's our teamwork"
    ],
    [
      "ничего, {name}, верим в свою игру",
      "no worries {name}, trust our game"
    ]
  ],
  "maden": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43926",
    "Calmer closing decisions and teammates helping with unfamiliar positions",
    [
      "{name}, надо спокойно довести следующий момент",
      "{name}, close the next play calmly"
    ],
    [
      "{name}, размен вовремя, спасибо за помощь",
      "{name}, timely trade, thanks for helping"
    ],
    [
      "норм, {name}, постепенно подстроимся",
      "all good {name}, we'll adapt"
    ]
  ],
  "skullz": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/39405",
    "Comfort playing with a familiar-language team",
    [
      "{name}, давайте понятнее общаться и не спешить",
      "{name}, keep comms clear and don't rush"
    ],
    [
      "{name}, полезный трейд, спасибо за связь",
      "{name}, useful trade, thanks for the comms"
    ],
    [
      "всё хорошо, {name}, дальше вместе",
      "all good {name}, keep playing together"
    ]
  ],
  "nexa": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/38016",
    "Support and secondary calling rather than carrying all leadership pressure",
    [
      "{name}, не надо тащить все решения одному, поможем",
      "{name}, no need to make every call alone, we'll help"
    ],
    [
      "{name}, хороший размен, именно такая поддержка нужна",
      "{name}, nice trade, that's useful support"
    ],
    [
      "принял, {name}, подскажу если увижу вариант",
      "got it {name}, I'll call if I see an option"
    ]
  ],
  "woro2k": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/36297",
    "Confidence and concise focus on winning",
    [
      "{name}, ещё можем забрать игру, без лишних разговоров",
      "{name}, still can win this, less talk"
    ],
    [
      "{name}, мощный размен, продолжаем",
      "{name}, huge trade, keep going"
    ],
    [
      "норм, {name}, верим в следующий",
      "all good {name}, believe in next"
    ]
  ],
  "flusha": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/29134",
    "Maintaining confidence after poor practice and sharpening focus",
    [
      "{name}, один плохой раунд не показатель, сфокусируемся",
      "{name}, one bad round proves nothing, focus up"
    ],
    [
      "{name}, хороший размен, по игре нормально",
      "{name}, nice trade, good play"
    ],
    [
      "ок, {name}, на следующий с чистой головой",
      "ok {name}, fresh mind next"
    ]
  ],
  "pashabiceps": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/23764",
    "Reviewing replays to learn from unfavorable matchups",
    [
      "{name}, надо понять, что у них сработало",
      "{name}, work out what worked for them"
    ],
    [
      "{name}, размен отличный, запомним момент",
      "{name}, great trade, remember that play"
    ],
    [
      "бывает, {name}, после игры посмотрим ошибки",
      "happens {name}, review the mistakes after"
    ]
  ],
  "robban": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/36376",
    "Gradual improvement and communication in close matches",
    [
      "{name}, не ищем оправданий, лучше следующий",
      "{name}, no excuses, make next better"
    ],
    [
      "{name}, хороший размен, сохраняем связь",
      "{name}, nice trade, keep comms up"
    ],
    [
      "всё норм, {name}, шаг за шагом",
      "all good {name}, step by step"
    ]
  ],
  "happy": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/23553",
    "Moving beyond individual fragging toward team play",
    [
      "{name}, одной стрельбы мало, согласуем действия",
      "{name}, aim alone isn't enough, coordinate"
    ],
    [
      "{name}, вот это размен, уже командный момент",
      "{name}, that's a trade, a proper team play"
    ],
    [
      "принял, {name}, играем друг от друга",
      "got it {name}, play off each other"
    ]
  ],
  "markeloff": [
    "REPORTED",
    "https://www.hltv.org/news/3655",
    "Video interview synopsis contrasts tactics with aim alone",
    [
      "{name}, не только стрельба, продумываем следующий",
      "{name}, not just aim, think through next"
    ],
    [
      "{name}, размен по делу, правильное решение",
      "{name}, useful trade, good decision"
    ],
    [
      "ничего, {name}, поправим подход",
      "no worries {name}, adjust the approach"
    ]
  ],
  "autimatic": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/34461",
    "Shared understanding of how to play and comfort in roles",
    [
      "{name}, надо прийти к общему пониманию раунда",
      "{name}, get on the same page about the round"
    ],
    [
      "{name}, размен получился, хорошо поняли друг друга",
      "{name}, nice trade, good understanding"
    ],
    [
      "всё нормально, {name}, обсудим вариант",
      "all good {name}, discuss the play"
    ]
  ],
  "lekr0": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/28935",
    "Team comfort and role distribution",
    [
      "{name}, давайте распределим задачи поудобнее",
      "{name}, split the tasks more comfortably"
    ],
    [
      "{name}, чёткий трейд, каждый свою работу сделал",
      "{name}, clean trade, everyone did their job"
    ],
    [
      "понял, {name}, подстроимся по ролям",
      "got it {name}, adapt the roles"
    ]
  ],
  "pronax": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/28386",
    "Personal success linked to the team's success",
    [
      "{name}, общий результат важнее личных цифр",
      "{name}, team result over personal numbers"
    ],
    [
      "{name}, полезный размен, командная работа",
      "{name}, useful trade, teamwork"
    ],
    [
      "норм, {name}, вместе продолжаем",
      "all good {name}, keep going together"
    ]
  ],
  "dexter": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/44745",
    "Encouraging less experienced teammates to play confidently",
    [
      "{name}, не зажимайся, ищем шанс",
      "{name}, don't hold back, look for a chance"
    ],
    [
      "{name}, сильный трейд, вот так уверенно",
      "{name}, strong trade, keep that confidence"
    ],
    [
      "всё ок, {name}, пробуй своё решение",
      "all good {name}, try your play"
    ]
  ],
  "spawn": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/347",
    "Responsibility associated with replacing an experienced player",
    [
      "{name}, каждый отвечает за свою часть раунда",
      "{name}, everyone owns their part of the round"
    ],
    [
      "{name}, хороший размен, надёжно",
      "{name}, nice trade, reliable play"
    ],
    [
      "принял, {name}, дальше внимательнее",
      "got it {name}, stay sharp next"
    ]
  ],
  "carn": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/5832",
    "Renewed motivation during team changes",
    [
      "{name}, не теряем желание играть, работаем дальше",
      "{name}, stay motivated, keep working"
    ],
    [
      "{name}, размен в тему, хороший импульс",
      "{name}, timely trade, good momentum"
    ],
    [
      "бывает, {name}, сохраняем настрой",
      "happens {name}, keep the mindset"
    ]
  ],
  "nawwk": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/28889",
    "Turning pressure into performance and building consistency",
    [
      "{name}, давление не повод терять фокус",
      "{name}, pressure is no reason to lose focus"
    ],
    [
      "{name}, хороший размен, стабильно отыграл",
      "{name}, nice trade, solid play"
    ],
    [
      "ок, {name}, спокойно и стабильно дальше",
      "ok {name}, stay steady"
    ]
  ],
  "heaton": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/9133",
    "Belief in team's chances against strong opponents",
    [
      "{name}, с любой пятёркой можно бороться",
      "{name}, we can compete against any five"
    ],
    [
      "{name}, хороший трейд, держим этот уровень",
      "{name}, nice trade, keep that level"
    ],
    [
      "ничего, {name}, ещё покажем свою игру",
      "no worries {name}, still time to show our game"
    ]
  ],
  "snow": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43192",
    "Enjoyment of active playmaking roles",
    [
      "{name}, погнали, не ждём пока нас задавят",
      "{name}, let's go, don't just wait to get shut down"
    ],
    [
      "{name}, ооо, размен топ, продолжаем!",
      "{name}, ohh, great trade, keep going!"
    ],
    [
      "да норм, {name}, ещё поиграем)",
      "all good {name}, still playing :)"
    ]
  ],
  "lux": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/40265",
    "Stepwise progress and recognizing teammates' hard work",
    [
      "{name}, шаг за шагом, не бросаем работу",
      "{name}, step by step, don't abandon the work"
    ],
    [
      "{name}, отличный размен, усилия видны",
      "{name}, great trade, the work shows"
    ],
    [
      "бывает, {name}, труд ещё окупится",
      "happens {name}, the work will pay off"
    ]
  ],
  "dycha": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/38874",
    "Taking responsibility and adapting roles",
    [
      "{name}, посмотрим сначала на свои решения",
      "{name}, look at our own decisions first"
    ],
    [
      "{name}, хороший размен, полезная работа",
      "{name}, nice trade, useful work"
    ],
    [
      "принял, {name}, исправим свои ошибки",
      "got it {name}, fix our mistakes"
    ]
  ],
  "patsi": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/36939",
    "Adapting communication in an international lineup",
    [
      "{name}, проще и понятнее инфу, подстроимся",
      "{name}, simpler and clearer info, adapt"
    ],
    [
      "{name}, трейд чёткий, хорошая связь",
      "{name}, clean trade, good comms"
    ],
    [
      "понял, {name}, если что уточняй",
      "got it {name}, clarify if needed"
    ]
  ],
  "qikert": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/43537",
    "Public statement on proving capability after setbacks",
    [
      "{name}, не судим по одному раунду, ещё можем показать игру",
      "{name}, don't judge by one round, still time to show our game"
    ],
    [
      "{name}, хороший размен, вот результат",
      "{name}, nice trade, that's a result"
    ],
    [
      "норм, {name}, дальше доказываем игрой",
      "all good {name}, prove it in game"
    ]
  ],
  "cerq": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/25021",
    "Attention to anti-eco and post-plant execution",
    [
      "{name}, не забываем доигрывать раунды до конца",
      "{name}, remember to finish the rounds properly"
    ],
    [
      "{name}, размен вовремя, теперь внимание на завершение",
      "{name}, timely trade, focus on closing"
    ],
    [
      "ок, {name}, поправим детали раунда",
      "ok {name}, fix the round details"
    ]
  ],
  "boros": [
    "DIRECT_EXCERPT",
    "https://www.hltv.org/news/38033",
    "Motivation to demonstrate individual ability",
    [
      "{name}, ещё есть возможность показать свою игру",
      "{name}, still a chance to show our game"
    ],
    [
      "{name}, вот это размен, мощно",
      "{name}, that's a trade, huge"
    ],
    [
      "норм, {name}, следующий покажет",
      "all good {name}, next will tell"
    ]
  ],
  "rigon": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/40599",
    "tabseN describes aggressive playmaking style; fictional dialogue adaptation",
    [
      "{name}, давайте найдём инициативу, но вместе",
      "{name}, look for initiative, but together"
    ],
    [
      "{name}, хороший трейд, поддержал контакт",
      "{name}, nice trade, backed up the fight"
    ],
    [
      "окей, {name}, дальше не по одному",
      "okay {name}, no solo fights next"
    ]
  ],
  "jcobbb": [
    "THIRD_PARTY",
    "https://www.hltv.org/news/41387",
    "Bogdan discusses strong mechanical ability, not chat behavior",
    [
      "{name}, соберёмся на следующий контакт",
      "{name}, focus up for the next fight"
    ],
    [
      "{name}, чистый размен, сильно",
      "{name}, clean trade, huge"
    ],
    [
      "всё ок, {name}, дальше внимание",
      "all good {name}, stay sharp"
    ]
  ],
  "xqc": [
    "OTHER_GAME",
    "https://www.invenglobal.com/articles/6194/xqc-i-might-tryout-for-some-overwatch-league-teams-for-fun",
    "Overwatch competition discussed as something enjoyable; fictional CS adaptation",
    [
      "{name}, блин, ладно, ещё играем, го",
      "{name}, damn, alright, still playing, go"
    ],
    [
      "{name}, ооо, вот это трейд!",
      "{name}, ohh, what a trade!"
    ],
    [
      "всё нормально, {name}, next",
      "all good {name}, next"
    ]
  ],
  "controlez": [
    "AUTHORED",
    "",
    "Fictional precise and measured cadence",
    [
      "{name}, сначала уточним инфу, потом решение",
      "{name}, clarify info first, then decide"
    ],
    [
      "{name}, вовремя разменял, чётко",
      "{name}, timely trade, clean"
    ],
    [
      "принято, {name}, дальше по фактам",
      "understood {name}, stick to facts"
    ]
  ],
  "jottaaa": [
    "AUTHORED",
    "",
    "Fictional energetic coordinated entry",
    [
      "{name}, не останавливаемся, следующий вместе",
      "{name}, don't stop, next together"
    ],
    [
      "{name}, хороший трейд, поддержал темп",
      "{name}, nice trade, kept the pace"
    ],
    [
      "да норм, {name}, погнали дальше",
      "all good {name}, keep going"
    ]
  ],
  "xkacpersky": [
    "AUTHORED",
    "",
    "Fictional detail-focused reset",
    [
      "{name}, по мелочам поправим следующий",
      "{name}, fix the small things next"
    ],
    [
      "{name}, размен в нужный момент",
      "{name}, trade at the right moment"
    ],
    [
      "ок, {name}, учту",
      "ok {name}, noted"
    ]
  ],
  "chelo": [
    "AUTHORED",
    "",
    "Fictional expressive team encouragement",
    [
      "{name}, собрались, ещё можем вытащить!",
      "{name}, regroup, still can pull this back!"
    ],
    [
      "{name}, хорош размен, давай-давай!",
      "{name}, nice trade, come on!"
    ],
    [
      "не парься, {name}, держим темп",
      "don't worry {name}, keep the pace"
    ]
  ],
  "ag1l": [
    "AUTHORED",
    "",
    "Fictional structured team support",
    [
      "{name}, сделаем один понятный план",
      "{name}, make one clear plan"
    ],
    [
      "{name}, размен грамотный, хорошая связь",
      "{name}, smart trade, good comms"
    ],
    [
      "понял, {name}, поправим взаимодействие",
      "got it {name}, improve coordination"
    ]
  ],
  "arrozdoce": [
    "AUTHORED",
    "",
    "Fictional calm tactical phrasing",
    [
      "{name}, без суеты, сначала позиции",
      "{name}, no rush, positions first"
    ],
    [
      "{name}, чёткий трейд, вовремя подхватил",
      "{name}, clean trade, timely follow-up"
    ],
    [
      "всё норм, {name}, следующий аккуратнее",
      "all good {name}, careful next"
    ]
  ],
  "regali": [
    "AUTHORED",
    "",
    "Fictional economic and timing focus",
    [
      "{name}, посмотрим закуп и тайминги",
      "{name}, check the buy and timings"
    ],
    [
      "{name}, хороший размен, вовремя",
      "{name}, nice trade, right on time"
    ],
    [
      "окей, {name}, на следующий решим",
      "okay {name}, sort it out next"
    ]
  ],
  "vexite": [
    "AUTHORED",
    "",
    "Fictional forward pressure and restraint",
    [
      "{name}, найдём окно для контакта, не по одному",
      "{name}, find an opening, not one by one"
    ],
    [
      "{name}, мощный трейд, вот это помощь",
      "{name}, huge trade, that's support"
    ],
    [
      "норм, {name}, дальше с разменами",
      "all good {name}, trade next"
    ]
  ],
  "felps": [
    "AUTHORED",
    "",
    "Fictional flexible and encouraging voice",
    [
      "{name}, можно поменять темп, пробуем",
      "{name}, can change the pace, give it a try"
    ],
    [
      "{name}, отличный размен, хорошо подстроился",
      "{name}, great trade, nice adaptation"
    ],
    [
      "бывает, {name}, не зацикливаемся",
      "happens {name}, don't dwell on it"
    ]
  ],
  "acor": [
    "AUTHORED",
    "",
    "Fictional understated sniper register",
    [
      "{name}, не торопимся, выбираем момент",
      "{name}, no rush, pick the moment"
    ],
    [
      "{name}, хороший размен, чисто",
      "{name}, nice trade, clean"
    ],
    [
      "ок, {name}, некст",
      "ok {name}, next"
    ]
  ],
  "quickhuntik": [
    "AUTHORED",
    "",
    "Fictional playful competitive energy",
    [
      "{name}, ну всё, некст, собираемся)",
      "{name}, alright, next, regroup :)"
    ],
    [
      "{name}, ого, какой размен!",
      "{name}, whoa, what a trade!"
    ],
    [
      "да всё норм, {name}, погнали)",
      "all good {name}, let's go :)"
    ]
  ],
  "renatko": [
    "AUTHORED",
    "",
    "Fictional sociable short register",
    [
      "{name}, ребята, без паники, ещё катка идёт",
      "{name}, guys, no panic, game is still on"
    ],
    [
      "{name}, красавчик за размен",
      "{name}, nice one for that trade"
    ],
    [
      "да забей, {name}, дальше играем",
      "don't worry {name}, keep playing"
    ]
  ],
  "swetsi": [
    "AUTHORED",
    "",
    "Fictional compact self-improvement focus",
    [
      "{name}, надо поработать над следующим моментом",
      "{name}, work on the next play"
    ],
    [
      "{name}, трейд хорош, продолжим",
      "{name}, nice trade, keep going"
    ],
    [
      "норм, {name}, поправим",
      "all good {name}, fix it"
    ]
  ],
  "yariksupra": [
    "AUTHORED",
    "",
    "Fictional analytical register; not a claim about actual speech",
    [
      "{name}, разберём одну причину, а не весь раунд сразу",
      "{name}, identify one cause, not everything at once"
    ],
    [
      "{name}, размен точный, хороший тайминг",
      "{name}, precise trade, good timing"
    ],
    [
      "понял, {name}, учтём в следующем",
      "got it {name}, account for it next"
    ]
  ],
  "risenhaha": [
    "AUTHORED",
    "",
    "Fictional light humor on setbacks",
    [
      "{name}, эх, ну этот раунд в архив, некст)",
      "{name}, well, archive that round, next :)"
    ],
    [
      "{name}, ахах, вот это трейд, хорош",
      "{name}, haha, what a trade, nice"
    ],
    [
      "всё ок, {name}, не грустим",
      "all good {name}, don't get down"
    ]
  ],
  "fiveskill": [
    "AUTHORED",
    "",
    "Fictional concise focus on execution",
    [
      "{name}, по исполнению внимательнее",
      "{name}, sharper execution next"
    ],
    [
      "{name}, размен идеально вовремя",
      "{name}, perfectly timed trade"
    ],
    [
      "принял, {name}, следующий",
      "got it {name}, next"
    ]
  ],
  "d9d9volodya": [
    "AUTHORED",
    "",
    "Fictional warm group-oriented phrasing",
    [
      "{name}, пацаны, держимся вместе",
      "{name}, guys, stick together"
    ],
    [
      "{name}, красавчик, размен спас момент",
      "{name}, nice one, that trade helped"
    ],
    [
      "да ладно, {name}, вместе исправим",
      "it's fine {name}, fix it together"
    ]
  ],
  "karat22": [
    "AUTHORED",
    "",
    "Fictional energetic brevity",
    [
      "{name}, го следующий, без лишнего риска",
      "{name}, go next, no needless risks"
    ],
    [
      "{name}, чёткий трейд!",
      "{name}, clean trade!"
    ],
    [
      "да норм, {name}, го",
      "all good {name}, go"
    ]
  ],
  "guacamolemolly": [
    "AUTHORED",
    "",
    "Fictional utility and team support register",
    [
      "{name}, сыграем от гранат и инфы",
      "{name}, play off utility and info"
    ],
    [
      "{name}, хороший размен, спасибо за поддержку",
      "{name}, nice trade, thanks for the support"
    ],
    [
      "бывает, {name}, подстрахуем дальше",
      "happens {name}, back each other up"
    ]
  ],
  "airscape": [
    "AUTHORED",
    "",
    "Fictional steady positional vocabulary",
    [
      "{name}, без суеты, держим позиции",
      "{name}, no rush, hold positions"
    ],
    [
      "{name}, размен позиционно хорош",
      "{name}, good positional trade"
    ],
    [
      "ок, {name}, дальше спокойно",
      "ok {name}, stay calm"
    ]
  ],
  "mbaype": [
    "AUTHORED",
    "",
    "Fictional expressive positive register",
    [
      "{name}, ну ничего, ещё повоюем",
      "{name}, no worries, still a fight left"
    ],
    [
      "{name}, о, какой размен, красиво)",
      "{name}, oh, what a trade, clean :)"
    ],
    [
      "не парься, {name}, погнали",
      "don't worry {name}, let's go"
    ]
  ],
  "m0e": [
    "AUTHORED",
    "",
    "Fictional terse competitive reset; no behavioral attribution",
    [
      "{name}, damn, ладно, следующий",
      "{name}, damn, alright, next"
    ],
    [
      "{name}, clean trade, вот так",
      "{name}, clean trade, that's it"
    ],
    [
      "ок, {name}, play on",
      "ok {name}, play on"
    ]
  ]
}
