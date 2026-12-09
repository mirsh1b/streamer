extends RefCounted

# Shared presentation tokens, original identity marks and interface preferences.
const PREFS_PATH := "user://next_round_ui.cfg"
const BG := Color("#090e17")
const SIDEBAR := Color("#101926")
const PANEL := Color("#15202e")
const PANEL_ALT := Color("#1a2939")
const LINE := Color("#304154")
const TEXT := Color("#edf3fa")
const MUTED := Color("#a5b5c5")
const FAINT := Color("#8495a7")
const ACCENT := Color("#c4f447")
const ACCENT_DARK := Color("#303e22")
const MAPS := ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
const MAP_COLORS := [Color("#d4a36f"), Color("#c66e50"), Color("#73a585"), Color("#73a1c8"), Color("#bfa769")]
const RU := {
	"01   OVERVIEW": "01   ОБЗОР",
	"02   FACEIT HUB": "02   FACEIT",
	"03   YOUR SQUAD": "03   СОСТАВ",
	"04   PRO SCENE": "04   ПРО-СЦЕНА",
	"05   TRAINING": "05   ТРЕНИРОВКИ",
	"06   FACEIT LADDER": "06   РЕЙТИНГ",
	"07   STATISTICS": "07   СТАТИСТИКА",
	"08   TRANSFERS": "08   ТРАНСФЕРЫ",
	"09   INBOX": "09   УВЕДОМЛЕНИЯ",
	"10   MENU & SETTINGS": "10   МЕНЮ И НАСТРОЙКИ",
	"YOUR CAREER": "ВАША КАРЬЕРА",
	"PLAYER STATUS": "СТАТУС ИГРОКА",
	"CAREER HUB": "ЦЕНТР КАРЬЕРЫ",
	"FACEIT MATCHMAKING": "ПОИСК МАТЧА FACEIT",
	"FACEIT LADDER": "РЕЙТИНГ FACEIT",
	"CAREER ANALYTICS": "АНАЛИТИКА КАРЬЕРЫ",
	"CAREER & TRANSFERS": "КАРЬЕРА И ТРАНСФЕРЫ",
	"YOUR SQUAD": "ВАШ СОСТАВ",
	"THE PROFESSIONAL SCENE": "ПРОФЕССИОНАЛЬНАЯ СЦЕНА",
	"PLAYER DEVELOPMENT": "РАЗВИТИЕ ИГРОКА",
	"Your name starts here.": "Здесь начинается ваша карьера.",
	"One player. One goal. Build a reputation, climb the ladder and earn a place on the pro stage.": "Развивайтесь, поднимайтесь в рейтинге и заслужите место на профессиональной сцене.",
	"FROM PUBLIC LOBBIES\nTO THE BIG STAGE": "ОТ ПУБЛИЧНЫХ МАТЧЕЙ\nДО БОЛЬШОЙ СЦЕНЫ",
	"Build your career through FACEIT, team trials and professional contracts.": "Стройте карьеру через FACEIT, просмотры и контракты.",
	"ENTER FACEIT HUB   →": "ПЕРЕЙТИ В FACEIT   →",
	"CAREER & TRANSFERS   →": "КАРЬЕРА И ТРАНСФЕРЫ   →",
	"NEXT MILESTONE": "СЛЕДУЮЩАЯ ЦЕЛЬ",
	"YOUR FIRST PROFESSIONAL GATE": "ПУТЬ В ПРОФЕССИОНАЛЫ",
	"CURRENT ELO": "ТЕКУЩИЙ ELO",
	"MATCH RECORD": "РЕЗУЛЬТАТЫ",
	"WIN RATE": "ПРОЦЕНТ ПОБЕД",
	"PLAYER SKILL": "НАВЫК ИГРОКА",
	"Starting rating: 650": "Стартовый рейтинг: 650",
	"Build consistency": "Развивайте стабильность",
	"Individual development": "Личное развитие",
	"RECENT FORM": "ТЕКУЩАЯ ФОРМА",
	"LAST MATCHES": "ПОСЛЕДНИЕ МАТЧИ",
	"NO MATCHES YET": "МАТЧЕЙ ПОКА НЕТ",
	"Every match moves your career forward.": "Каждый матч развивает вашу карьеру.",
	"THE PRO SCENE": "ПРО-СЦЕНА",
	"THREE LEVELS. ONE DESTINATION.": "ТРИ УРОВНЯ. ОДНА ЦЕЛЬ.",
	"UNLOCKED": "ОТКРЫТО",
	"LOCKED": "ЗАКРЫТО",
	"ACCESS GRANTED": "ДОСТУП ОТКРЫТ",
	"Prove it in the server.": "Докажите свой уровень.",
	"Queue solo or with up to two squadmates. Matchmaking uses the current career ladder.": "Играйте в одиночку или с двумя друзьями. Поиск учитывает текущий рейтинг.",
	"MATCHMAKING": "ПОИСК МАТЧА",
	"STANDARD 5V5  ·  SOLO / PARTY": "5 НА 5 · СОЛО / ГРУППА",
	"FIRST TO 13": "ДО 13 РАУНДОВ",
	"MR12 regulation · side switch · overtime at 12:12": "MR12 · смена сторон · овертайм при 12:12",
	"SELECT MAP": "ВЫБОР КАРТЫ",
	"MAP POOL  /  5 MAPS": "ПУЛ ИЗ 5 КАРТ",
	"FIND MATCH   →": "НАЙТИ МАТЧ   →",
	"SEARCHING...": "ПОИСК...",
	"Ready to queue · 1,000 simulated competitors.": "Поиск доступен · 1000 виртуальных соперников.",
	"YOUR LADDER": "ВАШ РЕЙТИНГ",
	"PERSONAL RATING": "ЛИЧНЫЙ РЕЙТИНГ",
	"VIEW LIVE LADDER": "ТАБЛИЦА РЕЙТИНГА",
	"MATCH REPORT": "ОТЧЁТ О МАТЧЕ",
	"LATEST RESULT": "ПОСЛЕДНИЙ РЕЗУЛЬТАТ",
	"No matches played yet.": "Матчей пока нет.",
	"Start your first 5v5 to generate a live scoreline, round timeline and match rating.": "Сыграйте первый матч, чтобы увидеть счёт, раунды и рейтинг.",
	"OPEN MATCH ROOM": "ОТКРЫТЬ МАТЧ",
	"VICTORY": "ПОБЕДА",
	"DEFEAT": "ПОРАЖЕНИЕ",
	"ROUND TIMELINE": "ХРОНОЛОГИЯ РАУНДОВ",
	"BACK TO MATCHMAKING": "ВЕРНУТЬСЯ К ПОИСКУ",
	"YOUR TEAM": "ВАША КОМАНДА",
	"OPPONENTS": "СОПЕРНИКИ",
	"MATCH FOUND": "МАТЧ НАЙДЕН",
	"ACCEPT": "ПРИНЯТЬ",
	"DECLINE": "ОТКЛОНИТЬ",
	"FACEIT · MATCH FOUND": "FACEIT · МАТЧ НАЙДЕН",
	"Five players. One shared goal.": "Пять игроков. Одна цель.",
	"ROOKIE MIX": "КОМАНДА НОВИЧКОВ",
	"CURRENT 5-PLAYER LINEUP": "ТЕКУЩАЯ ПЯТЁРКА",
	"SCOUTING REPORT": "ОТЧЁТ СКАУТА",
	"WHAT GETS YOU NOTICED": "КАК ПРИВЛЕЧЬ ВНИМАНИЕ",
	"VIEW PRO SCENE   →": "ПРО-СЦЕНА   →",
	"The stage is waiting.": "Сцена ждёт.",
	"Turn practice into progress.": "Тренировки превращаются в прогресс.",
	"INDIVIDUAL SKILL": "ИНДИВИДУАЛЬНЫЙ НАВЫК",
	"CURRENT PLAYER DEVELOPMENT": "РАЗВИТИЕ ИГРОКА",
	"Training does not directly award ELO. It improves your performance in future matches.": "Тренировки не дают Elo напрямую, но улучшают игру в матчах.",
	"AIM LAB": "ТРЕНИРОВКА AIM",
	"UTILITY ROOM": "ТРЕНИРОВКА ГРАНАТ",
	"DEMO REVIEW": "РАЗБОР ДЕМО",
	"FOCUS SESSION": "ТРЕНИРОВКА",
	"START SESSION": "НАЧАТЬ",
	"The ladder never stands still.": "Рейтинг постоянно меняется.",
	"GLOBAL RANK": "МИРОВОЕ МЕСТО",
	"YOUR ELO": "ВАШ ELO",
	"LEADER ELO": "ELO ЛИДЕРА",
	"PLAYER RANKINGS": "РЕЙТИНГ ИГРОКОВ",
	"GLOBAL ELO POSITION IS RETAINED WHEN FILTERING": "ПРИ ФИЛЬТРАЦИИ МЕСТО В РЕЙТИНГЕ СОХРАНЯЕТСЯ",
	"SEARCH": "ПОИСК",
	"RESET": "СБРОС",
	"RANK": "МЕСТО",
	"PLAYER": "ИГРОК",
	"REGION": "РЕГИОН",
	"TIER": "ТИР",
	"PLAYED": "МАТЧИ",
	"AVG K": "СР. K",
	"PREVIOUS": "НАЗАД",
	"NEXT": "ДАЛЕЕ",
	"MY POSITION": "МОЁ МЕСТО",
	"No matching players.": "Игроки не найдены.",
	"ALL": "ВСЕ",
	"MATCHES": "МАТЧИ",
	"AVG KILLS": "СР. УБИЙСТВА",
	"Find player or country": "Поиск игрока или страны",
	"Know your game.": "Знайте свою игру.",
	"ELO HISTORY": "ИСТОРИЯ ELO",
	"LAST 50 TRACKED MATCHES": "ПОСЛЕДНИЕ 50 МАТЧЕЙ",
	"PEAK ELO": "ПИК ELO",
	"HEADSHOTS": "ХЕДШОТЫ",
	"KILLS": "УБИЙСТВА",
	"DEATHS": "СМЕРТИ",
	"ASSISTS": "ПОМОЩЬ",
	"MAP PERFORMANCE": "СТАТИСТИКА КАРТ",
	"TRACKED MATCHES BY MAP": "МАТЧИ ПО КАРТАМ",
	"MATCH ARCHIVE": "АРХИВ МАТЧЕЙ",
	"MATCH SCOREBOARD": "ТАБЛИЦА МАТЧА",
	"CURRENT STREAK": "ТЕКУЩАЯ СЕРИЯ",
	"BEST RATING": "ЛУЧШИЙ РЕЙТИНГ",
	"BEST KILLS": "РЕКОРД УБИЙСТВ",
	"OVERTIMES": "ОВЕРТАЙМЫ",
	"MVP AWARDS": "НАГРАДЫ MVP",
	"RESULT": "РЕЗУЛЬТАТ",
	"SCORE": "СЧЁТ",
	"CHANGE": "ИЗМЕНЕНИЕ",
	"WIN": "ПОБЕДА",
	"LOSS": "ПОРАЖЕНИЕ",
	"Your professional journey": "Профессиональная карьера",
	"CAREER STATUS": "СТАТУС КАРЬЕРЫ",
	"CURRENT CONTRACT": "ТЕКУЩИЙ КОНТРАКТ",
	"TEAM / ROLE / COACH TRUST": "КОМАНДА / РОЛЬ / ДОВЕРИЕ",
	"TRANSFER INBOX": "ТРАНСФЕРНЫЕ ПРЕДЛОЖЕНИЯ",
	"INVITATIONS / TRIALS / OFFERS": "ПРИГЛАШЕНИЯ / ПРОСМОТРЫ / ОФФЕРЫ",
	"ROAD TO T1": "ПУТЬ К T1",
	"SCOUT REQUIREMENTS": "ТРЕБОВАНИЯ СКАУТОВ",
	"RECENT TEAM RESULTS": "РЕЗУЛЬТАТЫ КОМАНДЫ",
	"CAREER TIMELINE": "ХРОНОЛОГИЯ КАРЬЕРЫ",
	"LATEST MESSAGES": "ПОСЛЕДНИЕ СООБЩЕНИЯ",
	"No messages yet.": "Сообщений пока нет.",
	"No team matches yet.": "Командных матчей пока нет.",
	"GO TO TRAINING": "НА ТРЕНИРОВКУ",
	"PLAY OFFICIAL TEAM MAP": "ИГРАТЬ ОФИЦИАЛЬНЫЙ МАТЧ",
	"RENEW CONTRACT": "ПРОДЛИТЬ КОНТРАКТ",
	"ACCEPT CONTRACT": "ПРИНЯТЬ КОНТРАКТ",
	"PLAY TRIAL MAP": "ИГРАТЬ ПРОСМОТР",
	"DECLINE / WITHDRAW": "ОТКЛОНИТЬ",
	"DECLINE ALL INVITATIONS": "ОТКЛОНИТЬ ПРИГЛАШЕНИЯ",
	"MENU & SETTINGS": "МЕНЮ И НАСТРОЙКИ",
	"NOTIFICATIONS": "УВЕДОМЛЕНИЯ",
	"Career inbox": "Уведомления карьеры",
	"Recent match results and club messages.": "Последние результаты и сообщения клубов.",
	"CLUB INBOX": "СООБЩЕНИЯ КЛУБОВ",
	"RECENT RESULTS": "ПОСЛЕДНИЕ РЕЗУЛЬТАТЫ",
	"No recent results.": "Результатов пока нет.",
	"OPEN TRANSFERS": "ОТКРЫТЬ ТРАНСФЕРЫ",
	"OPEN STATISTICS": "ОТКРЫТЬ СТАТИСТИКУ",
	"Continue your career": "Продолжить карьеру",
	"Display and language preferences are stored separately from your career.": "Настройки экрана и языка хранятся отдельно от карьеры.",
	"CONTINUE CAREER": "ПРОДОЛЖИТЬ КАРЬЕРУ",
	"DISPLAY & LANGUAGE": "ЭКРАН И ЯЗЫК",
	"LANGUAGE": "ЯЗЫК",
	"UI SCALE": "МАСШТАБ ИНТЕРФЕЙСА",
	"PAGE ANIMATIONS": "АНИМАЦИИ СТРАНИЦ",
	"QUIT GAME": "ВЫЙТИ ИЗ ИГРЫ",
	"PROFILE": "ПРОФИЛЬ",
	"CLOSE": "ЗАКРЫТЬ",
	"ELO PROGRESSION": "ДИНАМИКА ELO",
	"PLAYER PROFILE": "ПРОФИЛЬ ИГРОКА",
	"MAP CARDS": "КАРТОЧКИ КАРТ",
	"Choose your next battlefield.": "Выберите следующую карту.",
	"SELECTED": "ВЫБРАНО",
	"MAP": "КАРТА",
	"DAY": "ДЕНЬ",
	"Unknown player": "Игрок не найден",
	"Quit NEXT ROUND?": "Выйти из NEXT ROUND?",
	"Cancel": "Отмена",
	"MAIN MENU": "ГЛАВНОЕ МЕНЮ",
	"09   SOCIAL": "09   ДРУЗЬЯ",
	"10   INBOX": "10   УВЕДОМЛЕНИЯ",
	"11   INTERFACE": "11   ИНТЕРФЕЙС",
	"INTERFACE SETTINGS": "НАСТРОЙКИ ИНТЕРФЕЙСА",
	"FACEIT PROFILE": "ПРОФИЛЬ FACEIT",
	"FACEIT SOCIAL": "ДРУЗЬЯ FACEIT",
	"CANCEL SEARCH": "ОТМЕНИТЬ ПОИСК",
	"AWAITING ACCEPTANCE": "ОЖИДАНИЕ ПРИНЯТИЯ",
	"VOTE & ACCEPT": "ГОЛОСОВАТЬ И ПРИНЯТЬ",
	"PREFERRED MAP / VOTED BEFORE ACCEPTANCE": "ПРЕДПОЧТИТЕЛЬНАЯ КАРТА / ГОЛОСОВАНИЕ",
	"Queue solo or in a five-player party. Matchmaking expands its ELO range over time.": "Играйте в одиночку или в группе до пяти человек. Диапазон Elo поиска постепенно расширяется.",
	"MATCH HISTORY": "ИСТОРИЯ МАТЧЕЙ",
	"BACK": "НАЗАД",
	"BACK TO FACEIT": "ВЕРНУТЬСЯ В FACEIT",
	"FIND PLAYERS": "НАЙТИ ИГРОКОВ",
	"FRIENDS": "ДРУЗЬЯ",
	"YOUR REGION": "ВАШ РЕГИОН",
	"INCOMING PARTY INVITES": "ПРИГЛАШЕНИЯ В ГРУППУ",
	"ADD FRIEND": "ДОБАВИТЬ В ДРУЗЬЯ",
	"REMOVE FRIEND": "УДАЛИТЬ ИЗ ДРУЗЕЙ",
	"INVITE TO PARTY": "ПРИГЛАСИТЬ В ГРУППУ",
	"REMOVE FROM PARTY": "УБРАТЬ ИЗ ГРУППЫ",
	"UNFRIEND": "УДАЛИТЬ ИЗ ДРУЗЕЙ",
	"PLAYER DETAILS": "ДАННЫЕ ИГРОКА",
	"RECENT MATCHES": "ПОСЛЕДНИЕ МАТЧИ",
	"SEASON ARCHIVE": "АРХИВ СЕЗОНОВ",
	"FRIENDS & INVITATIONS": "ДРУЗЬЯ И ПРИГЛАШЕНИЯ",
	"POST MATCH": "ПОСЛЕ МАТЧА",
	"REMATCH SAME TEN PLAYERS": "РЕВАНШ С ТЕМИ ЖЕ ИГРОКАМИ",
	"SORT BY": "СОРТИРОВКА",
	"ASCENDING": "ПО ВОЗРАСТАНИЮ",
	"DESCENDING": "ПО УБЫВАНИЮ",
	"RATING": "РЕЙТИНГ",
	"SKILL": "НАВЫК",
	"ROLE": "РОЛЬ",
	"01   HOME": "01   ГЛАВНАЯ",
	"02   CAREERS": "02   КАРЬЕРЫ",
	"03   SETTINGS": "03   НАСТРОЙКИ",
	"04   ABOUT": "04   ОБ ИГРЕ",
	"CAREER SIMULATOR    /    SEASON 01": "СИМУЛЯТОР КАРЬЕРЫ / СЕЗОН 01",
	"OFFLINE CAREER": "ОФЛАЙН-КАРЬЕРА",
	"Progress saved locally": "Прогресс сохраняется локально",
	"EXIT GAME": "ВЫЙТИ ИЗ ИГРЫ",
	"YOUR NEXT ROUND.": "ВАШ СЛЕДУЮЩИЙ РАУНД.",
	"THE CAREER": "КАРЬЕРА",
	"MAKE IT TO THE TOP.": "ДОБЕРИТЕСЬ ДО ВЕРШИНЫ.",
	"From anonymous rookie to the professional stage. Build a name that means something.": "От новичка до профессиональной сцены. Создайте себе имя.",
	"Train. Queue FACEIT. Earn contracts. Compete against a living ladder of 1,000 players.": "Тренируйтесь, играйте FACEIT и подписывайте контракты. Соревнуйтесь с 1000 игроков.",
	"CONTINUE CAREER   →": "ПРОДОЛЖИТЬ КАРЬЕРУ   →",
	"NEW CAREER / LOAD GAME": "НОВАЯ КАРЬЕРА / ЗАГРУЗКА",
	"FACEIT COMPETITORS": "ИГРОКИ FACEIT",
	"CAREER SLOTS": "СЛОТЫ КАРЬЕРЫ",
	"PROGRESSION": "ПРОГРЕССИЯ",
	"Choose your career.": "Выберите карьеру.",
	"Three independent careers. Each slot contains its own progress, statistics and FACEIT world.": "Три независимые карьеры с собственным прогрессом, статистикой и миром FACEIT.",
	"No career yet. Choose a slot to get started.": "Карьеры пока нет. Выберите слот.",
	"SAVE UNREADABLE": "СОХРАНЕНИЕ ПОВРЕЖДЕНО",
	"EMPTY SLOT": "ПУСТОЙ СЛОТ",
	"Start a new career at 650 Elo.": "Начните карьеру с 650 Elo.",
	"LOAD   →": "ЗАГРУЗИТЬ   →",
	"DELETE": "УДАЛИТЬ",
	"CREATE   +": "СОЗДАТЬ   +",
	"Create your player.": "Создайте игрока.",
	"PLAYER NICKNAME": "НИКНЕЙМ ИГРОКА",
	"START CAREER   →": "НАЧАТЬ КАРЬЕРУ   →",
	"BACK TO SLOTS": "К СПИСКУ СЛОТОВ",
	"CONFIRM": "ПОДТВЕРДИТЬ",
	"CANCEL": "ОТМЕНА",
	"DELETE CAREER?": "УДАЛИТЬ КАРЬЕРУ?",
	"EXIT NEXT ROUND?": "ВЫЙТИ ИЗ NEXT ROUND?",
	"Quit the game? Career progress is saved locally.": "Выйти из игры? Прогресс сохраняется локально.",
	"Your setup.": "Ваши настройки.",
	"DISPLAY": "ЭКРАН",
	"Window mode": "Режим окна",
	"Windowed": "Оконный",
	"Maximized": "Развёрнутый",
	"Fullscreen": "Полноэкранный",
	"Windowed resolution": "Разрешение окна",
	"PERFORMANCE / AUDIO": "ПРОИЗВОДИТЕЛЬНОСТЬ / ЗВУК",
	"FPS limit": "Ограничение FPS",
	"Unlimited": "Без ограничений",
	"Vertical sync": "Вертикальная синхронизация",
	"APPLY & SAVE": "ПРИМЕНИТЬ И СОХРАНИТЬ",
	"RESTORE DEFAULTS": "ПО УМОЛЧАНИЮ",
	"Settings saved.": "Настройки сохранены.",
	"Settings could not be saved.": "Не удалось сохранить настройки.",
	"The road to pro.": "Путь в профессионалы.",
	"CAREER LOOP": "ИГРОВОЙ ЦИКЛ",
	"A single-player esports career-management simulator.": "Одиночный симулятор карьеры киберспортсмена.",
	"%s — your career.": "%s — ваша карьера.",
	"FACEIT / PLAYER PROFILE": "FACEIT / ПРОФИЛЬ ИГРОКА",
	"FACEIT / SOCIAL": "FACEIT / ДРУЗЬЯ",
	"Your competitive circle.": "Ваш круг общения.",
	"MATCH IN PROGRESS": "МАТЧ ИДЁТ",
	"SAVE FAILED": "ОШИБКА СОХРАНЕНИЯ",
	"OPEN SOCIAL": "ОТКРЫТЬ ДРУЗЕЙ",
	"SOCIAL INVITES": "ПРИГЛАШЕНИЯ ДРУЗЕЙ"
}

static func translate(value: String, language: String) -> String:
	return str(RU.get(value, value)) if language == "ru" else value

static func load_preferences(path: String = PREFS_PATH) -> Dictionary:
	var config := ConfigFile.new()
	config.load(path)
	var language := str(config.get_value("interface", "language", "en"))
	var scale := float(config.get_value("interface", "scale", 1.0))
	return {"language": language if language in ["en", "ru"] else "en", "scale": clampf(scale, 0.9, 1.1), "animations": bool(config.get_value("interface", "animations", true))}

static func save_preferences(language: String, scale: float, animations: bool, path: String = PREFS_PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("interface", "language", language)
	config.set_value("interface", "scale", scale)
	config.set_value("interface", "animations", animations)
	return config.save(path)

static func surface(fill: Color, outline: Color, radius: int = 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 15
	for type in ["Button", "OptionButton", "LineEdit", "CheckButton", "Label", "PopupMenu"]:
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, ACCENT)
		theme.set_color("font_pressed_color", type, ACCENT)
		theme.set_color("font_disabled_color", type, FAINT)
	for type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type, surface(PANEL_ALT, LINE))
		theme.set_stylebox("hover", type, surface(PANEL_ALT.lightened(0.08), ACCENT))
		theme.set_stylebox("pressed", type, surface(ACCENT_DARK, ACCENT))
		theme.set_stylebox("disabled", type, surface(PANEL, LINE))
		var focus := surface(Color.TRANSPARENT, ACCENT)
		focus.set_border_width_all(2)
		theme.set_stylebox("focus", type, focus)
	theme.set_stylebox("normal", "LineEdit", surface(BG, LINE))
	theme.set_stylebox("focus", "LineEdit", surface(BG, ACCENT))
	theme.set_stylebox("panel", "PopupMenu", surface(PANEL, LINE))
	theme.set_stylebox("hover", "PopupMenu", surface(ACCENT_DARK, LINE))
	return theme
