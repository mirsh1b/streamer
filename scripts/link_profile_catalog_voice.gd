extends RefCounted

# Public roster data is used as editorial context only. These are fictional
# game goals, not documented real intentions or psychological assessments.
# Canonical person IDs prevent renamed/sold FACEIT accounts from taking a voice.
const Lore = preload("res://scripts/player_lore_catalog.gd")
const Expansion = preload("res://scripts/roster_expansion.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")
const GOALS := {
	"npc_0043": [
	 "Снова хочу бороться за вершину HLTV",
	 "Want to fight for the HLTV summit again"
	],
	"npc_0322": [
	 "Хочу собрать сильный стак и чаще играть плотные матчи",
	 "Want a strong stack and more close games"
	],
	"npc_0323": [
	 "Хочу лучше понимать игру, а не только наблюдать за ней",
	 "Want to understand the game better, not just watch it"
	],
	"npc_0325": [
	 "Хочу больше весёлых каток с друзьями",
	 "Want more fun games with friends"
	],
	"npc_0326": [
	 "Хочу превращать агрессию в полезные первые контакты",
	 "Want to turn aggression into useful opening fights"
	],
	"npc_0327": [
	 "Хочу применять разборы матчей в собственной игре",
	 "Want to apply match analysis to my own play"
	],
	"npc_0328": [
	 "Хочу объяснять решения так, чтобы команда понимала друг друга",
	 "Want to explain decisions so teammates understand each other"
	],
	"npc_0329": [
	 "Хочу вернуть уверенность в решающих контактах",
	 "Want to regain confidence in decisive fights"
	],
	"npc_0330": [
	 "Хочу найти баланс между свободной игрой и дисциплиной",
	 "Want to balance free play and discipline"
	],
	"npc_0331": [
	 "Хочу хорошие катки и команду, с которой весело играть",
	 "Want good games and a fun team to play with"
	],
	"npc_0332": [
	 "Хочу точнее чувствовать индивидуальные дуэли",
	 "Want a better feel for individual duels"
	],
	"npc_0333": [
	 "Хочу не терять концентрацию в матчах с друзьями",
	 "Want to stay focused in games with friends"
	],
	"npc_0841": [
	 "Хочу закрепить надёжные позиции и прогрессировать на дистанции",
	 "Want reliable positions and steady progress"
	],
	"npc_0842": [
	 "Хочу больше полезной коммуникации и сильных командных раундов",
	 "Want better comms and strong team rounds"
	],
	"npc_900000": [
	 "Хочу собрать постоянную пятёрку и проверить её на LAN",
	 "Want a regular five and to test it on LAN"
	],
	"npc_900001": [
	 "Хочу держать высокий уровень в плотных лобби",
	 "Want to maintain a high level in tough lobbies"
	],
	"npc_900002": [
	 "Хочу меньше отдавать лёгкие раунды и вернуть свой лучший AWP",
	 "Want fewer thrown rounds and my best AWP back"
	],
	"npc_900003": [
	 "Хочу уверенно закрывать игры против сильных стаков",
	 "Want to close games confidently against strong stacks"
	],
	"npc_900004": [
	 "Хочу доказать, что могу стабильно играть на серьёзном уровне",
	 "Want to prove I can compete consistently at a serious level"
	],
	"npc_900005": [
	 "Хочу меньше лишних движений и больше точных решений",
	 "Want fewer unnecessary moves and more precise decisions"
	],
	"npc_900006": [
	 "Хочу найти свой темп и не зависеть от одной карты",
	 "Want my own pace without depending on one map"
	],
	"npc_900007": [
	 "Хочу отточить взаимодействие с постоянными напарниками",
	 "Want to refine coordination with regular teammates"
	],
	"npc_900008": [
	 "Хочу чаще создавать тиммейтам удобные размены",
	 "Want to set up easier trades for teammates"
	],
	"npc_900009": [
	 "Хочу научиться дожимать близкие игры без суеты",
	 "Want to close tight games without rushing"
	],
	"npc_900010": [
	 "Хочу собрать команду, с которой можно бороться за медийные кубки",
	 "Want a team that can compete for media cups"
	],
	"npc_900011": [
	 "Хочу сильнее играть в шоу-матчах и радовать зрителей",
	 "Want stronger showmatches and to entertain viewers"
	],
	"npc_900012": [
	 "Хочу больше интересных матчей и хороших разборов",
	 "Want more interesting matches and useful reviews"
	],
	"npc_900013": [
	 "Хочу стабильно приносить пользу в дружеском стаке",
	 "Want to contribute consistently in a friendly stack"
	],
	"npc_900014": [
	 "Хочу лучше читать составы и находить рабочие решения",
	 "Want better roster reads and practical solutions"
	],
	"npc_900015": [
	 "Хочу увереннее реализовывать моменты в середине раунда",
	 "Want to convert mid-round opportunities more confidently"
	],
	"npc_900016": [
	 "Хочу расширить пул удобных позиций",
	 "Want a broader pool of comfortable positions"
	],
	"npc_900017": [
	 "Хочу прибавить в командных выходах, а не только в стрельбе",
	 "Want better team executes, not just aim"
	],
	"npc_900018": [
	 "Хочу возвращать контроль над игрой даже после плохого начала",
	 "Want to regain control even after a rough start"
	],
	"npc_900019": [
	 "Хочу не терять темп в первых контактах против сильных соперников",
	 "Want to maintain opening tempo against strong opponents"
	],
	"npc_900020": [
	 "Хочу, чтобы в миксе было больше понятных коллов",
	 "Want clearer calls in the mix"
	],
	"npc_900021": [
	 "Хочу перенести стабильную механику на командные раунды",
	 "Want to carry consistent mechanics into team rounds"
	],
	"npc_900022": [
	 "Хочу видеть игру шире и помогать составу информацией",
	 "Want broader game awareness and useful information for the roster"
	],
	"npc_900023": [
	 "Хочу увереннее чувствовать себя в напряжённых концовках",
	 "Want more confidence in tense finishes"
	],
	"npc_900024": [
	 "Хочу чаще играть с проверенными напарниками и расти вместе",
	 "Want to play with trusted teammates and grow together"
	],
	"npc_900025": [
	 "Хочу закрепить агрессивный стиль без лишних смертей",
	 "Want to keep aggressive play without needless deaths"
	],
	"npc_900026": [
	 "Хочу чаще выигрывать ключевые контакты в сильных лобби",
	 "Want to win key fights more often in tough lobbies"
	],
	"npc_900027": [
	 "Хочу повысить качество игры на неудобных картах",
	 "Want better play on uncomfortable maps"
	],
	"npc_900028": [
	 "Хочу найти стабильную игру и меньше зависеть от настроения",
	 "Want consistent play without relying on mood"
	],
	"npc_900029": [
	 "Хочу собрать дружную команду и лучше помогать разменами",
	 "Want a friendly team and better trades"
	],
	"npc_900130": [
	 "Хочу выигрывать своим мастерством, без лишних разговоров",
	 "Want to win through my own skill, without extra talk"
	],
	"npc_900139": [
	 "Хочу сохранять удовольствие от шутеров и точность стрельбы",
	 "Want to keep enjoying shooters and precise aim"
	],
	"npc_900141": [
	 "Хочу весёлые миксы и больше полезных действий для друзей",
	 "Want fun mixes and more useful plays for friends"
	],
	"npc_900142": [
	 "Хочу открывать раунды увереннее и не терять темп",
	 "Want to open rounds confidently and keep tempo"
	],
	"npc_900143": [
	 "Хочу применять капитанский опыт в медийных составах",
	 "Want to apply captaincy experience in media rosters"
	],
	"npc_900144": [
	 "Хочу выигрывать снайперские дуэли за счёт выбора угла",
	 "Want to win AWP fights through angle choice"
	],
	"npc_900145": [
	 "Хочу перенести командное мышление в CS и освоить механику",
	 "Want to bring team thinking to CS and learn its mechanics"
	],
	"npc_900146": [
	 "Хочу играть свободно и лучше читать соперников",
	 "Want to play freely and read opponents better"
	],
	"npc_900147": [
	 "Хочу переносить анализ профессиональных демо в свои раунды",
	 "Want to apply pro demo analysis to my own rounds"
	],
	"npc_900148": [
	 "Хочу показывать на практике, как работают основы CS",
	 "Want to show how CS fundamentals work in practice"
	],
	"npc_900149": [
	 "Хочу выигрывать с AWP через опыт и тайминги",
	 "Want to win with AWP through experience and timings"
	],
	"npc_900150": [
	 "Хочу сочетать быстрые дуэли с дисциплиной команды",
	 "Want to combine quick duels with team discipline"
	],
	"npc_0011": [
	 "Хочу передавать опыт нового поколения через понятные решения",
	 "Want to pass experience to a new generation through clear decisions"
	],
	"npc_0012": [
	 "Хочу строить команду, которая не разваливается под давлением",
	 "Want a team that stays together under pressure"
	],
	"npc_0302": [
	 "Хочу сохранять лёгкость игры и стабильную механику",
	 "Want to preserve smooth play and consistent mechanics"
	],
	"npc_0303": [
	 "Хочу выигрывать поздние раунды чтением карты",
	 "Want to win late rounds through map reads"
	],
	"npc_0304": [
	 "Хочу показать ценность старой школы в современных раундах",
	 "Want to show the value of old-school play in modern rounds"
	],
	"npc_0305": [
	 "Хочу снова почувствовать азарт больших матчей",
	 "Want to feel the excitement of big games again"
	],
	"npc_0306": [
	 "Хочу точнее выбирать позицию вместо гонки за скоростью",
	 "Want better positioning rather than chasing speed"
	],
	"npc_0307": [
	 "Хочу восстановить чувство дистанции со снайперской винтовкой",
	 "Want to regain my feel for AWP distances"
	],
	"npc_0308": [
	 "Хочу использовать опыт в разменах и командном чтении карты",
	 "Want to use experience in trades and team map reads"
	],
	"npc_0309": [
	 "Хочу собрать дисциплинированную команду и бороться за раунды",
	 "Want a disciplined team that fights for rounds"
	],
	"npc_0311": [
	 "Хочу меньше лишнего риска в поздних раундах",
	 "Want less unnecessary risk in late rounds"
	],
	"npc_0312": [
	 "Хочу вернуть надёжность с AWP в длинных сериях",
	 "Want reliable AWP play in long series again"
	],
	"npc_0313": [
	 "Хочу снова получать удовольствие от быстрых снайперских решений",
	 "Want to enjoy fast AWP decisions again"
	],
	"npc_0314": [
	 "Хочу оставаться полезным в разных ролях и ситуациях",
	 "Want to remain useful across roles and situations"
	],
	"npc_0315": [
	 "Хочу выигрывать за счёт информации и нестандартных решений",
	 "Want to win through information and creative decisions"
	],
	"npc_0316": [
	 "Хочу оставаться гибким и уверенным на разных картах",
	 "Want to stay flexible and confident across maps"
	],
	"npc_0317": [
	 "Хочу спокойно дожимать сложные раунды",
	 "Want to close difficult rounds calmly"
	],
	"npc_0318": [
	 "Хочу поддерживать команду и не терять удовольствие от CS",
	 "Want to support the team and keep enjoying CS"
	],
	"npc_0319": [
	 "Хочу возвращать точность первого выстрела",
	 "Want to regain first-shot precision"
	],
	"npc_0320": [
	 "Хочу найти роль, в которой мой опыт даёт максимум пользы",
	 "Want a role where my experience contributes most"
	],
	"npc_0321": [
	 "Хочу читать соперника и уверенно играть концовки",
	 "Want to read opponents and play late rounds confidently"
	],
	"npc_0779": [
	 "Хочу снова быть надёжной опорой команды",
	 "Want to be a reliable pillar for the team again"
	],
	"npc_900131": [
	 "Хочу собирать раунды через чтение соперника и координацию",
	 "Want to build rounds through opponent reads and coordination"
	],
	"npc_900132": [
	 "Хочу точнее открывать раунды и использовать опыт на Inferno",
	 "Want cleaner opening fights and to use my Inferno experience"
	],
	"npc_900133": [
	 "Хочу выстроить дисциплину и понятные позиционные решения",
	 "Want to build discipline and clear positioning decisions"
	],
	"npc_900134": [
	 "Хочу лучше реализовывать поздние обходы и клатчи",
	 "Want to convert late flanks and clutches better"
	],
	"npc_900135": [
	 "Хочу быть полезным в разных ролях и закрывать пробелы состава",
	 "Want to contribute across roles and fill roster gaps"
	],
	"npc_900136": [
	 "Хочу надёжно держать точку и контролировать спрей",
	 "Want reliable site holds and spray control"
	],
	"npc_900137": [
	 "Хочу сохранять выдержку и точность в решающих раундах",
	 "Want composure and precision in deciding rounds"
	],
	"npc_900138": [
	 "Хочу использовать гибкость между винтовками и AWP",
	 "Want to use flexibility between rifles and AWP"
	],
	"npc_900140": [
	 "Хочу превращать опыт в размены и решения в поздних раундах",
	 "Want experience to translate into trades and late-round decisions"
	],
	"npc_900030": [
	 "Цель — собрать медийную пятёрку и выиграть LAN",
	 "Goal: assemble a media five and win a LAN"
	],
	"npc_900031": [
	 "Цель — закрепить место основного снайпера в постоянном стаке",
	 "Goal: secure the main AWP role in a regular stack"
	],
	"npc_900032": [
	 "Цель — сохранять концентрацию под вниманием зрителей",
	 "Goal: stay focused under audience attention"
	],
	"npc_900033": [
	 "Цель — создать узнаваемый состав для медийных турниров",
	 "Goal: build a recognizable media tournament roster"
	],
	"npc_900034": [
	 "Цель — поднять стабильность игры на нескольких картах",
	 "Goal: improve consistency across several maps"
	],
	"npc_900035": [
	 "Цель — перенести опыт командных решений в Counter-Strike",
	 "Goal: bring team decision-making experience to Counter-Strike"
	],
	"npc_900036": [
	 "Цель — совмещать быстрые решения с терпением в поздних раундах",
	 "Goal: combine quick decisions with late-round patience"
	],
	"npc_900037": [
	 "Цель — стать незаменимым напарником постоянного дуо",
	 "Goal: become a reliable regular duo partner"
	],
	"npc_900038": [
	 "Цель — выиграть длинную серию матчей без смены роли",
	 "Goal: win a long series without switching roles"
	],
	"npc_900039": [
	 "Цель — добиться стабильности снайперских дуэлей",
	 "Goal: build consistent AWP duels"
	],
	"npc_900040": [
	 "Цель — сформировать дружный микс и вывести его на турнир",
	 "Goal: form a friendly mix and take it to a tournament"
	],
	"npc_900041": [
	 "Цель — наработать надёжную игру на CT",
	 "Goal: develop reliable CT play"
	],
	"npc_900042": [
	 "Цель — набрать соревновательный опыт вне шоу-матчей",
	 "Goal: gain competitive experience beyond showmatches"
	],
	"npc_900043": [
	 "Цель — построить репутацию через размены и полезные гранаты",
	 "Goal: build a reputation through trades and useful utility"
	],
	"npc_900044": [
	 "Цель — найти постоянную позицию на каждой карте",
	 "Goal: find a regular position on every map"
	],
	"npc_900045": [
	 "Цель — собрать пати для вечерних каток",
	 "Goal: find a party for evening games"
	],
	"npc_900046": [
	 "Цель — подготовить команду к следующему медийному кубку",
	 "Goal: prepare the team for the next media cup"
	],
	"npc_900047": [
	 "Цель — улучшить первые дуэли без чрезмерного риска",
	 "Goal: improve opening fights without excessive risk"
	],
	"npc_900048": [
	 "Цель — научиться выигрывать экономные раунды со снайперской винтовкой",
	 "Goal: learn to win low-buy rounds with an AWP"
	],
	"npc_900049": [
	 "Цель — пройти путь от любительского стака к стабильной пятёрке",
	 "Goal: build an amateur stack into a stable five"
	],
	"npc_900050": [
	 "Цель — отработать взаимодействие с энтри и сократить лишние смерти",
	 "Goal: improve entry coordination and reduce unnecessary deaths"
	],
	"npc_900051": [
	 "Цель — повторять удачные выходы в разных матчах",
	 "Goal: repeat effective entries across games"
	],
	"npc_900052": [
	 "Цель — расширить пул карт и уверенно играть на выезде",
	 "Goal: expand the map pool and play confidently away"
	],
	"npc_900053": [
	 "Цель — доказать ценность своей игры против сильных лобби",
	 "Goal: prove my value in strong lobbies"
	],
	"npc_900054": [
	 "Цель — стать специалистом по полезной игре в меньшинстве",
	 "Goal: become useful in disadvantaged rounds"
	],
	"npc_900055": [
	 "Цель — освоить тайминги и выйти на устойчивый уровень FACEIT",
	 "Goal: learn timings and reach a consistent FACEIT level"
	],
	"npc_900056": [
	 "Цель — найти баланс между развлекательной и соревновательной игрой",
	 "Goal: balance entertainment and competition"
	],
	"npc_900057": [
	 "Цель — постепенно освоить гранаты и коммуникацию",
	 "Goal: gradually improve utility and communication"
	],
	"npc_900058": [
	 "Цель — подготовить универсальный набор позиций для медийных игр",
	 "Goal: develop versatile positions for media games"
	],
	"npc_900059": [
	 "Цель — сформировать круг напарников и поднять рейтинг",
	 "Goal: build a circle of teammates and climb the rating"
	],
	"npc_900060": [
	 "Цель — возглавить молодой дисциплинированный микс",
	 "Goal: lead a young disciplined mix"
	],
	"npc_900061": [
	 "Цель — передать опыт чтения карты и вернуть стабильность с AWP",
	 "Goal: pass on map-reading experience and regain AWP consistency"
	],
	"npc_900062": [
	 "Цель — проверить опыт капитана против нового поколения",
	 "Goal: test captaincy experience against the new generation"
	],
	"npc_900063": [
	 "Цель — воссоздать чувство дистанции в новой версии игры",
	 "Goal: rebuild distance awareness in the new game"
	],
	"npc_900064": [
	 "Цель — найти стабильное место в составе без гонки за статистикой",
	 "Goal: find a stable role without chasing stats"
	],
	"npc_900065": [
	 "Цель — усилить команду за счёт разменов и позиционной игры",
	 "Goal: strengthen a team through trades and positioning"
	],
	"npc_900066": [
	 "Цель — вернуться к любительским LAN и проверить себя",
	 "Goal: return to amateur LANs and test myself"
	],
	"npc_900067": [
	 "Цель — освоить новые углы и не полагаться на старые привычки",
	 "Goal: learn new angles instead of relying on old habits"
	],
	"npc_900068": [
	 "Цель — научиться навязывать темп молодым соперникам",
	 "Goal: learn to set the pace against younger opponents"
	],
	"npc_900069": [
	 "Цель — создать тактическую систему для игроков с разным опытом",
	 "Goal: build a tactical system for players with mixed experience"
	],
	"npc_900070": [
	 "Цель — доказать, что позиция компенсирует потерю скорости",
	 "Goal: show how positioning can offset slower play"
	],
	"npc_900071": [
	 "Цель — подготовить надёжные выходы под современный тайминг",
	 "Goal: prepare reliable entries for modern timings"
	],
	"npc_900072": [
	 "Цель — вырастить состав, принимающий решения как единое целое",
	 "Goal: develop a roster that makes decisions as one"
	],
	"npc_900073": [
	 "Цель — перенести тренерскую логику в личную игровую практику",
	 "Goal: bring coaching logic into personal practice"
	],
	"npc_900074": [
	 "Цель — вернуть уверенность в индивидуальных дуэлях",
	 "Goal: regain confidence in individual fights"
	],
	"npc_900075": [
	 "Цель — создать систему снайперских позиций на новом пуле карт",
	 "Goal: build an AWP positioning system for the new map pool"
	],
	"npc_900076": [
	 "Цель — объединить опыт старой сцены с гранатами CS2",
	 "Goal: combine old-school experience with CS2 utility"
	],
	"npc_900077": [
	 "Цель — проверить влияние подготовки на исход равных матчей",
	 "Goal: test how preparation affects close matches"
	],
	"npc_900078": [
	 "Цель — показать молодым снайперам ценность терпения",
	 "Goal: show young AWPers the value of patience"
	],
	"npc_900079": [
	 "Цель — вернуть соревновательную стабильность и стать опорой состава",
	 "Goal: regain competitive consistency and become a roster pillar"
	]
}
const RESEARCH := {
	"npc_0036": [
	 "COMPETITIVE",
	 "https://www.hltv.org/news/42439",
	 [
	  "Хочу ставить новые командные рекорды, а не жить старыми победами",
	  "Want new team records rather than living on old wins"
	 ],
	 [
	  "Кайф от победы, но новую мотивацию надо найти уже сейчас",
	  "Love the win, but we need fresh motivation now"
	 ],
	 [
	  "Нужно вернуть командный ритм, а не оправдываться",
	  "Need to restore team rhythm, not make excuses"
	 ]
	],
	"npc_0310": [
	 "LOYAL",
	 "https://www.hltv.org/news/44414",
	 [
	  "Хочу приносить пользу молодым игрокам и делиться опытом",
	  "Want to help young players and share experience"
	 ],
	 [
	  "Горжусь тем, как команда выросла",
	  "Proud of how the team has grown"
	 ],
	 [
	  "Моя задача — помочь ребятам найти путь вперёд",
	  "My job is to help the guys find a way forward"
	 ]
	],
	"npc_0042": [
	 "ANALYTICAL",
	 "https://www.hltv.org/news/41253",
	 [
	  "Хочу системно адаптироваться к требованиям состава",
	  "Want to adapt systematically to the roster's needs"
	 ],
	 [
	  "Хочу сделать этот уровень нашей нормой",
	  "Want this level to become our standard"
	 ],
	 [
	  "Нужна конкретная работа над повторяющимися ошибками",
	  "Need concrete work on recurring mistakes"
	 ]
	],
	"npc_0025": [
	 "CALM",
	 "https://www.hltv.org/news/36261",
	 [
	  "Хочу играть с умом и находить комфортные моменты",
	  "Want to play smart and find comfortable opportunities"
	 ],
	 [
	  "Хороший результат всей команды, сохраняем скромность",
	  "Good result for the whole team, stay humble"
	 ],
	 [
	  "Нужно сосредоточиться на своей игре",
	  "Need to focus on our own play"
	 ]
	],
	"npc_0998": [
	 "AMBITIOUS",
	 "https://www.hltv.org/news/45612",
	 [
	  "Хочу добавить дисциплину к механике и стать стабильнее",
	  "Want to add discipline to my mechanics and become more consistent"
	 ],
	 [
	  "Приятно увидеть отдачу от работы, но нужно расти дальше",
	  "Nice to see the work pay off, still need to grow"
	 ],
	 [
	  "Нужно принимать более умные решения в сложных раундах",
	  "Need smarter decisions in tough rounds"
	 ]
	],
	"npc_0342": [
	 "CALM",
	 "https://www.hltv.org/news/45268",
	 [
	  "Хочу найти удобную роль и приносить команде пользу",
	  "Want a comfortable role and to contribute to the team"
	 ],
	 [
	  "Рад за ребят, спокойнее готовимся дальше",
	  "Happy for the guys, prepare calmly for what's next"
	 ],
	 [
	  "Разберём, где не смогли реализовать свои роли",
	  "Review where our roles didn't work out"
	 ]
	],
	"npc_0041": [
	 "ANALYTICAL",
	 "https://www.hltv.org/news/42497",
	 [
	  "Хочу чаще делать разницу в важных раундах",
	  "Want to make the difference in important rounds more often"
	 ],
	 [
	  "Результат есть, хочу повторять качество игры",
	  "Result secured, want to repeat the quality of play"
	 ],
	 [
	  "Посмотрю, в каких моментах мог сделать больше",
	  "I'll review where I could have done more"
	 ]
	],
	"npc_0327": [
	 "ANALYTICAL",
	 "https://blast.tv/article/pimp-interview-blast-spring-groups",
	 [
	  "Хочу разбирать игру и применять выводы на практике",
	  "Want to analyze games and apply the findings"
	 ],
	 [
	  "Интересно разобрать, какие решения принесли победу",
	  "Interested in which decisions brought the win"
	 ],
	 [
	  "Пора найти причины результата, а не только смотреть на счёт",
	  "Time to find the causes, not just look at the score"
	 ]
	],
	"npc_900147": [
	 "ANALYTICAL",
	 "https://www.hltv.org/news/41009",
	 [
	  "Хочу развивать интерес к LAN и анализировать качественный CS",
	  "Want to grow interest in LANs and analyze quality CS"
	 ],
	 [
	  "Хорошая игра, есть что разобрать и запомнить",
	  "Good game, plenty to review and remember"
	 ],
	 [
	  "Интересно понять, какие решения изменили исход",
	  "Want to understand which decisions changed the outcome"
	 ]
	],
	"npc_900148": [
	 "CALM",
	 "https://kwtd.gg/games/cs2?section=youtube",
	 [
	  "Хочу делать основы CS понятнее через собственную практику",
	  "Want to make CS fundamentals clearer through my own practice"
	 ],
	 [
	  "Хорошо, когда базовые принципы работают",
	  "Nice when the fundamentals work"
	 ],
	 [
	  "Возвращаюсь к позициям, гранатам и понятным решениям",
	  "Back to positioning, utility and clear decisions"
	 ]
	],
	"npc_900000": [
	 "WARM",
	 "https://t.me/s/wTeamCs?before=3150",
	 [
	  "Хочу собрать сильный стак и поиграть на LAN",
	  "Want a strong stack and some LAN games"
	 ],
	 [
	  "Кайф, что собрались и сыграли вместе",
	  "Feels good to get together and play well"
	 ],
	 [
	  "Обидно, но ещё соберёмся и попробуем",
	  "Hurts, but we'll get together and try again"
	 ]
	],
	"npc_900002": [
	 "IMPULSIVE",
	 "https://t.me/s/wTeamCs?before=3150",
	 [
	  "Хочу вернуть свой лучший AWP и меньше отдавать раунды",
	  "Want my best AWP back and fewer thrown rounds"
	 ],
	 [
	  "Кайф, забрали. Пора выдохнуть",
	  "Feels good, took it. Time to breathe"
	 ],
	 [
	  "Блин, надо возвращать форму",
	  "Damn, need to get my form back"
	 ]
	],
	"npc_900003": [
	 "COMPETITIVE",
	 "https://t.me/s/wTeamCs?before=3150",
	 [
	  "Хочу уверенно играть в сильном стаке и проверять себя на LAN",
	  "Want confident play in a strong stack and to test myself on LAN"
	 ],
	 [
	  "Хороший результат, надо держать уровень",
	  "Good result, need to keep the level"
	 ],
	 [
	  "Нужны более качественные контакты и размены",
	  "Need better fights and trades"
	 ]
	],
	"npc_900010": [
	 "WARM",
	 "https://taverna.gg/cs2/news/buster-i-evelone-sygrayut-na-rofl-streamers-battle-po-cs2-ot-shadowkek/",
	 [
	  "Хочу хороший состав для медийных турниров",
	  "Want a good media tournament roster"
	 ],
	 [
	  "Приятно выиграть вместе с ребятами",
	  "Nice to win with the guys"
	 ],
	 [
	  "Будем собираться и пробовать снова",
	  "We'll get together and try again"
	 ]
	],
	"npc_900011": [
	 "WARM",
	 "https://taverna.gg/cs2/news/buster-i-evelone-sygrayut-na-rofl-streamers-battle-po-cs2-ot-shadowkek/",
	 [
	  "Хочу интересные медийные матчи и сильные составы",
	  "Want interesting media games and strong rosters"
	 ],
	 [
	  "Классный момент для команды и зрителей",
	  "Great moment for the team and viewers"
	 ],
	 [
	  "Нужно сделать следующую игру интереснее и сильнее",
	  "Need a more interesting and stronger next game"
	 ]
	],
	"npc_900012": [
	 "ANALYTICAL",
	 "https://taverna.gg/cs2/news/buster-i-evelone-sygrayut-na-rofl-streamers-battle-po-cs2-ot-shadowkek/",
	 [
	  "Хочу больше интересных шоу-матчей и хороших командных историй",
	  "Want more interesting showmatches and team stories"
	 ],
	 [
	  "Такие игры хочется запомнить",
	  "Games like this are worth remembering"
	 ],
	 [
	  "Есть что обсуждать и улучшать к следующему матчу",
	  "Plenty to discuss and improve before the next game"
	 ]
	],
	"npc_900018": [
	 "IMPULSIVE",
	 "https://taverna.gg/cs2/news/buster-i-evelone-sygrayut-na-rofl-streamers-battle-po-cs2-ot-shadowkek/",
	 [
	  "Хочу держать темп даже после плохого начала",
	  "Want to keep tempo even after a rough start"
	 ],
	 [
	  "Кайф, наконец хороший результат",
	  "Feels great, finally a good result"
	 ],
	 [
	  "Пора остыть и возвращаться к игре",
	  "Time to cool down and get back to playing"
	 ]
	]
}
const ROLE_FOCUS := {
	"AWP": [
	 [
	  "точнее выбирать углы с AWP",
	  "choose AWP angles more accurately"
	 ],
	 [
	  "лучше читать пик соперника",
	  "read enemy peeks better"
	 ],
	 [
	  "сохранять хладнокровие с AWP",
	  "stay composed with the AWP"
	 ],
	 [
	  "увереннее менять снайперскую позицию",
	  "switch AWP positions confidently"
	 ],
	 [
	  "работать над первым выстрелом",
	  "work on the first shot"
	 ],
	 [
	  "меньше отдавать винтовку после контакта",
	  "lose the rifle less often after contact"
	 ],
	 [
	  "стабильнее играть с ограниченной экономикой",
	  "play more consistently on limited economy"
	 ],
	 [
	  "лучше чувствовать снайперские тайминги",
	  "read AWP timings better"
	 ]
	],
	"IGL": [
	 [
	  "упрощать сложные коллы",
	  "simplify complex calls"
	 ],
	 [
	  "выстраивать структуру раундов",
	  "build round structure"
	 ],
	 [
	  "лучше читать экономику соперника",
	  "read opponent economy better"
	 ],
	 [
	  "поддерживать дисциплину состава",
	  "maintain roster discipline"
	 ],
	 [
	  "слышать обратную связь тиммейтов",
	  "listen to teammate feedback"
	 ],
	 [
	  "находить решения в середине раунда",
	  "find mid-round solutions"
	 ],
	 [
	  "развивать адаптацию к сопернику",
	  "improve adaptation to opponents"
	 ],
	 [
	  "делать подготовку полезнее",
	  "make preparation more useful"
	 ]
	],
	"ENTRY": [
	 [
	  "выбирать более чистые первые контакты",
	  "choose cleaner opening fights"
	 ],
	 [
	  "синхронизировать выходы с разменами",
	  "synchronize entries with trades"
	 ],
	 [
	  "сохранять темп без лишнего риска",
	  "maintain tempo without unnecessary risk"
	 ],
	 [
	  "лучше читать защитные позиции",
	  "read defensive positions better"
	 ],
	 [
	  "создавать пространство для напарников",
	  "create space for teammates"
	 ],
	 [
	  "точнее выбирать момент выхода",
	  "time entries more accurately"
	 ],
	 [
	  "работать над движением в контактах",
	  "work on movement during fights"
	 ],
	 [
	  "сильнее открывать сложные раунды",
	  "open difficult rounds more effectively"
	 ]
	],
	"SUPPORT": [
	 [
	  "делать размены надёжнее",
	  "make trades more reliable"
	 ],
	 [
	  "давать более полезную информацию",
	  "give more useful information"
	 ],
	 [
	  "работать над таймингами гранат",
	  "work on utility timings"
	 ],
	 [
	  "лучше прикрывать напарников",
	  "cover teammates better"
	 ],
	 [
	  "сохранять полезность в меньшинстве",
	  "stay useful when outnumbered"
	 ],
	 [
	  "упрощать командные выходы",
	  "simplify team executes"
	 ],
	 [
	  "согласовывать флешки с первыми контактами",
	  "coordinate flashes with opening fights"
	 ],
	 [
	  "играть на пользу команды в сложных раундах",
	  "help the team in difficult rounds"
	 ]
	],
	"RIFLER": [
	 [
	  "точнее выбирать дистанцию контакта",
	  "choose fight distances more accurately"
	 ],
	 [
	  "стабильнее реализовывать размены",
	  "trade more consistently"
	 ],
	 [
	  "контролировать спрей под давлением",
	  "control spray under pressure"
	 ],
	 [
	  "работать над прицелом и движением",
	  "work on crosshair placement and movement"
	 ],
	 [
	  "лучше чувствовать поздние тайминги",
	  "read late timings better"
	 ],
	 [
	  "надёжнее держать свои позиции",
	  "hold positions more reliably"
	 ],
	 [
	  "расширять пул карт",
	  "expand the map pool"
	 ],
	 [
	  "меньше рисковать в выигрышных ситуациях",
	  "take fewer risks in winning positions"
	 ]
	]
}
const CATEGORY_GOALS := {
	"PRO": [
	 [
	  "Хочу бороться за место на большой сцене",
	  "Want a place on the big stage"
	 ],
	 [
	  "Цель — приносить пользу на длинных сериях",
	  "Goal: contribute in long series"
	 ],
	 [
	  "Хочу стабильную форму на турнирах",
	  "Want consistent tournament form"
	 ],
	 [
	  "Буду стремиться к сильным командным результатам",
	  "Aiming for strong team results"
	 ],
	 [
	  "Хочу выигрывать важные матчи, а не только раунды",
	  "Want to win important matches, not just rounds"
	 ],
	 [
	  "Нужен качественный прогресс на дистанции",
	  "Need meaningful long-term progress"
	 ],
	 [
	  "Хочу заслужить доверие сильного состава",
	  "Want to earn the trust of a strong roster"
	 ],
	 [
	  "Цель — играть лучше под давлением",
	  "Goal: play better under pressure"
	 ]
	],
	"COMPETITIVE": [
	 [
	  "Хочу перейти от рейтинговых игр к серьёзным соревнованиям",
	  "Want to move from ranked games to serious competition"
	 ],
	 [
	  "Буду доказывать уровень в сильных лобби",
	  "Want to prove my level in tough lobbies"
	 ],
	 [
	  "Цель — заслужить шанс в составе",
	  "Goal: earn a roster opportunity"
	 ],
	 [
	  "Хочу стабильно играть против разных соперников",
	  "Want consistent play against varied opponents"
	 ],
	 [
	  "Нужна длинная дистанция хороших матчей",
	  "Need a long run of good games"
	 ],
	 [
	  "Хочу расти через практику, а не слова",
	  "Want to grow through practice, not words"
	 ],
	 [
	  "Цель — перейти на следующий уровень",
	  "Goal: reach the next level"
	 ],
	 [
	  "Буду искать свой стиль в соревнованиях",
	  "Looking for my competitive style"
	 ]
	],
	"VETERAN": [
	 [
	  "Хочу использовать опыт вместо лишней спешки",
	  "Want to use experience instead of rushing"
	 ],
	 [
	  "Хочу адаптировать привычки к современному CS",
	  "Want to adapt old habits to modern CS"
	 ],
	 [
	  "Цель — быть полезным в новой главе карьеры",
	  "Goal: contribute in a new career chapter"
	 ],
	 [
	  "Хочу выигрывать умными решениями",
	  "Want to win through smart decisions"
	 ],
	 [
	  "Пусть опыт работает на команду",
	  "Want my experience to benefit the team"
	 ],
	 [
	  "Хочу проверить себя против нового поколения",
	  "Want to test myself against the new generation"
	 ],
	 [
	  "Цель — надёжность вместо погони за цифрами",
	  "Goal: reliability rather than chasing numbers"
	 ],
	 [
	  "Хочу сохранить удовольствие от соревновательной игры",
	  "Want to keep enjoying competition"
	 ]
	],
	"STREAMER": [
	 [
	  "Хочу интересные игры, в которых есть чему учиться",
	  "Want interesting games with something to learn"
	 ],
	 [
	  "Цель — хороший стак и сильные командные раунды",
	  "Goal: a good stack and strong team rounds"
	 ],
	 [
	  "Хочу совмещать удовольствие от игры с прогрессом",
	  "Want to balance enjoyment and progress"
	 ],
	 [
	  "Хочу чаще радовать зрителей качественной игрой",
	  "Want to entertain viewers with quality play"
	 ],
	 [
	  "Не хочу терять дружескую атмосферу в сложных матчах",
	  "Don't want to lose a friendly atmosphere in tough matches"
	 ],
	 [
	  "Хочу проверять себя в разных форматах игры",
	  "Want to test myself in different formats"
	 ],
	 [
	  "Цель — меньше суеты и больше полезной игры",
	  "Goal: less chaos, more useful play"
	 ],
	 [
	  "Хочу найти напарников, с которыми приятно расти",
	  "Want teammates who make progress enjoyable"
	 ]
	]
}
const REACTIONS := {
	"WIN": [
	 [
	  "Хочу закрепить этот результат",
	  "Want to build on this result"
	 ],
	 [
	  "Следующая цель уже впереди",
	  "Next goal is ahead"
	 ],
	 [
	  "Спасибо за поддержку, пора выдохнуть",
	  "Thanks for the support, time to breathe"
	 ],
	 [
	  "Победа не отменяет дальнейшую работу",
	  "Winning doesn't end the work"
	 ],
	 [
	  "Приятно, когда усилия дают результат",
	  "Nice when effort pays off"
	 ],
	 [
	  "Пора сохранить этот уровень",
	  "Time to maintain this level"
	 ],
	 [
	  "Рад за всех, кто помог",
	  "Happy for everyone who helped"
	 ],
	 [
	  "Хочу ещё раз почувствовать этот момент",
	  "Want to experience this again"
	 ]
	],
	"LOSS": [
	 [
	  "Нужно спокойно разобрать ошибки",
	  "Need a calm review of mistakes"
	 ],
	 [
	  "Не хочу останавливаться на этом результате",
	  "Don't want to stop at this result"
	 ],
	 [
	  "Хочу вернуться сильнее",
	  "Want to return stronger"
	 ],
	 [
	  "Извините, что не дожали",
	  "Sorry we fell short"
	 ],
	 [
	  "Буду искать решение, а не оправдания",
	  "Looking for solutions, not excuses"
	 ],
	 [
	  "Пора поменять подход к подготовке",
	  "Time to rethink preparation"
	 ],
	 [
	  "Следующий шанс надо использовать лучше",
	  "Need to use the next chance better"
	 ],
	 [
	  "Нужно вернуть уверенность",
	  "Need to regain confidence"
	 ]
	],
	"MVP": [
	 [
	  "Хочу, чтобы личный результат помогал составу",
	  "Want individual results to help the roster"
	 ],
	 [
	  "Надо подтвердить этот уровень на дистанции",
	  "Need to prove this level over time"
	 ],
	 [
	  "Ценю поддержку, продолжу работать",
	  "Appreciate the support, will keep working"
	 ],
	 [
	  "Хочу повторить качество игры",
	  "Want to repeat this quality of play"
	 ]
	],
	"TOP": [
	 [
	  "Хочу поднять планку ещё выше",
	  "Want to raise the bar further"
	 ],
	 [
	  "Цель — подтверждать уровень каждый сезон",
	  "Goal: confirm my level every season"
	 ],
	 [
	  "Спасибо тем, кто поддерживал",
	  "Thanks to everyone who supported me"
	 ],
	 [
	  "Новый год — новые цели",
	  "New year, new goals"
	 ]
	],
	"TEAM": [
	 [
	  "Хочу найти своё место в системе",
	  "Want to find my place in the system"
	 ],
	 [
	  "Пора выстроить взаимодействие",
	  "Time to build coordination"
	 ],
	 [
	  "Хочу заслужить доверие напарников",
	  "Want to earn teammates' trust"
	 ],
	 [
	  "Начинаю с работы над своей ролью",
	  "Starting with work on my role"
	 ]
	],
	"FREE": [
	 [
	  "Буду искать подходящую возможность",
	  "Looking for the right opportunity"
	 ],
	 [
	  "Хочу подготовиться к следующей главе",
	  "Want to prepare for the next chapter"
	 ],
	 [
	  "Пока сосредоточусь на личном прогрессе",
	  "Focusing on personal progress for now"
	 ],
	 [
	  "Не хочу торопить выбор",
	  "Don't want to rush the choice"
	 ]
	]
}

static func profile(person: Dictionary) -> Dictionary:
	var id := str(person.get("id",""))
	if id.is_empty() or id=="you" or id.begins_with("npc_alt_") or bool(person.get("is_alias",false)): return {}
	# New generations are fictional even when a handle matches a public figure.
	if person.has("debut_day") and not Lore.REFERENCE.has(id) and Expansion.lookup(id).is_empty() and Streamers.lookup_profile(id).is_empty(): return {}
	var record := Expansion.lookup(id)
	if not record.is_empty():
		var category := str(record.get("category",""))
		if CATEGORY_GOALS.has(category): return {"id":id,"name":record["name"],"role":record.get("role","RIFLER"),"category":category,"source":record.get("source","")}
		return {}
	var base := Streamers.lookup_profile(id)
	if not base.is_empty(): return {"id":id,"name":base["name"],"role":base.get("role","RIFLER"),"category":"STREAMER","source":base.get("source","")}
	if not Lore.REFERENCE.has(id): return {}
	var row: Array=Lore.REFERENCE[id]
	if not CATEGORY_GOALS.has(row[3]): return {}
	return {"id":id,"name":row[0],"role":row[4],"category":row[3],"source":row[2]}

static func _role(person: Dictionary,record: Dictionary) -> String:
	var role := str(person.get("role",person.get("preferred_role",record.get("role","RIFLER")))).to_upper()
	if role=="AWPER": role="AWP"
	return role if ROLE_FOCUS.has(role) else str(record.get("role","RIFLER"))

static func style(person: Dictionary,fallback: String) -> String:
	var record := profile(person)
	var row: Array=RESEARCH.get(str(record.get("id","")),[])
	return str(row[0]) if not row.is_empty() else fallback

static func phrase(person: Dictionary,topic: String,seed: int,language: String) -> String:
	var record := profile(person)
	if record.is_empty(): return ""
	var id: String=record["id"]
	var lang := 0 if language=="ru" else 1
	var signature := (id+"/link-profile-focus-v2").hash()
	var authored: Array=RESEARCH.get(id,[])
	# Preserve specific researched themes, but alternate with role and career
	# goals so an individual does not repeat one catchphrase every week.
	if not authored.is_empty() and posmod(seed,3)!=2:
		var group := 3 if topic=="WIN" else 4 if topic=="LOSS" else 2
		return str(authored[group][lang])
	if REACTIONS.has(topic) and posmod(seed,3)!=0:
		var responses: Array=REACTIONS[topic]
		return str(responses[posmod(signature+seed,responses.size())][lang])
	var goal: Array=GOALS.get(id,[])
	if not goal.is_empty() and posmod(seed,3)==0: return str(goal[lang])
	var role := _role(person,record)
	var pool: Array=ROLE_FOCUS.get(role,ROLE_FOCUS["RIFLER"])
	var focus: Array=pool[posmod(signature+(seed>>2),pool.size())]
	if posmod(seed,4)!=3:
		return ("Хочу " if lang==0 else "Want to ")+str(focus[lang])
	var category_pool: Array=CATEGORY_GOALS[record["category"]]
	return str(category_pool[posmod((id+"/link-career-goal-v2").hash()+seed,category_pool.size())][lang])
