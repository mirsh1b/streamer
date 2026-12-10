extends RefCounted

# Authored bilingual topic banks; situations are composed, not thousands of
# near-identical stored strings. No dependency on world or UI scripts.
const TOPICS := {
	"HELLO": {"ru":["Ку, как дела?","Привет, как настроение?"],"en":["Hey, how are you?","Hi, how's your day?"],"answer_ru":["нормально, спасибо, ты как?","всё в порядке, как сам?","норм, сегодня стараюсь не перегружаться","всё гуд, что нового у тебя?","на связи, рассказывай","потихоньку, день как день"],"answer_en":["All good, how about you?","Doing fine, how are you?","All good, trying not to overdo it today.","Doing fine, what's new with you?","I'm around, what's up?","Getting on with the day."],"words":["привет","здаров","салам","как дела","настроение","hello","hey","hi"]},
	"PLAY": {"ru":["Го FACEIT в пати?","Сыграем одну катку?"],"en":["Want to queue FACEIT?","Play a match together?"],"answer_ru":["если по эло и ролям подходим, можно обсудить","сначала проверь, можем ли собрать пати","если всё по правилам, можем обсудить совместную игру","проверь свободные слоты и доступность перед инвайтом","лучше сначала понять, получится ли собрать нормальную пятёрку","совместная игра возможна, если расписание и рейтинг позволяют"],"answer_en":["If our Elo and roles fit, we can discuss it.","Check whether we can form a party first.","If the rules allow it, we can discuss playing together.","Check available slots and availability before inviting.","First see whether we can form a decent five.","We can play together if schedule and rating allow it."],"words":["фейсит","фэйсит","faceit","пати","катк","го играть","queue","play together","stack","дуо"]},
	"EVENT": {"ru":["Как проходит турнир?","Как настрой перед турниром?"],"en":["How's the tournament going?","Ready for the tournament?"],"answer_ru":["главное сейчас сыграть свою игру, посмотрим по результатам","на турнире всё решают подготовка и конкретные матчи","важно не выгореть между матчами, каждый этап требует подготовки","на группах главное не терять концентрацию после лёгких раундов","сильных соперников надо разбирать заранее","от результата одной карты не стоит делать вывод о всём турнире"],"answer_en":["The goal is to play our game; results will tell.","Preparation and the actual matches matter most.","Avoid burning out between matches; every stage needs preparation.","Stay focused in groups even after easy rounds.","Study tough opponents in advance.","One map doesn't define an entire tournament."],"words":["турнир","мейджор","major","tournament","буткемп","bootcamp"]},
	"TRAIN": {"ru":["Как ты тренируешься?","Как лучше построить тренировки?"],"en":["How do you train?","How should I structure practice?"],"answer_ru":["лучше короткая осознанная тренировка, чем часы без цели","раздели разминку, механику и разбор ошибок","выбери один слабый навык на занятие и проверь прогресс","перед матчами достаточно нормальной разминки, не убивай руки","в конце тренировки запиши пару ошибок, завтра вернись к ним","регулярность важнее марафона на десять часов"],"answer_en":["Focused short sessions beat mindless hours.","Separate warmup, mechanics and reviewing mistakes.","Pick one weak skill per session and check your progress.","Warm up before matches without exhausting your hands.","Note a couple of mistakes and revisit them tomorrow.","Consistency beats a ten-hour marathon."],"words":["трениров","трениру","practice","training","совет","advice"]},
	"PRAISE": {"ru":["Красавчик, уважаю твою игру.","Хорошо сыграл, респект!"],"en":["Respect, I like your game.","Well played, nice job!"],"answer_ru":["спасибо, приятно слышать","спс, есть над чем ещё работать","ценю, что заметил","спасибо, надеюсь дальше будет ещё лучше","приятно, но расслабляться рано","спасибо за поддержку, будем работать"],"answer_en":["Thanks, appreciate it.","Thanks, still plenty to work on.","Appreciate you noticing.","Thanks, hope to keep improving.","Nice to hear, but too early to relax.","Thanks for the support; we'll keep working."],"words":["красав","красава","молодец","легенд","респект","respect","gg","nice game","хорошо сыграл"]},
	"APOLOGY": {"ru":["Сорян, если отвлёк.","Извини за прошлый разговор."],"en":["Sorry for interrupting.","Sorry about our last conversation."],"answer_ru":["ладно, забыли, дальше нормально общаемся","ничего, главное не повторять","бывает, давай просто без повторений","принял, лучше обсуждать спокойно","спасибо, что написал об этом","хорошо, посмотрим как дальше пойдёт"],"answer_en":["All right, let's move on.","It's fine, just don't repeat it.","It happens; let's not repeat it.","Accepted, let's discuss things calmly.","Thanks for bringing it up.","All right, let's see how things go."],"words":["сорян","извини","прости","sorry","my bad"]},
	"TEAM": {"ru":["Что важно при выборе команды?","Как попасть в состав?"],"en":["What matters when choosing a team?","How do I make a roster?"],"answer_ru":["смотри на роли, стабильность и совместимость, а не только эло","нужны реальные результаты и готовность работать в составе","на просмотре покажи, что умеешь слушать капитана","узнай заранее, какая роль реально свободна","важно совпасть по графику, а не только по амбициям","сначала сыграй несколько пробных карт, потом обсуждай контракт"],"answer_en":["Look at roles, consistency and fit, not just Elo.","You need results and willingness to work with a roster.","Show you can listen to the captain during a trial.","Find out which role is actually vacant.","Schedules need to match, not only ambitions.","Play a few trial maps before discussing a contract."],"words":["команд","состав","контракт","roster","team","трансфер"]},
	"ROLE": {"ru":["Как выбрать свою роль?","Как договориться о позиции в матче?"],"en":["How do I choose my role?","How should we negotiate positions?"],"answer_ru":["лучше заранее договориться о ролях и запасной позиции","выбирай роль по сильным сторонам, а не только по желаниям","если спор за позицию, предложи сыграть разные карты по очереди","командная роль должна закрывать дыру в составе","не бери AWP просто потому что хочется красивых киллов","на каждой карте приготовь альтернативный спот"],"answer_en":["Agree on roles and a backup position before the match.","Pick roles based on strengths, not just preferences.","If positions clash, propose rotating across maps.","Your role should fill a gap in the roster.","Don't pick AWP just for flashy kills.","Prepare an alternative spot on each map."],"words":["роль","роли","позици","role","position"]},
	"AWP": {"ru":["Как стать стабильнее с AWP?","Что важнее для снайпера?"],"en":["How can I improve with the AWP?","What matters most for an AWPer?"],"answer_ru":["первый выстрел и безопасная смена позиции важнее лишнего пика","не репикай автоматически, меняй угол после контакта","держи дистанцию, на которой не отдашь размен бесплатно","после промаха лучше уйти за укрытие, чем пытаться исправить всё сразу","учись играть без дорогого оружия, если банк не позволяет","смотри на тайминг и помощь тиммейта, не только на прицел"],"answer_en":["First-shot accuracy and safe repositioning matter.","Don't automatically repeek; change your angle after contact.","Hold a distance where you won't give away an easy trade.","After missing, return to cover rather than forcing it.","Learn to play without expensive weapons when money is tight.","Watch timings and teammate support, not just crosshair placement."],"words":["awp","авап","авп","снайпер"]},
	"AIM": {"ru":["Как улучшить аим?","Что делать с нестабильной стрельбой?"],"en":["How do I improve aim?","How can I make my shooting consistent?"],"answer_ru":["отработай остановку перед выстрелом и точность, потом скорость","лучше стабильные попадания, чем бесконечная смена сенсы","проверь, держишь ли прицел на высоте головы перед контактом","не спеши со вторым выстрелом, если первый не попал","раздели короткие серии на точность и контроль спрея","не меняй чувствительность после каждой плохой карты"],"answer_en":["Practice stopping before firing, then build speed.","Consistent hits beat endlessly changing sensitivity.","Check head-height crosshair placement before contact.","Don't rush the second shot after missing the first.","Separate accuracy drills from spray-control drills.","Don't change sensitivity after every bad map."],"words":["аим","aim","стрельб","сенс","sensitivity"]},
	"UTILITY": {"ru":["Как учить раскидки?","Какие гранаты лучше тренить?"],"en":["How should I learn lineups?","Which utility should I practice?"],"answer_ru":["начни с полезных смоков и флешек для своих позиций","важно не только знать гранату, но и понимать её тайминг","оставляй гранату на ретейк, если план этого требует","разучи флешки для партнёра, а не только для себя","проверь, успеешь ли кинуть смок до вражеского контакта","научись нескольким простым раскидкам, которые используешь каждый матч"],"answer_en":["Start with useful smokes and flashes for your positions.","Know when to throw utility, not just the lineup.","Save utility for a retake if the plan requires it.","Learn flashes for teammates, not just yourself.","Check whether your smoke lands before enemy contact.","Learn a few simple lineups you'll actually use each match."],"words":["раскид","гранат","смок","флеш","utility","lineup","smoke","flash"]},
	"MOVEMENT": {"ru":["Как улучшить мувмент?","Как отработать контрстрейф?"],"en":["How do I improve movement?","How do I practice counter-strafing?"],"answer_ru":["отдельно тренируй остановку, выходы из-за угла и возврат в укрытие","не стреляй на ходу, пока не контролируешь остановку","следи, сколько времени остаёшься открытым после пика","отдельно потренируй короткий стрейф и остановку","выходи из угла на осознанной дистанции, а не на автомате","сначала контролируй скорость, потом добавляй сложные пики"],"answer_en":["Practice stopping, corner peeks and returning to cover.","Don't shoot on the move before mastering your stop.","Track how long you're exposed after peeking.","Drill short strafes and stops separately.","Choose your peek distance deliberately.","Control speed first, then add complex peeks."],"words":["мувмент","контрстрейф","movement","counter-straf","передвиж"]},
	"MAP": {"ru":["Как лучше изучать карты?","Как расширить маппул?"],"en":["How do I learn maps?","How do I expand my map pool?"],"answer_ru":["на одной карте отработай обе стороны и несколько позиций","разбери базовые тайминги, ротации и точки контакта","сравни, где можно быстро помочь соседней позиции","научись стандартным выходам до сложных заготовок","запомни пути безопасного отхода с каждого плэнта","разбирай карту по ситуациям: ранний раунд, мидраунд, ретейк"],"answer_en":["Learn both sides and several positions on one map first.","Review timings, rotations and contact points.","Compare where you can quickly help adjacent positions.","Learn standard executes before complex setups.","Know safe escape routes from each site.","Study early round, mid-round and retakes separately."],"words":["маппул","карт","map pool","maps","map"]},
	"DEMO": {"ru":["Как правильно смотреть демки?","Что искать при разборе реплея?"],"en":["How do I review demos?","What should I look for in replays?"],"answer_ru":["записывай причину каждой плохой смерти и решение, которое мог принять","сравни своё решение с тем, какую информацию имел в тот момент","посмотри пару раундов с точки зрения соперника","отдели плохое решение от просто проигранной дуэли","не смотри только хайлайты, полезнее обычные ошибки","найди повторяющийся паттерн и потренируй именно его"],"answer_en":["Record why each bad death happened and a possible better decision.","Judge decisions using the information available at the time.","Watch a few rounds from the opponent's perspective.","Separate a poor decision from a lost duel.","Ordinary mistakes are more useful than just highlights.","Find a recurring pattern and practice that specifically."],"words":["демк","репле","demo","replay","vod"]},
	"IGL": {"ru":["Как научиться коллить?","Что важно для капитана?"],"en":["How do I learn to call?","What matters for an IGL?"],"answer_ru":["коллы должны быть короткими, понятными и с запасным планом","слушай инфу игроков и меняй план, а не кричи громче","не меняй колл каждую секунду, дай людям выполнить план","проверь, что у всех есть гранаты и понятные обязанности","после раунда спроси, где план сломался","у хорошего капитана есть простой вариант на случай потери первого игрока"],"answer_en":["Calls need to be short, clear and have a backup plan.","Listen to information and adjust the plan.","Don't change calls every second; let people execute.","Check utility and clear responsibilities.","Ask where the plan broke after the round.","A good IGL has a simple backup after losing the first player."],"words":["капитан","колл","igl","calling","call"]},
	"ECONOMY": {"ru":["Когда лучше делать эко?","Как правильно решать, покупать ли оружие?"],"en":["When should we eco?","How should we decide on a buy?"],"answer_ru":["смотри на общий банк команды, а не только на свои деньги","согласуй закуп всей пятёрки, чтобы не ломать следующий раунд","если один игрок не может закупиться, решайте вместе","при слабом закупе играйте под размен и близкую дистанцию","не рискуй сохранённым оружием без причины","планируй следующий закуп ещё до начала текущего раунда"],"answer_en":["Look at the team's money, not just yours.","Coordinate the whole team's buy to protect the next round.","If one player can't buy, decide together.","On a weak buy, play for trades and close-range fights.","Don't risk saved weapons without a reason.","Plan the next buy before the current round starts."],"words":["эконом","закуп","эко","eco","buy","force"]},
	"CLUTCH": {"ru":["Как играть клатчи спокойнее?","Что делать в ситуации один против двух?"],"en":["How do I stay calm in clutches?","How do I approach a 1v2?"],"answer_ru":["изолируй дуэли и не показывайся обоим одновременно","считай время и информацию, не торопись без причины","не делай лишний шум, если враг не знает твою позицию","после первого контакта не стой там же без причины","если времени мало, выбери реалистичный план, а не идеальный","иногда сохранение оружия полезнее безнадёжной попытки"],"answer_en":["Isolate duels; don't expose yourself to both opponents.","Track time and information instead of rushing.","Avoid unnecessary noise if enemies don't know your position.","Don't stay in the same spot after first contact without a reason.","With little time, choose a realistic plan.","Sometimes saving a weapon beats a hopeless attempt."],"words":["клатч","clutch","1v2","один против"]},
	"TILT": {"ru":["Как справляться с тильтом?","Что делать после серии поражений?"],"en":["How do I handle tilt?","What after a losing streak?"],"answer_ru":["сделай паузу, не пытайся сразу отыграть всё эло","после нескольких плохих игр лучше перерыв и разбор","поставь себе лимит матчей на плохой день","не принимай решения о смене роли на эмоциях","не отвечай на токсичность в раунде, лучше замуть и играй","сначала восстанови концентрацию, потом возвращайся в поиск"],"answer_en":["Take a break; don't try to win all the Elo back immediately.","After several bad games, pause and review.","Set a match limit for a bad day.","Don't change roles based on frustration.","Mute toxicity instead of arguing mid-round.","Recover your focus before queueing again."],"words":["тильт","tilt","лузстрик","losing streak","серии пораж"]},
	"ELO": {"ru":["Как стабильнее поднимать Elo?","Что важнее рейтинга?"],"en":["How do I gain Elo consistently?","What matters more than rating?"],"answer_ru":["эло подтянется за стабильной игрой, не гоняйся за одной цифрой","смотри на решения и длинную дистанцию, а не один вечер","смотри на средний результат за неделю, а не за один матч","не лезь в поиск, если устал и теряешь концентрацию","подбирай людей, с которыми стабильно получается размениваться","не жертвуй качеством решений ради личной статистики"],"answer_en":["Elo follows consistency; don't chase a number.","Focus on decisions and the long run, not one evening.","Look at a weekly average rather than one match.","Don't queue when tired and losing focus.","Find players you can reliably trade with.","Don't sacrifice decision quality for personal stats."],"words":["эло","elo","рейтинг","rating"]},
	"RANK": {"ru":["Как пробиться в топ-10?","Что нужно для высокого места в ладдере?"],"en":["How do I reach top 10?","What does a high ladder rank take?"],"answer_ru":["топ требует стабильности на большой дистанции и сильных соперников","место в ладдере надо подтверждать результатами, а не словами","на высоком месте ошибки стоят дороже, поэтому важна дисциплина","сильные игроки не обязаны катать с каждым, заслужи доверие","следи за уровнем соперников, а не только за количеством побед","попадание в топ ещё надо удержать на дистанции"],"answer_en":["Top ranks require long-term consistency against strong opponents.","Prove your ladder position with results.","Mistakes cost more at high ranks, so discipline matters.","Strong players don't owe everyone a party; earn trust.","Watch opponent quality, not just win counts.","Reaching the top is only the start; you have to stay there."],"words":["топ-","топ ","top 10","top-","ladder","ладдер"]},
	"REST": {"ru":["Успеваешь отдыхать?","Как восстанавливаешься после игр?"],"en":["Do you get enough rest?","How do you recover after matches?"],"answer_ru":["без нормального сна реакция и решения проседают","лучше отдохнуть, чем играть уставшим ради количества матчей","после длинной серии лучше пройтись и отвлечься","не путай мотивацию с реальной готовностью к матчу","оставляй время без компьютера, особенно после турнира","если падает концентрация, сегодня лучше закончить"],"answer_en":["Poor sleep hurts reactions and decisions.","Rest beats grinding matches while exhausted.","After a long streak, walk away for a while.","Don't confuse motivation with readiness.","Leave time away from the PC, especially after events.","If concentration drops, end the session today."],"words":["отдых","восстанав","устал","сон","sleep","rest","recover"]},
	"STREAM": {"ru":["Как проходит стрим?","Будешь стримить сегодня?"],"en":["How's the stream?","Streaming today?"],"answer_ru":["стрим не должен мешать подготовке и игре","сначала расписание и дела, потом уже эфир","эфир стоит планировать так, чтобы осталось время на игру","если стрим мешает концентрации, лучше делать паузу","интереснее показывать процесс, а не обещать каждый матч победу","после долгого эфира нужен обычный отдых"],"answer_en":["Streaming shouldn't interfere with preparation.","Schedule and responsibilities come before going live.","Plan streams around time for playing.","Pause streaming if it hurts concentration.","Show the process instead of promising every win.","A long stream still needs proper rest."],"words":["стрим","stream","эфир"]},
	"SCHEDULE": {"ru":["Когда освободишься?","Когда тебе удобно пообщаться?"],"en":["When are you free?","When is a good time to chat?"],"answer_ru":["ориентируйся на мой статус, точное время лучше не обещать","напиши, когда буду доступен, расписание может поменяться","статус обновится, когда закончу текущие дела","не хочу обещать время, если может начаться другая активность","глянь мой статус позже, там будет понятно","свободное окно зависит от матчей и усталости"],"answer_en":["Check my status; I can't promise an exact time.","Message when I'm available; schedules can change.","My status will update when I'm done.","I don't want to promise a time if another activity may start.","Check my status later; it'll be clearer.","Free time depends on matches and fatigue."],"words":["освобод","когда удобно","когда буд","when are you free","good time","when can"]},
	"WORK": {"ru":["Как совмещаешь работу и игру?","Удачного рабочего дня!"],"en":["How do you balance work and gaming?","Have a good workday!"],"answer_ru":["реальные дела важнее каток, игру можно перенести","лучше заранее выделять свободное время на игру","не стоит забивать на обязательства ради рейтинга","в рабочие дни лучше планировать меньше матчей","играть проще, когда все срочные дела закрыты","выходные удобнее для длинных игровых сессий"],"answer_en":["Real-life responsibilities come first.","Set aside free time for gaming.","Don't neglect responsibilities for rating.","Plan fewer matches on workdays.","Gaming is easier when urgent tasks are done.","Days off are better for long sessions."],"words":["работ","workday","work"]},
	"STUDY": {"ru":["Как совмещаешь учёбу и игру?","Удачи с учёбой!"],"en":["How do you balance school and gaming?","Good luck with school!"],"answer_ru":["сначала обязательства, потом уже игра без спешки","расписание помогает не забрасывать ни дела, ни тренировки","лучше распределить занятия и игру по времени заранее","после учёбы можно сыграть, если остались силы","не стоит менять сон на лишние катки перед занятиями","краткие тренировки проще вписать в учебный график"],"answer_en":["Responsibilities first, then gaming without rushing.","A schedule helps balance duties and practice.","Plan study and gaming time in advance.","Play after class if you have energy left.","Don't trade sleep for extra matches before class.","Short practice sessions fit school schedules better."],"words":["учёб","учеб","школ","school","study"]},
	"FRIEND": {"ru":["Можем познакомиться поближе?","Будем общаться иногда?","Давай добавимся в друзья?"],"en":["Can we get to know each other?","Want to keep in touch?","Let's be friends?"],"answer_ru":["посмотрим по общению и совместным играм","доверие со временем приходит, не надо торопить","нормальное общение важнее цифры в списке друзей","давай посмотрим, как сыграемся, без лишних обещаний","лучше не давить, если человек пока занят","отношения складываются по поступкам, а не по сообщениям"],"answer_en":["Let's see how we get along over time.","Trust takes time; no need to rush.","Good communication matters more than a friend-list number.","Let's see how we play together without promises.","Don't pressure someone who's busy.","Relationships grow through actions, not messages."],"words":["друж","знаком","friend","keep in touch"]},
	"FEEDBACK": {"ru":["Как тебе моя игра?","Можешь дать отзыв о моей игре?"],"en":["What do you think of my game?","Could you give me feedback?"],"answer_ru":["без конкретной демки не буду делать выводы, покажи ситуацию","лучше обсудить конкретный раунд, а не оценивать по одной цифре","опиши раунд, где было сложно, так проще понять проблему","сравни свою позицию с задачей, которую должна была решать команда","один показатель рейтинга не объясняет качество игры","сначала разберись, была ли у тебя нужная информация"],"answer_en":["I won't judge without a concrete demo or situation.","Discuss a specific round rather than one number.","Describe a difficult round so we can identify the issue.","Compare your position with the team's objective.","One rating doesn't explain play quality.","First check whether you had the necessary information."],"words":["мою игру","моя игра","мой уровень","отзыв","feedback","my game"]},
	"COMMUNICATION": {"ru":["Как лучше давать инфу тиммейтам?","Как наладить общение в команде?"],"en":["How should I communicate information?","How can I improve team communication?"],"answer_ru":["короткая точная инфа полезнее длинного объяснения во время раунда","не спорь во время контакта, обсуждай ошибки после раунда","называй позицию, количество врагов и направление, не историю раунда","если сомневаешься в инфе, так и скажи","не перебивай колл капитана во время исполнения","после смерти дай важную инфу и не отвлекай живых"],"answer_en":["Short accurate information beats long explanations mid-round.","Don't argue during contact; review mistakes after the round.","Call position, enemy count and direction, not the whole story.","Say when you're unsure of information.","Don't interrupt the IGL during execution.","After dying, give essential info and let survivors focus."],"words":["инфу","коммуникац","общение в команд","communicat","comms"]},
	"ENTRY": {"ru":["Как лучше выходить первым?","Что важнее для энтри?"],"en":["How do I enter first?","What matters for an entry fragger?"],"answer_ru":["договаривайся о флешке и размене, не выходи один без плана","создавай пространство, не оценивай каждый выход только по киллам","попроси второго игрока быть достаточно близко для размена","выбирай первый угол с учётом флешки и смоков","если выход остановили, не форсируй его без поддержки","проверь, готова ли команда использовать созданное пространство"],"answer_en":["Coordinate flashes and trades before entering.","Create space; don't judge every entry by kills alone.","Ask the second player to stay close enough to trade.","Choose your first angle with flashes and smokes in mind.","If an execute stalls, don't force it without support.","Check whether teammates can use the space you create."],"words":["энтри","entry","выходить первым"]},
	"SUPPORT": {"ru":["Как стать полезнее на саппорте?","Как лучше помогать тиммейтам?"],"en":["How can I improve as support?","How can I help teammates more?"],"answer_ru":["гранаты, размены и своевременная помощь важнее красивого счёта","смотри, что нужно игроку впереди тебя, и помогай по таймингу","заранее знай, какую флешку ждёт первый игрок","не трать все гранаты без информации","помогай игроку с плохой позицией, если это не ломает план","иногда лучший саппорт — своевременный размен"],"answer_en":["Utility, trades and timely help matter more than a pretty score.","Watch what the player ahead needs and support on time.","Know which flash the entry expects.","Don't spend all utility without information.","Help a teammate in a bad position if it doesn't break the plan.","Sometimes the best support is a timely trade."],"words":["саппорт","support","помогать тиммейт"]},
	"LURK": {"ru":["Как правильно люркать?","Как выбирать тайминг люрка?"],"en":["How should I lurk?","How do I time a lurk?"],"answer_ru":["не отрывайся от плана команды, собирай инфу и играй по таймингу","люрк должен создавать давление, а не оставлять команду вчетвером","перед ротацией сообщи команде, что услышал","не жди идеального тайминга, если команда уже проигрывает выход","не показывайся без причины, если сдерживаешь ротацию","учитывай, сколько времени осталось для соединения с командой"],"answer_en":["Stay connected to the plan, gather info and time your move.","A lurk should create pressure, not abandon the team.","Report what you heard before rotating.","Don't wait for perfect timing if the team is losing its execute.","Don't reveal yourself unnecessarily when holding rotations.","Track how much time you have to reconnect with the team."],"words":["люрк","lurk"]},
	"GOALS": {"ru":["Какие цели на сезон?","Чего хочешь добиться в карьере?"],"en":["What are your goals this season?","What do you want from your career?"],"answer_ru":["хочу прогрессировать и показывать результат, остальное по ходу сезона","важнее реальные шаги вперёд, чем громкие обещания","лучше поставить несколько измеримых задач, чем одну громкую","хочу, чтобы прогресс был заметен на дистанции","сначала ближайшие матчи, потом разговоры о больших целях","цели меняются с результатами, главное продолжать развиваться"],"answer_en":["I want to improve and deliver results; we'll see how the season goes.","Real progress matters more than big promises.","Several measurable goals beat one grand promise.","I want progress to show over time.","Focus on upcoming matches before big goals.","Goals change with results; keep developing."],"words":["цели","добиться","goals","career","карьер"]},
	"CELEBRATE": {"ru":["Поздравляю с победой!","Удачи в следующем матче!"],"en":["Congratulations on the win!","Good luck in your next match!"],"answer_ru":["спасибо, дальше надо сохранять концентрацию","приятно, но впереди ещё работа","спасибо, важно не потерять этот настрой","приятно, теперь надо хорошо подготовиться к следующей игре","спасибо, команда ещё многое должна показать","ценю поддержку, удачи и тебе"],"answer_en":["Thanks, now we need to stay focused.","Appreciate it, still work ahead.","Thanks; we need to keep that mindset.","Nice, now prepare well for the next game.","Thanks, the team still has much to prove.","Appreciate the support, good luck to you too."],"words":["поздрав","удачи","congrat","good luck"]},
	"LOSS": {"ru":["Как пережить обидное поражение?","Что делать после неудачного матча?"],"en":["How do you deal with a tough loss?","What after a bad match?"],"answer_ru":["разбери ошибки после паузы, не ищи виноватых сразу","одна плохая игра не определяет весь сезон","не тащи прошлую карту в следующую, начни с нового плана","отдели то, что зависело от тебя, от того, что не контролировал","после поражения полезнее один вывод, чем десять обвинений","если эмоции мешают, отложи разбор до отдыха"],"answer_en":["Review mistakes after a break; don't rush to blame people.","One bad game doesn't define a season.","Don't carry the last map into the next; start fresh.","Separate what you controlled from what you didn't.","One useful lesson beats ten accusations.","If emotions interfere, review after resting."],"words":["поражени","неудачн","loss","bad match"]},
	"EQUIPMENT": {"ru":["Стоит ли менять мышку?","Как подобрать настройки девайсов?"],"en":["Should I change my mouse?","How do I choose my equipment settings?"],"answer_ru":["не меняй рабочие настройки каждый день, дай себе привыкнуть","удобство и стабильность важнее дорогих девайсов","выбирай размер мышки под хват, а не по чужой рекламе","проверь, стабильно ли работает твой FPS, прежде чем менять настройки","новому девайсу дай несколько тренировок на привыкание","лучше комфортный коврик и привычная чувствительность, чем постоянные эксперименты"],"answer_en":["Don't change working settings every day; allow time to adapt.","Comfort and consistency matter more than expensive gear.","Choose mouse size for your grip, not advertising.","Check stable FPS before changing settings.","Allow a few practice sessions to adapt to new gear.","A comfortable pad and familiar sensitivity beat constant experiments."],"words":["мышк","девайс","настройк","mouse","equipment","settings"]},
	"OTHER": {"ru":["Можно спросить кое-что?","Есть минутка поговорить?"],"en":["Can I ask you something?","Got a minute to talk?"],"answer_ru":["уточни, что именно хочешь обсудить","расскажи подробнее, чтобы я понял вопрос","не совсем понял, о чём спрашиваешь","давай конкретнее, что случилось?","можешь объяснить другими словами?","сформулируй вопрос чуть точнее"],"answer_en":["Tell me what exactly you want to discuss.","Give me a little more detail so I understand.","I'm not sure what you're asking.","Be more specific: what happened?","Can you explain it another way?","Could you phrase the question more precisely?"],"words":[]}
}
const CONTEXTS := {
	"ONLINE": ["сейчас свободен","I'm free now"],
	"PARTY": ["сейчас уже в пати","I'm already in a party"],
	"IN TOURNAMENT": ["сейчас на турнире","I'm at a tournament"],
	"PREPARING FOR TOURNAMENT": ["готовлюсь к турниру","I'm preparing for a tournament"],
	"TEAM MATCH DAY": ["сегодня командный матч","It's team match day"],
	"TEAM PRACTICE": ["у меня пракки","I'm in team practice"],
	"TRAINING": ["сейчас тренируюсь","I'm training"],
	"IN MATCH": ["сейчас в матче","I'm in a match"],
	"STREAMING": ["сейчас стримлю","I'm streaming"],
	"SLEEPING": ["отложу разговор до пробуждения","I'll leave the conversation until I wake up"],
	"AT SCHOOL": ["сейчас учёба","I'm at school"],
	"AT WORK": ["сейчас работа","I'm at work"],
	"RECOVERING": ["восстанавливаюсь после нагрузки","I'm recovering"],
	"ON BREAK": ["сейчас на перерыве","I'm on a break"],
	"DAY OFF": ["сегодня выходной","It's my day off"],
	"FACEIT LIMIT REACHED": ["на сегодня лимит матчей","I've hit today's match limit"],
	"WEEKLY FACEIT LIMIT": ["на неделю лимит матчей","I've hit my weekly match limit"],
	"RETIRED": ["уже не играю профессионально","I've retired from competition"],
	"BANNED": ["сейчас блокировка FACEIT","I'm suspended from FACEIT"],
	"PLAYER BUSY": ["сейчас занят","I'm busy"],
	"OFFLINE": ["сейчас не у компьютера","I'm away from my PC"]
}
const TONES := {
	"CALM": ["спокойно,","No rush,"],
	"COMPETITIVE": ["по делу:","To the point:"],
	"WARM": ["слушай,","Hey,"],
	"RESERVED": ["ну,","Well,"],
	"ANALYTICAL": ["если коротко:","In short:"],
	"IMPULSIVE": ["блин,","Damn,"],
	"LOYAL": ["смотри,","Look,"],
	"AMBITIOUS": ["суть такая:","Here's the thing:"]
}
const SITUATION_COUNT := 6048
const ANSWER_VARIANTS := 12
const ANSWER_COUNT := SITUATION_COUNT * ANSWER_VARIANTS
const SITUATIONAL := {
	"ONLINE":["PLAY","HELLO","TRAIN","ELO"],"PARTY":["ROLE","COMMUNICATION","MAP","PLAY"],
	"IN TOURNAMENT":["EVENT","CELEBRATE","GOALS","SCHEDULE"],"PREPARING FOR TOURNAMENT":["EVENT","TRAIN","GOALS","CELEBRATE"],
	"TEAM MATCH DAY":["EVENT","CELEBRATE","TEAM","SCHEDULE"],"TEAM PRACTICE":["TRAIN","ROLE","COMMUNICATION","SCHEDULE"],
	"TRAINING":["TRAIN","AIM","MOVEMENT","DEMO"],"IN MATCH":["CELEBRATE","SCHEDULE","PRAISE","REST"],
	"STREAMING":["STREAM","HELLO","SCHEDULE","EQUIPMENT"],"SLEEPING":["REST","SCHEDULE","HELLO","APOLOGY"],
	"AT SCHOOL":["STUDY","SCHEDULE","HELLO","REST"],"AT WORK":["WORK","SCHEDULE","REST","HELLO"],
	"RECOVERING":["REST","TILT","SCHEDULE","APOLOGY"],"ON BREAK":["REST","TILT","SCHEDULE","HELLO"],
	"DAY OFF":["REST","HELLO","GOALS","STREAM"],"FACEIT LIMIT REACHED":["REST","ELO","DEMO","SCHEDULE"],
	"WEEKLY FACEIT LIMIT":["GOALS","REST","DEMO","SCHEDULE"],"RETIRED":["GOALS","DEMO","TEAM","TRAIN"],
	"BANNED":["SCHEDULE","REST","DEMO","GOALS"],"PLAYER BUSY":["SCHEDULE","APOLOGY","REST","HELLO"],
	"OFFLINE":["SCHEDULE","HELLO","REST","GOALS"]
}
const FOLLOWUPS := {
	"HELLO":["GOALS","PLAY","SCHEDULE"],"PLAY":["ROLE","MAP","COMMUNICATION"],"EVENT":["GOALS","TEAM","CELEBRATE"],
	"TRAIN":["AIM","MOVEMENT","DEMO"],"AIM":["MOVEMENT","EQUIPMENT","AWP"],"ROLE":["ENTRY","SUPPORT","LURK"],
	"TEAM":["ROLE","IGL","COMMUNICATION"],"ELO":["RANK","TILT","DEMO"],"LOSS":["TILT","DEMO","REST"],
	"APOLOGY":["HELLO","SCHEDULE","REST"],"INSULT":["APOLOGY","REST","SCHEDULE"],"STREAM":["EQUIPMENT","SCHEDULE","HELLO"],
	"IGL":["ECONOMY","COMMUNICATION","UTILITY"],"MAP":["UTILITY","LURK","ROLE"],"CLUTCH":["TILT","AIM","DEMO"],
	"DEMO":["FEEDBACK","TRAIN","MAP"],"FRIEND":["HELLO","GOALS","SCHEDULE"]
}

# An explicit invitation is an action, unlike a question about FACEIT.
# Negation and future-time wording never auto-join a party.
static func party_intent(raw: String) -> bool:
	var words := raw.to_lower().strip_edges()
	for ch in ["?",".",",","!",";",":","-","(",")"]:
		words = words.replace(ch," ")
	var tokens := words.split(" ",false)
	for token in ["не","нет","без","потом","завтра","вечером","позже","not","no","later","tomorrow","tonight","don't","never"]:
		if token in tokens:
			return false
	var normalized := " ".join(tokens)
	if normalized.contains("как ") or normalized.contains("почему ") or normalized.contains("how ") or normalized.contains("why "):
		return false
	for phrase in ["го фейсит","го фэйсит","го faceit","го кат","го одну","го в пати","го пати","го играть","го кс","сыграем","погнали","пойдём играть","пойдем играть","залетай в пати","вступай в пати","давай сыграем","давай катку","давай в пати","want to queue","play a match together","play together","join my party","let's queue","lets queue","faceit party"]:
		if normalized.contains(phrase):
			return true
	return normalized in ["го","queue","party"]

static func friend_intent(raw: String) -> bool:
	var value := raw.to_lower().strip_edges()
	for ch in ["?",".",",","!",";",":"]:
		value = value.replace(ch," ")
	var tokens := value.split(" ",false)
	for word in ["не","нет","потом","завтра","not","no","later","don't"]:
		if word in tokens:
			return false
	for phrase in ["добавь в друзья","добавь меня в друзья","добавимся в друзья","го в друзья","давай в друзья","будем друзьями","add me as a friend","add me to friends","let's be friends","friend request"]:
		if value.contains(phrase) and not value.contains("как ") and not value.contains("how "):
			return true
	return false

static func classify(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	# Exact authored prompts have priority over overlapping keywords.
	for key in TOPICS:
		for lang in ["ru","en"]:
			for phrase in TOPICS[key][lang]:
				if s==str(phrase).to_lower():
					return str(key)
	if s.contains("нахуй") or s.contains("долбо") or s.contains("идиот") or s.contains("fuck you") or s.contains("idiot"):
		return "INSULT"
	# Specific topics before broad queue/team/training words.
	for key in ["APOLOGY","ROLE","AWP","AIM","UTILITY","MOVEMENT","MAP","DEMO","IGL","ECONOMY","CLUTCH","TILT","RANK","REST","STREAM","SCHEDULE","WORK","STUDY","FRIEND","FEEDBACK","COMMUNICATION","ENTRY","SUPPORT","LURK","GOALS","CELEBRATE","LOSS","EQUIPMENT","EVENT","PLAY","PRAISE","TEAM","ELO","TRAIN","HELLO"]:
		for word in TOPICS[key]["words"]:
			if str(word).length()>3 and s.contains(str(word)):
				return key
			if str(word).length()<=3:
				var normalized := s
				for punctuation in ["?",".",",","!",";",":","-","(",")"]:
					normalized = normalized.replace(punctuation," ")
				if str(word) in normalized.split(" ",false):
					return key
	if s in ["ку","го","йо","hi","hey","hello"]: return "HELLO" if s!="го" else "PLAY"
	return "OTHER"

static func _pick(values: Array, seed: int) -> String:
	return str(values[posmod(seed,values.size())])

# Direct messages answer the topic first; personality is expressed through
# substance and brevity, not a mandatory greeting or presence announcement.
const PERSONAL_TOPICS := {
	"GOALS": {
		"CALM": [["хочу прибавлять понемногу и стабильно играть","сначала закрепиться на своём уровне, дальше посмотрим"],["I want steady improvement and consistent games","First get established at my level, then see"]],
		"COMPETITIVE": [["хочу выигрывать у игроков сильнее меня","хочу поднять планку результатов, а не просто набить матчи"],["I want to beat stronger players","I want better results, not just more matches"]],
		"WARM": [["хочется найти хороших тиммейтов и вместе расти","хочу получать удовольствие от игры и при этом прогрессировать"],["I want good teammates to grow with","I want to enjoy playing while improving"]],
		"RESERVED": [["стабильность, потом следующий уровень","пока просто хочу играть лучше"],["Consistency, then the next level","For now, just play better"]],
		"ANALYTICAL": [["хочу видеть прогресс по конкретным навыкам, а не только по эло","цель — меньше повторять одни и те же ошибки"],["I want progress in specific skills, not only Elo","The goal is to repeat fewer mistakes"]],
		"IMPULSIVE": [["хочу наконец перестать качаться между хорошими и плохими играми","хочется пробиться выше, но надо держать эмоции"],["I want to stop swinging between good and bad games","Want to climb, but need to manage my emotions"]],
		"LOYAL": [["хочу найти состав, с которым можно долго развиваться","важно вырасти как командный игрок, а не только по цифрам"],["I want a roster I can develop with long-term","I want to grow as a teammate, not just on the scoreboard"]],
		"AMBITIOUS": [["хочу выйти на следующий уровень и там закрепиться","мне важно двигаться к профессиональной сцене шаг за шагом"],["I want to reach the next level and stay there","I want to progress toward the pro scene step by step"]]
	},
	"TRAIN": {
		"CALM": [["лучше спокойно отработать один навык, чем торопиться с пятью","предпочитаю короткие занятия с перерывами, так легче держать концентрацию"],["Work on one skill properly rather than rushing through five","I prefer short sessions with breaks to stay focused"]],
		"COMPETITIVE": [["выбирай слабое место и ставь себе конкретную цель на тренировку","сравнивай результат с прошлой неделей, а не с удачной попыткой"],["Pick a weakness and set a concrete practice goal","Compare with last week, not your best attempt"]],
		"WARM": [["начни с комфортной разминки, не нужно себя загонять","лучше заниматься регулярно, а после тяжёлой сессии дать себе отдых"],["Start with a comfortable warmup; no need to exhaust yourself","Practice regularly and rest after a hard session"]],
		"RESERVED": [["разминка, механика, потом разбор","один навык за раз, без марафонов"],["Warmup, mechanics, then review","One skill at a time, no marathons"]],
		"ANALYTICAL": [["раздели тренировку на конкретные задачи и проверяй результат каждой","сначала найди повторяющуюся ошибку в демке, потом под неё упражнение"],["Split practice into specific tasks and measure each one","Find a recurring demo mistake, then pick an exercise for it"]],
		"IMPULSIVE": [["если начинаешь психовать, лучше сделать паузу, а не добивать ещё час","не надо упарываться в стрельбу до усталости, толку будет меньше"],["If you're getting tilted, take a break instead of forcing another hour","Don't grind aim until exhausted; it becomes less useful"]],
		"LOYAL": [["помимо стрельбы отрабатывай размены и инфу, это полезно составу","согласуй тренировку с тиммейтами, чтобы не мешать общему плану"],["Practice trades and communication alongside aim; it helps the roster","Coordinate practice with teammates so it fits the team plan"]],
		"AMBITIOUS": [["поставь измеримую цель на неделю и постепенно усложняй задачи","работай над слабым навыком регулярно, пока прогресс не станет устойчивым"],["Set a measurable weekly goal and gradually increase difficulty","Work on a weak skill regularly until progress becomes consistent"]]
	}
}

static func compose(key: String,status: String,detail: String,tone: String,seed: int,warmth: float,friend: bool) -> Dictionary:
	var row: Dictionary = TOPICS.get(key,TOPICS["OTHER"])
	var variant := posmod(seed,ANSWER_VARIANTS)
	var ar := _pick(row["answer_ru"],variant)
	var ae := _pick(row["answer_en"],variant)
	var personal: Dictionary = PERSONAL_TOPICS.get(key,{})
	if personal.has(tone) and variant<4:
		var pair: Array = personal[tone]
		ar = _pick(pair[0],variant)
		ae = _pick(pair[1],variant)
	var available := status in ["ONLINE","PARTY","QUEUED FOR FACEIT"]
	if key=="PLAY" and not available:
		ar = _pick(["катку сейчас не потяну, напиши когда буду доступен","сейчас не выйдет сыграть, проверь статус позже","в поиск сейчас не могу, сначала закончу дела","не буду обещать катку, пока не освободился","сейчас пати не соберу, напиши в другое время","на данный момент игру не планирую, потом обсудим"],variant)
		ae = _pick(["I can't queue now; message when I'm available","Can't play now, check my status later","I can't queue before finishing my responsibilities","I won't promise a match while busy","I can't form a party now; message another time","Not planning a game right now; we can discuss later"],variant)
	elif key=="PLAY" and warmth<34.0:
		ar = "пока предпочту соло, может в другой раз"
		ae = "I'll stick to solo for now, maybe another time"
	elif key=="FRIEND" and warmth<34.0:
		ar = "пока не знакомы, давай без спешки"
		ae = "We don't know each other yet; no rush"
	elif key=="APOLOGY" and warmth<25.0:
		ar = "услышал, но доверие ещё надо вернуть"
		ae = "I hear you, but trust needs to be rebuilt"
	elif key=="HELLO" and not friend and warmth<34.0:
		ar = "привет, что хотел обсудить?"
		ae = "Hi, what did you want to discuss?"
	var ru := ar
	var en := ae
	# Only availability-related questions warrant a presence explanation.
	if not available and key in ["PLAY","SCHEDULE"]:
		var context: Array = CONTEXTS.get(status,CONTEXTS["OFFLINE"])
		var suffix := " ("+detail+")" if not detail.is_empty() and status in ["IN TOURNAMENT","PREPARING FOR TOURNAMENT","ON BREAK"] else ""
		ru += ". "+str(context[0])+suffix
		en = en.trim_suffix(".")+". "+str(context[1])+suffix
	return {"ru":ru,"en":en,"core_ru":ar,"core_en":ae}

static func _choose(pool: Array, used: Array, recent_topics: Array, seed: int) -> String:
	for offset in range(pool.size()):
		var key := str(pool[posmod(seed+offset,pool.size())])
		if not key in used and not key in recent_topics:
			return key
	for offset in range(pool.size()):
		var key := str(pool[posmod(seed+offset,pool.size())])
		if not key in used:
			return key
	return ""

# Exactly three distinct intents. Stable on redraw; a new exchange, actual
# presence change or a new day changes the context, not a random UI reroll.
static func suggestions(id: String,status: String,relation: Dictionary,friend: bool,authority: float,history: Array,day: int,language: String) -> Array:
	var recent_topics: Array = []
	var recent_text: Array = []
	var serial := 0
	var last := ""
	for item in history:
		serial = maxi(serial,int(item.get("serial",0)))
		if item.get("source","")!="PLAYER":
			continue
		var text := str(item.get("text",""))
		var key := str(item.get("topic",""))
		if key.is_empty():
			key = classify(text)
		if last.is_empty():
			last = key
		recent_topics.append(key)
		recent_text.append(text.to_lower())
		if recent_topics.size()>=4:
			break
	var seed := (id+"/"+status+"/"+str(day)+"/"+str(serial)).hash()
	var trust := int(relation.get("trust",40))
	var tension := int(relation.get("tension",0))
	var situational: Array = SITUATIONAL.get(status,SITUATIONAL["OFFLINE"])
	var follow: Array = FOLLOWUPS.get(last,["TRAIN","DEMO","ROLE","GOALS","AIM","MAP","ELO"])
	var social: Array = ["APOLOGY","REST","SCHEDULE","HELLO"] if tension>=30 or last=="INSULT" else (["PRAISE","FRIEND","GOALS","HELLO","CELEBRATE"] if friend or trust>=55 or authority>=50.0 else ["HELLO","FRIEND","PRAISE","TRAIN","SCHEDULE"])
	# Never offer queueing now when the contact cannot play.
	if status!="ONLINE":
		situational = situational.filter(func(k): return k!="PLAY")
		follow = follow.filter(func(k): return k!="PLAY")
		social = social.filter(func(k): return k!="PLAY")
	var chosen: Array = []
	var fallback := TOPICS.keys()
	if status!="ONLINE":
		fallback = fallback.filter(func(k): return k!="PLAY")
	for pool in [situational,follow,social,fallback]:
		if chosen.size()>=3:
			break
		var key := _choose(pool,chosen,recent_topics,seed+chosen.size()*137)
		if not key.is_empty():
			chosen.append(key)
	var result: Array = []
	var lang := "ru" if language=="ru" else "en"
	for index in range(chosen.size()):
		var key := str(chosen[index])
		var variants: Array = TOPICS[key][lang]
		var phrase := _pick(variants,seed+index*17)
		for offset in range(variants.size()):
			var variant := _pick(variants,seed+index*17+offset)
			if not variant.to_lower() in recent_text:
				phrase = variant
				break
		result.append({"topic":key,"text":phrase})
	return result
