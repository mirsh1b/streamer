# From FACEIT to Legend

**From FACEIT to Legend** — симулятор карьеры, в котором предстоит пройти путь от неизвестного игрока в Counter-Strike до профессиональной сцены.

## Основной принцип разработки

Хардкорная, реалистичная симуляция карьеры: сложность определяется конкуренцией, нехваткой времени и денег, усталостью, неопределённостью и последствиями решений, а не неработающим управлением или рутиной. NPC и игрок живут по одним правилам. Перед изменением прогрессии или экономики ознакомьтесь с [принципами хардкорного дизайна](docs/hardcore-design.md).

## Возможности первоначальной сборки

- Тёмный киберспортивный интерфейс карьеры с навигацией в духе Football Manager.
- Матчмейкинг 5 на 5 в стиле FACEIT: одиночный поиск или группа до трёх человек, подтверждение матча, таблица результатов и комната матча.
- Автоматическая симуляция матчей с журналом каждого раунда.
- Основное время заканчивается при 13 выигранных раундах; при счёте 12:12 начинаются дополнительные раунды (до четырёх побед с разницей в два).
- Постоянный рейтинг 1000 вымышленных соперников и игрока. Подбор учитывает рейтинги участников, иногда расширяет диапазон поиска и начисляет ELO по средним рейтингам обеих команд (K=50). Статистика последних 20 матчей и позиции меняются с течением игровых дней; начальная история NPC симулируется.
- Вымышленные команды и игроки уровней T3, T2 и T1.
- Индивидуальное развитие навыков: стрельба, гранаты и понимание игры.
- Локальные сохранения карьеры от user://careers/career_1.json до career_3.json (независимые карьеры, резервные копии предыдущих сохранений и перенос старого формата).

## Запуск

Откройте папку проекта в **Godot 4.8 Stable** и нажмите F5 для перехода в главное меню.

## Автоматизированная проверка симуляции

Выполните в терминале:

```sh
godot --headless --path . --script res://tests/smoke_test.gd
```

Проверка симулирует 500 матчей и контролирует завершение при 13 победах, смену сторон, дополнительные раунды при 12:12, разницу в два раунда, целостность журнала, пороги T3/T2/T1, влияние тренировок и сохранение/загрузку карьеры.

## Первоначальный масштаб проекта

Одиночная карьера с постоянной симулируемой соревновательной средой. Игра не подключается к реальному FACEIT, серверам Counter-Strike или реальным базам профессиональных игроков. В первоначальной версии команды и игроки были вымышленными.

## Аналитика карьеры

Статистика включает 24 показателя карьеры, разбивку по картам, график ELO за 50 матчей и обновляемый архив 200 подробных матчей. Таблица результатов распределяет события раундов между десятью участниками лобби и пополняет их историю FACEIT. Рейтинг 1000 NPC поддерживает фильтры по уровню, поиск по нику и стране и восемь способов сортировки, включая ADR и рейтинг. Подробная личная статистика ведётся с этого обновления; старые результаты сохраняются. Для проверки: `godot --headless --path . --script res://tests/statistics_test.gd`.

## Карьера и трансферы

Раздел трансферов вводит путь T3 → T2 → T1, два ограниченных по времени приглашения от скаутов, просмотры на трёх картах, предложения контрактов, еженедельную зарплату с начислением по игровым дням, выкуп за счёт клуба, продление, восстановление из запаса и расторжение. Официальные и пробные карты используют симуляцию раундов с именными составами и не меняют ELO или статистику FACEIT. Для T3 нужны 1400 ELO, 55 навыка и 15 матчей FACEIT; для T2 — 1750 ELO, 70 навыка и 15 официальных карт T3; для T1 — 2100 ELO, 85 навыка и 20 официальных карт T2. Старые сохранения автоматически получают новое состояние карьеры. Контракты и история просмотров сохраняются. Проверка: `godot --headless --path . --script res://tests/pro_career_test.gd`.

## Интерфейс FACEIT

Поиск матча занимает 4–8 секунд и допускает отмену. На подтверждение даётся 15 секунд. После подтверждения начинается четырёхсекундная разминка, затем симулируется по раунду в секунду с паузами при смене сторон и начале дополнительных раундов. Таблицы результатов обеих команд по умолчанию сортируются по рейтингу; доступны выбор показателей и направление сортировки. Правила карьеры и ELO не меняются. ADR рассчитывается по доступным данным об уроне и раундах, рейтинг — по сохранённым оценкам; если в старых сохранениях данных нет, отображается прочерк до появления подходящих матчей. Новые фоновые матчи NPC используют полноценный движок событий раундов; прежняя история сохраняется. Проверка интерфейса ускоряет таймеры без изменения последовательности состояний.

## Главное меню и локальные сохранения

- Продолжение последней карьеры, создание или загрузка одного из трёх независимых слотов, удаление с подтверждением.
- Ник длиной 2–20 символов для каждой карьеры. Первоначальное единственное сохранение при наличии копируется в слот 1, исходник не меняется.
- Режим отображения, разрешение окна, VSync, ограничение FPS и общая громкость хранятся отдельно в `user://next_round_settings.cfg`.
- Возврат из карьеры в главное меню (запрещён во время матча или при ошибке сохранения).
- Проверка переноса, независимости слотов и навигации: `godot --headless --path . --script res://tests/menu_test.gd`.

## FACEIT 2.0

Автономная площадка включает уровни 1–10 и Elite при 3000 ELO, расширяющиеся диапазоны поиска, отмену, 15 секунд на подтверждение, группы из пяти человек (игрок и четыре друга), голосование десяти участников за карту и сервер, профили, дружбу, приглашения NPC и послематчевый чат, реванши тем же составом, рейтинги стран и сезоны по 182 игровых дня с ранжированием по приросту ELO. Новые карьеры получают распределение ELO NPC с преобладанием средних значений; существующие сохраняют рейтинги и историю. История сезонов начинается с инициализации новой системы. Все голосования и действия NPC симулируются локально.

## Визуальный стиль и профили игроков

- Постоянные оригинальные рисованные мужские портреты всех симулируемых соперников, оригинальные эмблемы команд и пять стилизованных изображений карт вместо официальных материалов или скриншотов.
- Нажмите на ник в рейтинге, таблице результатов, составе, профессиональной сцене или комнате матча, чтобы открыть профиль FACEIT с текущим ELO, мировой позицией, навыком и статистикой последних 20 матчей. Предпочтительную карту можно выбрать на её карточке; окончательный выбор остаётся за голосованием.
- Короткие неблокирующие переходы между страницами и ограниченный кэш текстур.

## Обновление интерфейса

Карьера и главное меню используют общую настольную палитру и тему элементов управления. Сохраняются визуальные ресурсы, карточки карт, профили и механики FACEIT 2.0. Добавлены почта карьеры, обзорный график ELO и прямой переход к общению и профилям. На этом этапе меню и карьера поддерживали английские и русские подписи, масштаб 90–110% и отключаемые переходы в отдельном файле `user://next_round_ui.cfg`. Русификация тогда была частичной: динамические отчёты и некоторые описания оставались английскими. Проверки настольного интерфейса рассчитаны на 720p, 900p, 1080p, 1440p и 2160p.

## Европейская соревновательная лига

Все участники используют единый европейский рейтинг и сервер Центральной Европы. Фильтры стран и регионов убраны, прежние рейтинги и история сохранены. Девять клубов участвуют в повторяющихся кубках T3 Challenger, T2 Masters и T1 Premier каждые 14 игровых дней. Три групповых матча BO1 определяют двух финалистов BO3. Очки, победы, титулы и призовые клубов сохраняются. Игроки основного состава участвуют в запланированных матчах через боевой движок; остальные серии симулируются. Участвующий игрок получает 15% клубных призовых. Турнирные результаты не меняют ELO FACEIT.

## Владение ролями

У всех участников рейтинга есть пять показателей владения ролями, предпочитаемая роль и опыт. До разминки FACEIT необходимо согласовать роли за T и позиции за CT; конфликты влияют на взаимодействие, владение ролью — на дуэли. Поддержка, капитан, снайпер, энтри и люркер имеют собственные эффекты. Тренироваться и менять предпочтение можно в разделе тренировок. В официальных матчах роли распределяются автоматически. Старые сохранения получают поля ролей без сброса прогресса.

## Календарь карьеры

Карьера начинается 5 января 2026 года в 08:00. Тренировка занимает 90 минут и 28 энергии (до трёх в день); FACEIT расходует 20 энергии и продвигает часы во время разминки, раундов и перерывов, доступна симуляция оставшейся части матча. Пробные и официальные карты занимают 60 минут; общий предел игрока — пять карт в день, доступные клубные встречи проходят в 18:00. Отдых занимает 60 минут и восстанавливает 18 энергии; сон переносит время к 08:00 и восстанавливает энергию. Скорости часов 1×/2×/4× или пауза; действия не перекрываются. Матчи NPC, зарплата и прогресс сезонов обрабатываются на границах дней. История календаря и часы хранятся отдельно для каждой карьеры. Проверка: `godot --headless --path . --script res://tests/calendar_test.gd`.


## Наблюдение за текущими матчами FACEIT

Часы карьеры управляют пятью лобби NPC с высоким ELO, собранными из игроков в сети, не занятых другим текущим матчем или группой пользователя. Каждый раунд использует существующий боевой движок и занимает три игровые минуты. Откройте текущие матчи в боковом меню или на FACEIT и выберите наблюдение. Счёт, K/D/A десяти игроков и журнал раундов обновляются с течением времени. Можно добавить друга или открыть профиль прямо из наблюдения. Итоги меняют только ELO и опыт NPC; незавершённые лобби восстанавливаются по сохранённому начальному состоянию генератора и числу раундов. На этом этапе время останавливалось при уходе со страницы наблюдения. Проверка: `godot --headless --path . --script res://tests/live_faceit_test.gd`.

## Прогресс карьеры

Семь этапов отслеживают максимальный достигнутый уровень, создание любительской команды и наследие. Скауты оценивают ELO, недавнюю форму, стабильность, владение ролью, потенциал, профессионализм, турнирный опыт и общий стаж. Одновременно могут действовать несколько приглашений на просмотр и прямых контрактных предложений. На каждое предложение предусмотрены три попытки переговоров; победы приносят контрактные бонусы. Игроки запаса могут попросить аренду на 28 дней с возвращением в родной клуб. Любительские команды собираются из четырёх друзей FACEIT и участвуют в кубке на выбывание с тремя победами через календарь. Любительские и профессиональные карты не меняют ELO FACEIT.

## Живой мир

Первоначальные 1000 NPC FACEIT образуют постоянную базу персонажей. Девять профессиональных клубов ссылаются на их идентификаторы. Ежедневная симуляция использует календарь карьеры: NPC тренируются, стареют, меняют форму, развивают отношения, создают любительские команды, получают предложения, подписывают контракты и переходят между организациями. Профессиональная статистика отделена от FACEIT. Раздел сцены показывает меняющиеся составы, новости и любительские команды; профили — статус карьеры. Старые сохранения сохраняют результаты FACEIT. NPC из текущих матчей наблюдения исключаются из фонового поиска. Проверка подсистемы: tests/living_world_test.gd.

## Динамическая форма и усталость

У каждого участника есть постоянная форма, накопленная усталость, уверенность и временная тенденция, отдельные от OVR и энергии календаря. Тренировка добавляет 12 усталости, матч обычно около 10, часовой перерыв снимает до 8, ночное восстановление — до 28. Боевой движок уменьшает двойной учёт ELO, ослабляет накопление преимущества от морали и учитывает временное состояние в силе дуэли. Соперники FACEIT и фоновые NPC тоже устают и восстанавливаются; могут пропускать матчи ради отдыха. Официальные и турнирные карты меняют личное состояние. Старые сохранения переносятся без сброса постоянных навыков. Незавершённые матчи наблюдения из старых версий могут воспроизводиться иначе после изменения баланса.

## Социальная глубина

Друзья помнят доверие, сыгранность и напряжение; разговоры и реакции на матчи меняют эти значения. Закрепляйте друзей, ищите по никам, изучайте темперамент и начинайте личный разговор из общения или профиля. NPC отвечают на приглашения в группу с учётом доступности и отношений. Каждое намерение диалога имеет 512 сочетаний, всего 6144 на каждый из двух языков. Прямые действия имеют часовой игровой перерыв; незапрошенные сообщения ограничены одним за шесть игровых часов, сохранённая лента — 160 записями. Сыгранность и напряжение влияют на взаимодействие в группе. Проверка: `godot --headless --path . --script res://tests/social_dialogue_test.gd`.

## Возраст и долгосрочное развитие

Новая карьера начинается в 16 лет (дата рождения 5 января 2010 года). Возраст игрока и NPC меняется с календарём. Максимальный OVR игрока — 99, доступность растёт с возрастом; стабильные сбалансированные тренировки ориентированы на пик в 22 года (1,4+ целевых занятия в день), 23 (1,0+), 24 (0,65+) или 25 (медленнее). Это прогноз, а не гарантированное начисление OVR: неактивные или чрезмерно узкие специалисты могут не достичь 99. Ролевые занятия также понемногу развивают характеристики. Механика постепенно снижается после 30 лет, ментальные навыки — медленнее; NPC имеют личные дни рождения, потенциал и возраст пика. Старые сохранения сохраняют характеристики и восстанавливают возраст по времени карьеры. Проверка: `godot --headless --path . --script res://tests/age_progression_test.gd`.

## Автономный клубный рынок

Девять клубов используют по шесть постоянных идентификаторов NPC FACEIT с исходными контрактами, одной назначенной ролью, без двойного членства и с составом до семи человек. Доход от спонсоров, расходы и зарплаты, доли призовых, бонусы, трансферные суммы и дефицит средств учитываются в общем журнале карьеры. Каждые семь дней клубы проверяют сроки контрактов, продлевают, отпускают и нанимают свободных агентов или выкупают более сильных игроков на нужную роль. Подписание игрока и переговоры требуют резерва зарплат на 14 дней. Конкуренция за роль сравнивает реальный навык и профессиональную форму NPC с навыком игрока, недавними официальными выступлениями и доверием тренера. Сила в турнире определяется фактическим составом. Клубный рынок и финансы открываются из профессиональной сцены или трансферов.

## Проверки выпуска

На этом этапе русский был языком новых настроек по умолчанию, английский оставался доступным. Общий шрифт с кириллицей использует Segoe UI в Windows и запасные варианты. Длительные проверки выпуска охватывают 10 000 матчей с фиксированными начальными состояниями в десяти пакетах, 3653 дня карьеры, ежегодные загрузки, восстановление трёх слотов и оба языка в проверке интерфейса. FPS и память на целевом ПК ещё требовали измерений.

## Основа симуляции

Модуль результатов матча централизует оружейную механику, частоту контактов ролей, силу решений, вероятности попаданий в голову и исходов дуэлей. Снимки входных данных изолируют текущие матчи от изменений карьеры. Неполные профили характеристик восстанавливаются с сохранением валидных значений. Третья версия модели может изменить воспроизведение старых детерминированных матчей наблюдения.

## Simulation balance (phase 1)

New careers seed 1,000 NPCs into exact initial Elo bands: 180 (400–799), 290 (800–1199), 250 (1200–1599), 150 (1600–1999), 85 (2000–2499), 35 (2500–2999), 10 (3000+). Named professionals draw from the appropriate higher bands; the four original friends retain their original ratings. Existing saves are not reseeded. Starting ability follows a shared Elo-to-skill baseline with individual variation. Background win probability uses ability relative to rating instead of counting Elo twice. NPC-only background and spectator matches conserve Elo, even at the 400 floor; player-involved matches retain nominal K=50 behavior with floor-aware settlement. The starting distribution is not an enforced quota and can evolve naturally.

Existing FACEIT and living-world CI tests check initial bands, floor settlement, save compatibility and daily conservation. For a longer diagnostic run, use `godot --headless --path . --script res://tests/simulation_balance_test.gd -- --days=730`. It reports actual rating bands, mean and median Elo, max, floor population and mean skill at monthly intervals; a 30-day run is the default. This is a world-only stress test, not a full player-career or club-economy simulation.

Professional club lineups retain their assigned roles through the match engine; free-agent selection and bench competition are independent of FACEIT role negotiation. Clubs with a deficit block new discretionary deals and show projected weekly operating balance.

## FACEIT accounts and smurfs

Career creation registers the main FACEIT nickname. Rename it before the first match, or create up to two alternate accounts in the FACEIT account manager. Switching preserves each account's Elo, history, social graph and season; character attributes, energy and professional career remain shared. Scouting uses primary-account results. NPCs have separate alternate account records linked to persistent people: initially up to 24 and a 15% weekly chance of a new registration (up to 40 total, two per person). Eligible ordinary searches have a 3.5% chance of one alternate account, without allowing two accounts of one NPC in the same lobby. Alternate accounts can also play background matches instead of their primary account. After meeting someone in a match, search for their main account or ask in private after adding them as a friend. One attempt per game day, uncertain results, and trust-dependent disclosure. All investigations and aliases are saved locally; no real platform is contacted.

## Simulation balance phase 2: six-month FACEIT seasons

Each season lasts 182 career days. At the boundary, the game archives the finished season before applying a mass Elo reset: ratings at or below 3000 remain unchanged and every rating above 3000 is reduced to exactly 3000 (2500→2500, 3001→3000, 4000→3000, 6000→3000). NPC main and alternate accounts, and all player accounts, reset once on the same global calendar; switching accounts or reloading cannot trigger another reset. Career history, peak Elo, attributes and contracts remain intact. Existing 90-day seasons migrate without an immediate rollback. Seasonal gains start from the post-reset rating. Background stress diagnostics account separately for season sinks and newly created accounts. Floor-aware settlement now also covers player-involved matches while keeping the nominal K=50 rule.

### Account investigations and moderation

After encountering a player, analyze match history or compare play style; friends can ask contacts or the player directly. Evidence is incremental, possible main accounts are unconfirmed until a verified link, and conversations use trust. One attempt per in-game day. Reports (smurfing, account buying, toxicity, cheating, griefing) are available after a recent match. NPCs report suspicious performances in played and background matches. Review after three days requires three independent identities on at least two days and a verified violation; even then only a 0.5% sanction roll. Suspensions last 3–7 game days and apply to the person's FACEIT accounts, not the professional career. No cheat/toxicity/griefing sanctions based solely on statistics; these categories need a verified event system. Cases, outcomes and cooldowns persist in saves.

Season boundaries are processed before new-day NPC matches. The calendar records the reset, and the long-run release test checks the rating ledger every 30 days, allowing only tracked account creation and seasonal deductions. The diagnostic balance test additionally reports role distribution/mastery, skill bands and club cash. Account-buyer generation now uses existing high-rating slots rather than inflating the initial histogram or changing an old save's Elo.

## Aim Hub
Independent 1v1 rating, rifle/pistol/AWP mechanics, eight-player weekly cups, calendar energy and save persistence.


## Startup diagnostics

The main menu footer displays the build ID (NR-2026.12.09-R4), Godot version, and a short hash of the career script. If the error line refers to a different source revision, close Godot and open a fresh checkout of main. The project keeps saves in user://, outside the source directory. On Windows, run `powershell -NoProfile -File tools/verify_startup.ps1` from the project directory (select the Godot executable when prompted). It imports the project and runs the isolated startup regression, writing test-output/startup-local.log. The test does not overwrite your real career slots. The independent Startup diagnostic GitHub workflow downloads the official engine directly and captures the import and startup logs.

## Annual awards

Awards use completed tracked official cups only. The Top 20 requires 12 maps across three cups; annual points combine tier-adjusted weighted map rating (T1 1.75, T2 1.35, T3 1), win rate, capped volume and capped title/MVP bonuses. Each event MVP uses map rating with a 25% extra weight for final maps and a small champion bonus, minimum two maps. NPC-only maps share one seeded lightweight performance board with club and NPC statistics; player maps use the actual match engine. Awards finalize at calendar-year rollover: player of the year, best eligible U21 player, team of the year. Hall of Fame induction is earned by sustained multi-year achievements. Historical rankings, MVPs and induction years persist per save; old untracked tournaments do not receive invented awards. Run `godot --headless --path . --script res://tests/annual_awards_test.gd`.

## Local 10,000-match regression

Run `powershell -NoProfile -File tools/verify_endurance.ps1` on Windows with Godot installed. The runner imports the project, executes targeted performance, role, form and event-ledger tests, then runs all ten 1,000-match shards. It exits on a failed assertion, script error or missing success marker. Results go to `test-output/endurance-local.log`. Shards cover five maps, five roles and four condition states; each validates scores, unique player IDs, kill/death and round totals. No real career slots are used.

## FACEIT season Top 20

Separate from annual professional awards. Every 182 days the season leaderboard freezes the 20 eligible accounts with the highest pre-reset Elo (ties: season gain, matches, stable account ID), at least ten games and no active ban. It includes NPC main and alternate accounts plus all personal accounts, with account-specific honors and own finishing positions. Old untracked seasons are not fabricated; an incomplete first tracked season is marked partial and awards no historical medals. Existing gain-based rewards are unchanged. Test: `godot --headless --path . --script res://tests/faceit_season_awards_test.gd`.

## Compact desktop interface

The shared UI now uses shorter navigation, compact cards, smaller margins and denser tables. The career overview places form/condition and Elo trend side by side. Interface settings support 70–120% scaling, with 90% as the default. Old scale preferences are reduced by ten percentage points on first migration; career save files and progression are unchanged.

## Dynamic Career

The Transfers page tracks motivation, career crises, breakthroughs and recoveries. Motivation influences human match power (−7 to +3) and training efficiency (65–115%). Pick one 14-day goal; recovery actions restore motivation twice per day, while comeback goals require strong competitive performances. Transfer requests resolve after three days, can be withdrawn, and approved requests reduce club-paid buyout by 35% and allow lower-tier scouting. Trial, bench, loan, release and signing events are recorded in the career inbox. The original contract ledger and save slots are preserved. Run `godot --headless --path . --script res://tests/dynamic_career_test.gd`.

## Friends workspace

Five exclusive views replace the overloaded social page: contacts, invitations, messages, communities and communication filters. Contacts have a bounded searchable list, availability and pinned filters, a selected contact with recent chat, contextual party/profile actions, More menu and compact message composer. Search and selection update locally. Personal season history moved to FACEIT Season Top 20. UI smoke coverage includes search, selection, tab isolation, and narrow Russian layout.

## Rare skills balance v2

NPCs have identity-specific ceilings for each attribute, role and map. Among 1000 NPC owners, 900 ordinary competitors have individual attributes capped below 90, 78 promising players below 94, 20 talents at most 97, and 2 prodigies can each reach 100 in one signature attribute only. Growth slows near individual ceilings; legacy inflated NPC stats are reduced on migration without changing Elo, identity, match records or the human player's earned attributes. The player retains the previously established 99 OVR age progression. The regression deliberately migrates 1000 artificially maxed NPCs to verify the rare-skill ceiling.

## Full-world match simulation and performance

New daily FACEIT matches and amateur NPC fixtures now run the same full match state machine as interactive games. Each map resolves real simulated rounds, purchases, duels, trades, objectives and overtime; NPC tournament maps also use the full engine with official lineups and sequential BO3 updates. Daily independent matches run through Godot's WorkerThreadPool with up to six workers and isolated combat snapshots. All persistent ratings, histories, relationships and moderation are committed in deterministic match order after joining the group. Compact result storage avoids keeping every historical event in memory or the save; previous synthetic pre-career histories are not rewritten. Match power calculations are cached per round and invalidated on utility or phase changes without altering the formula or RNG order. Run `godot --headless --path . --script res://tests/npc_match_batch_test.gd` for direct/serial/parallel ledger comparison and timing. The main thread still waits for the daily batch to complete; actual FPS and elapsed-time gains require a Godot runtime measurement.

The existing CI match-engine test also compares parallel and sequential results with uncached calculations; tournament tests check real round counts and engine markers. A separate benchmark test prints serial and parallel elapsed milliseconds and confirms persisted daily map counts. Actual match round counts now drive NPC professional fatigue.

## Five signature talents and nickname pack

Five fixed NPC owner identities represent fictional versions of donk, m0NESY, ZywOo, NiKo and ropz. Each has a different signature attribute at 100 and different strengths/weaknesses. Exactly 900 ordinary, 75 promising, 20 talented and five prodigy owners exist. The 1,000-name offline catalog combines public professional handles (HLTV Top 20 2024/2025, historical Top 20 and CS 1.6 legends) with authored old-school, melancholic, CIS and modern matchmaking names. No ordinary FACEIT account data is imported. Saved identities, Elo and historical records remain unchanged; current display names are migrated, with collision handling. All attributes and simulated events are fictional, not claims about real people.

## Simulated world before career day one

Fresh saves start after 20 complete FACEIT waves (2,000 maps for 1,000 primary NPC accounts) plus 10 real maps for each initially registered alternate account, with nine distinct NPC opponents per alternate. Ratings are seeded in the original distribution, then evolve through actual full-engine matches. Historical match counts, recent rows, career peak Elo, roles, condition and relationships are derived from those matches. Every pre-career map retains a compact shared scoreboard, seed and Elo ledger. The user starts at 650 Elo with no matches; no simulated time is deducted from the playable career. No fictitious 20–2500 lifetime match counters or fabricated buyer/alternate stats. A versioned compressed template cache accelerates new slots without sharing mutable state. Existing populated careers and their histories are preserved. Run `godot --headless --path . --script res://tests/world_prehistory_test.gd` to validate the entire initial ledger. The prehistory currently covers FACEIT, not past professional tournament seasons.

The validation workflow includes the complete prehistory ledger test. A new slot is not written if the initial simulation is incomplete; the compressed template is checked for expected match and history counts before reuse.

## FACEIT platform redesign

The local FACEIT portal has Play, Accounts, Avatar and Reports sections, with shortcuts to profiles, ladder, friends and history. Existing accounts remain signed in; sign out or select another account to use the local login picker. Optional per-account PINs are convenience locks only; never use real FACEIT credentials. Up to three existing isolated rating histories remain intact. Each account has a persistent avatar choice from 30 original deterministic SVG variants, while NPC/alias identities receive their own anime, mascot, emblem, pixel or cyber portraits. No external network or image download is required. Matchrooms display both five-player rosters, recent stats, average Elo, map/server and current score while retaining live round controls and scoreboards.

## Neon career interface

NEON1 introduces an original cyan/magenta cyberpunk shell, an adaptive multi-column career overview, separated goals/transfer requests/scouting cards, and existing-data social and LIVE previews. The original FACEIT matchmaking, player profile, ladder and AIM screens keep their existing page builders and styles; the shared navigation shell is the only intentional visual change there. No new gameplay or save format is required. The dashboard reads real tracked statistics, contacts and live lobbies; no simulated video, fictitious viewer counts or placeholder club offers are introduced.

The responsive shell reflows overview, career, social and LIVE at width boundaries without rebuilding a focused search field. Spectator detail uses the original map illustration and real simulated scores/rounds, not a fictional video stream. The overview skips replaying saved spectator matches during initial scene handover.

## NPC generations
Every 28 career days the world reviews veteran retirement. Amateur/free players become eligible at 28; contracted professionals at 33; probability grows with age, strong professionals stay longer, and age 45 is guaranteed eligible for retirement subject to the batch cap and active fixture protection. Up to 12 retirements per review. Each retiring person is archived with an immutable ID, historical stats, peak Elo, club and linked aliases. New 16–19-year-old NPCs start at 500–800 Elo, zero matches and the existing rare talent distribution (5 prodigies per 1000 sequential IDs). Retirees leave active ladders and matchmaking; clubs receive a replacement without human management, NPC mixes dissolve safely, and current live matches / active aim cups / legacy player amateur rosters are protected. New and removed Elo are tracked explicitly in endurance tests. The Pro Scene shows the latest career debuts and retirements. Old saves migrate without recycling identities.

## Real-world CS2 database (Valve VRS, 2026-01-05)

Source: https://github.com/ValveSoftware/counter-strike_regional_standings/blob/main/live/2026/standings_global_2026_01_05.md. 1,000 distinct public handles, 48 clubs, 240 core players. T1/T2/T3 are game divisions (16 each). Existing owners, historical Elo, contracts, club keys and match records are retained; existing clubs are mapped to real club display names and their evolved rosters remain intact, rather than resetting a career. New clubs are initialized with available source roster members and remaining free agents. Fresh careers start with source cores and the existing simulated reserve system. Cups rotate three entrants each edition. Simulated stats, finances, transfers and events are fictional.

## Dedicated FACEIT workspace

Click FACEIT in the career sidebar to switch the same running career into an isolated black/orange platform workspace. The career navigation and status bar are hidden, not destroyed. The platform has its own search, navigation, account picker, avatar settings, dashboard and profile pages. Back to Career returns to the career hub; leaving is disabled during an active match/activity. The matchroom places both five-player rosters around server/map details, with a party and live event column, and links to the existing live scoreboard. All visible statistics use saved match/season data. Mockup-only services (store, subscription, voice chat, real FACEIT login) are not simulated as fake functional buttons. Artwork uses existing procedural textures. UI smoke tests cover entering/leaving the workspace, profiles, accounts and live match layout.

## Mixed FACEIT population and professional attributes

Keep all 240 Valve VRS 2026-01-05 core roster members at their existing identities, plus selected competitive players, historical legends and publicly known streamers. The remaining majority are fictional matchmaking nicknames (ordinary, CIS, anime, old school, melancholic). Source for relative elite performance: https://www.hltv.org/players/top20/2025 (published January 2026; retrospective 2025). Game OVR, individual attributes and roles are estimates: use team rank and top-20 placement as anchors, curated role overrides where known, generated role estimates elsewhere. Five signature prodigies are unchanged; allocate 20 talents and 75 promising initial identities primarily to strong competitive players. Existing Elo, player IDs, contracts and match history are retained; NPC profiles and non-core names migrate once. The starting Elo bands reserve some high ratings for non-club competitors. All simulated conduct and career events are fictional.

The available 2025 Rating 3.0 against top-20 opponents (minimum 50 maps) is used as an additional baseline anchor for matching players, source https://pley.gg/cs2/who-is-the-best-player-of-2025-in-cs2/ (2025-12-16). Not a direct measurement of individual attributes.

New-save creation now displays a dedicated localized loading screen with stage, elapsed time, real completed/total match counts and simulated round counts. A coordinator Thread owns only the new career dictionary, reports progress under a Mutex, and leaves WorkerThreadPool match calculations intact. The UI polls progress on the main thread; the slot is written only after the worker joins and generation is validated. Existing saves use the shorter indeterminate career-loading screen. Startup regression captures `test-output/world-loading.png` and checks monotonic progress and successful handover.

The matchmaking and profile banners use decorative crops of the approved generated mockups, imported as lightweight WebP assets. These contain no fixed ratings, buttons, account names or stats; those remain live Godot controls. Other assets remain procedural.

## Original soundtrack

Ten original electronic instrumental loops (16 bars, 22–35 seconds each, stereo 22.05 kHz PCM16) are included under `assets/music/`. The permanent Soundtrack autoload plays them sequentially, shuffled or repeated, across all menu and career transitions. Both settings screens provide track selection, previous/next, play/pause, independent music volume and enable/disable. Music preferences live in `user://next_round_music.cfg`, separate from career files. No third-party recordings, network requests or runtime synthesis. The tracks were procedurally composed and rendered at build time for this project; they are not commercial artist recordings. Headless tests suppress autoplay.

## Безопасный запуск и диагностика

На Windows запустите `Start-Verified.cmd -Godot "C:\\path\\Godot_v4.8-stable_win64_console.exe"` (или задайте переменную `GODOT_EXE`). Для расширенной проверки добавьте `-Deep`. Скрипт проверяет импорт, компиляцию игровых скриптов, независимость SaveManager, восстановление трёх тестовых слотов и главное меню; если проверка не проходит, игру не запускает. Отчёты находятся в `test-output/`. Обычный F5 остаётся доступен, а при запуске карьеры действует встроенная проверка зависимостей.

В игре StartupHealth ведёт отдельный журнал `user://logs/startup-health.txt`; на Windows это `%APPDATA%\\Godot\\app_userdata\\NEXT ROUND\\logs\\startup-health.txt`. При повреждении основного файла SaveManager пытается восстановить проверенную `.tmp` или `.bak` и сохраняет исходник в `.corrupt.*`, а копию источника в `.recovered.*`. Если валидной копии нет, слот не перезаписывается автоматически. Ошибки исходного кода требуют исправления разработчиком; система не пытается переписывать GDScript на машине игрока.

## Weapon-specific headshot balance

Headshot probability is conditional on the actual weapon used to make a kill. AWP kills use a low 1–8% probability, pistols/rifles/SMGs use separate attribute-based curves. A sniper may replace a saved rifle with a fully paid AWP at 5600 cash on a buy round. Legacy aggregate-only fallback statistics use an estimated role weapon mix; existing recorded matches are not rewritten. New simulated maps use the revised model. Replay of a saved unfinished match across engine revisions can differ. The performance test covers weapon curves, legacy role mix and saved-rifle upgrades.

### Global career clock
A persistent toolbar below both career and FACEIT headers offers start/pause, 1×/2×/4×/8×, and next morning. Base speed is five game minutes per real second; browsing pages does not change the rate or pause state. Live spectator ticks are round-sized. The calendar still processes scheduled fixtures, and the same controls are mirrored in Calendar and LIVE. Automatic free time stops at 23:00; next morning uses the existing sleep action. Free-running time is blocked while a match or timed activity owns the calendar and saved on pause or every accumulated hour.

## Theme ownership (NEON4)

FACEIT matchmaking/accounts and AIM HUB are the only exceptions to the neon career design. All other destinations, including profiles, ladder, statistics, friends, LIVE, tournaments and season rankings, use NEON regardless of where navigation started. The FACEIT workspace is derived from the current destination, not remembered across pages. Signed-out players see a neon sign-in prompt in Friends; the original FACEIT account gate is unchanged. The UI smoke test checks actual theme resources and both chrome visibility states on every page, in both languages and five resolutions.

## Fatigue and real recovery

Energy and fatigue are separate. At 60 fatigue all player competitive/training activities are blocked; three consecutive 5v5 maps require a completed 60-minute break, even if energy remains. The existing five-map daily cap remains. Human match fatigue starts at 12 and increases with actual round count, with overtime adding more. A break restores 18 energy and removes 8 fatigue; sleep restores energy and fatigue proportionally to actual night minutes (eight hours: 100 energy, 48 fatigue; six hours required to clear the consecutive-map counter). Midnight alone never recovers the player. Tournament reservation includes fatigue and consecutive-map limits. The queue and calendar display fatigue, recovery actions and break counts. Run `godot --headless --path . --script res://tests/fatigue_limits_test.gd`.

## Russian-speaking streamer expansion

Adds 30 dedicated NPCs on top of the original 1,000 (1,030 total), using public FACEIT Elo snapshots where found. Some are older snapshots and four are unverified game estimates, marked ESTIMATE; sources and available K/D, HS and ADR are stored separately from simulated results. No historical matches are fabricated. Fresh worlds simulate 2,060 main prehistory maps plus alias maps. Existing saves preserve all previous IDs, rosters and stats and add the extra slots without regenerating history. The five original prodigies remain unchanged; new streamers are ordinary/promising only. Public figures' simulated roles, attributes and events are fictional. Dedicated initial identities use npc_900000 through npc_900029, separate from normal generation IDs.

### Career planner
The general Calendar (not the FACEIT page) now has per-date overrides and recurring weekday schedules. Set up to 3 training focuses and 5 solo FACEIT matches per day, with automatic map selection or a chosen map. Simulate 1–3650 days, starting with the remaining part of today, ending at the target morning. The runner executes real match engine results and shared training settlement, observes the calendar's time, energy and fixture limits, rests when necessary, and yields between activities. It saves at each new day and when stopped/completed. No automatic transfer or contract acceptance. Summaries report actual changes in Elo, OVR, training, matches, wins and official maps.

AIM HUB now opens as an isolated in-game website with its own dark/orange shell, browser bar, four interactive tabs, concept-art arena thumbnails, real matchmaking, a seven-match cup bracket, recent duel details and a top-15 ladder with the user's position. The original career and FACEIT shells are restored on exit. AIM activity stays within the portal. Unrecorded statistics are shown as unavailable. UI regression captures four AIM screenshots at 1920×1080 and checks horizontal layout at 1280×720 and 1920×1080.

## Training & development v2

Human skill development uses a persisted daily learning ledger: focused drills 1.0, role drills 0.9, FACEIT 0.8, amateur/trial 0.85, club 0.95, official cup 1.0 and aim duel 0.18 raw XP. At most 2.8 raw XP per day; after 1.6, experience is reduced to 65%. Fatigue and motivation influence training gains, results and round counts mildly influence match practice, and even losses teach skills. Matches improve all ten attributes with a role-specific emphasis; club maps give more tactical breadth. Individual attributes grow more slowly near mastery, age ceiling rises quickly early and slows later; sustained learning predicts a peak age 22–26. No automatic skill from aging or permanent OVR penalty from fatigue. The training hub previews actual session gains and tracks source XP, recent development and recovery. Existing attribute values and training units survive migration; NPC talent caps and growth are unchanged. Test: `godot --headless --path . --script res://tests/training_progression_test.gd` and `tests/age_progression_test.gd`.

## Unified FACEIT Elo calibration v2

All 1,030 NPC initial profiles share one monotonic skill-to-Elo curve (32→650, 59→2000, 76→3000, 94→4200). Preferred-role mastery contributes up to three skill points and a stable ±90 Elo variation prevents identical ratings. Public streamer seed Elo is a secondary anchor, at most ±350 Elo; actual simulated attributes remain the primary anchor. Four starter friends retain their original initial ratings. Fresh accounts play actual prehistory maps after calibration. Existing main NPC ratings get one administrative correction only outside a 450-point tolerance, capped at 900 points per identity; archived results and human accounts are unchanged. Existing season baselines are shifted by the same correction; live-room participants are deferred. After the first season reset correction targets do not exceed 3000. Existing alternate accounts and intentional fictional account-buyer exceptions retain their ratings. Display Elo is not a direct combat power bonus: skills, role, form, equipment and team factors determine play; match-based Elo rewards remain ±25 for balanced games, with zero-sum settlement at the rating floor. No continuous hidden Elo correction during gameplay.

## Global player respect
Respect is a 0–100 public authority score derived from FACEIT Elo/top-10 milestones, seasonal honors, professional experience, real tournament titles/MVPs, annual awards, hall of fame, conduct and identity-bound fictional starting legacy. It affects scout assessment, offer cadence, trials, role competition, NPC recruitment, friend/party decisions and FACEIT role/position negotiation. Skill, party eligibility, budget and moderation remain independent constraints. Alternate accounts do not reveal hidden professional identity. Run `godot --headless --path . --script res://tests/player_respect_test.gd`.

## Verified startup and optional asset recovery (RECOVERY-HF2)

Use `Start-Verified.cmd` on Windows instead of opening the project directly. Choose the installed Godot executable if not found automatically. The launcher waits for import completion, compiles all scripts in independent processes twice, checks optional AIM artwork, three-slot save recovery and main menu. On failure it preserves the project's generated `.godot` cache in a timestamped `test-output/startup-*` report folder (close other Godot instances first) and repeats the whole preflight once. It never removes career files or source assets. Launch occurs only after success. `Start-Verified.cmd -Deep` also validates actual menu-to-career transitions in isolated test slots. AIM images are loaded at runtime from raw WebP or imported textures, falling back to generated map art if missing. This does not automatically rewrite invalid GDScript or fix arbitrary gameplay bugs; persistent defects remain logged and block the verified launcher.

The normal verified launch also opens a minimal existing career and exercises all four AIM tabs, avoiding the expensive prehistory generation. The full new-career test remains opt-in via `-Deep`. Compilation rejects new compile-time image or audio preloads in production scripts.

NPC fatigue now has independent deterministic overnight recovery (6–9 hours, 36–54 points), once per simulated day, including players who cannot enter FACEIT. Short NPC training adds seven fatigue points and is skipped for occupied players. Existing saves receive a one-time recovery for accumulated severe exhaustion; player-controlled sleep is unchanged. Profile freshness is explicitly 100 minus fatigue.

## NPC activity and LIVE scheduling

NPCs use person-level daily/weekly FACEIT limits based on club tier, streamer/grinder/talent/casual/veteran category. Live, background and player match settlements debit the same ledger, including aliases. LIVE uses varied Elo bands, a 15-minute spawn interval, up to two starts per interval, time-of-day capacity (0–8) and 15–90 minute post-match cooldowns. Club cup days are reserved conservatively. Opening LIVE does not create games. Background maps remain a daily batch with shared quota, not an hourly spectator feed; no historical counts are fabricated during migration.

## Smooth clock and full-round background simulation

Idle clock uses a three-minute simulation quantum on every page, retaining time-speed settings and round engine. Hourly autosaves own a deep snapshot and serialize/validate/commit it on one low-priority thread; explicit saves, reads and slot changes join the writer to prevent stale overwrites. UI refresh is deferred to a separate frame (LIVE refresh at most four times per second). During normal timed activities and sleep, long live advancement yields after a small main-thread budget and daily match workers are polled instead of blocking the frame; settlement is ordered and yields between complete maps. Scheduled cups and planner calendar transitions retain synchronous paths. No round, economy, tactic or duel formula is simplified. LIVE counts completed NPC maps for the current simulated day, starting with this update; earlier live counts are unavailable. Save normalization preserves up to eight active and twenty recent live matches. The new regression compares every event in 12 fixed-seed serial/cooperative matches and verifies snapshot isolation and save ordering. Actual FPS needs an engine run on the target machine.

## NPC daily life and tournament availability
The shared activity calendar distinguishes contracted T1/T2/T3 players, semi-pro mixes, streamers, grinders, students, casuals, talents and veterans, preserving personal morning/day/night schedules. Real tournament entrants are unavailable for all four event days, including group off-days. Future and archived competitions use the same entrant rotation. Background and live FACEIT, normal AIM duels, party invites and friend/profile status use the shared calendar. Preparation starts at 21:00 the evening before. Training frequency varies by category; official competition takes priority. Existing completed results remain intact. Secret alternative accounts display generic busy status. Work and school are schedule abstractions, not separately simulated employers or educational careers.

Friend presence is resolved by one model for the FACEIT homepage, friend workspace, incoming invitations, profiles, party admission and rematch checks. It distinguishes live matches, tournament commitments, daily and weekly quotas, work/school, breaks and recovery, preserving hidden account identities. UI refreshes are scheduled on actual presence changes instead of waiting for the next hour; invite acceptance rechecks the authoritative status.

## Individual NPC routine variation

Daily queue windows have stable per-person minute offsets and deterministic daily variation. Professional players sometimes have a late-night or flexible day; ordinary workers can take a rare fictional weekday leave, and non-pro players can have occasional weekend marathons with an 8–10 map daily allowance. Weekly limits, club commitments, fatigue and actual elapsed rest remain enforced. The authoritative activity model replaces the second random online filter for live and human matchmaking. Profiles show their current fictional day type and queue window (not exposed via alternate accounts). Short recovery is credited once from elapsed time, not UI refreshes. The optimized daily background batch remains separate and normally plays at most one map per owner.

Exceptional late-night and marathon days are reserved for timed queues rather than consumed by the midnight background batch. The live scheduler occasionally prioritizes eager players in their normal Elo bands, always includes its selected anchor, and the online counter uses the same eligibility model. High-activity days are rare allowances, not guaranteed match totals.

## Direct NPC messaging
Free text (up to 300 characters), account-local conversation history, direct replies even while NPCs are busy, nonfriend conversations from profiles and quick messages. A deterministic offline intent parser recognizes greetings, queue requests, tournaments, training, praise, apologies, insults and team topics; unsupported text asks for clarification. Fictional dialogue is not a real quote or personality diagnosis. Curated game personas are inspired by public interviews: deko https://www.hltv.org/news/40976/deko-after-i-finished-my-career-i-got-invited-to-two-tier-one-teams ; s1mple https://www.hltv.org/news/28907/s1mple-my-aim-is-for-my-team-to-be-number-one-the-rest-is-irrelevant ; donk https://www.hltv.org/news/43363/donk-i-became-more-mature-and-now-im-thinking-about-winning-the-game-as-a-team-not-as-a-star-player ; m0NESY https://www.hltv.org/news/38608/m0nesy-i-dont-want-to-wait-for-my-teammates-to-die-i-want-to-make-a-difference ; ZywOo https://www.hltv.org/news/32656/zywoo-downplays-rivalry-with-s1mple-i-just-play-my-game-i-dont-care-about-others ; karrigan https://www.hltv.org/news/44529/karrigan-interview-leaving-faze-joining-falcons-and-first-impressions ; StRoGo https://www.cybersport.ru/tags/cs2/strogo-rasplakalsya-na-strime-posle-ukhoda-ct0m-i-deko-iz-ww-team . Other characters use stable fictional archetypes, including streamer-specific design presets. Repeated messages do not farm trust. Real party admission remains subject to existing availability and consent rules.

Expanded interview-inspired fictional styles: Jame https://www.hltv.org/news/30882/jame-i-can-be-a-captain-or-just-a-player-but-i-feel-more-comfortable-handling-the-game ; NiKo https://www.hltv.org/news/35716/niko-this-is-the-first-time-my-team-is-very-open-to-problems ; sh1ro https://www.hltv.org/news/42807/spirit-documentary-kyousuke-sale-double-change-and-donk-turning-down-vitality ; ropz https://www.hltv.org/news/29004/ropz-practice-quality-hasnt-been-great-so-it-feels-good-to-win-this-tournament-and-get-our-confidence-back ; YEKINDAR https://www.hltv.org/news/35579/yekindar-on-liquid-role-i-build-the-game-i-dont-always-make-calls-in-game-though . Each direct thread retains up to 60 messages independently of the global feed, with scrollable history. All archetype values and lines are authored game design, not verified real-world private behavior.

## Public player birth dates

The career epoch is January 5, 2026. A stable-ID birthday registry contains 394 public or explicitly approximate dates, and 2 unverified identities. Existing active players and archived retirees receive a one-time migration without resetting Elo, match history, attributes, or retirement decisions. The shared calendar computes age by Gregorian birthdays. Fictional newcomers keep generated ages. See `data/real_player_birthdays_sources.json` for per-identity provenance and uncertainties.

## Contextual dialogue situations
36 authored bilingual topics × 21 actual presence states × 8 communication archetypes = 6048 supported base situation combinations, before relationship, trust, respect, named-character overrides and wording variation. This is a compositional offline dialogue engine, not 6048 manually written independent scripts. Every writable conversation shows three distinct context-aware suggestions, seeded by the contact, day, status and last exchange; they use recent topics, relationship and respect, and avoid offering immediate queueing when busy. Free text remains available. The existing dialogue test exhaustively traverses the matrix and verifies prompt recognition and suggestions in both languages; the UI smoke test checks exactly three buttons.

Chat invitations now mutate the real party only after shared validation and the existing deterministic consent roll. A cold contact may accept a temporary guest invitation for 180 game minutes, at the existing cold-contact interest probability; Elo, relationship, duplicate owner, capacity, tournament and cooldown restrictions remain mandatory. No friendship is awarded automatically. The response records the actual result, and questions/negated or future invitations do not join a party.

Dialogue answer expansion: 36 topics now each have six authored bilingual answers, with two continuation variants per answer (12 variants per base combination). This yields 72,576 composed neutral-context answers per language, versus the previous maximum of 12,096 ordinary wording combinations; emotional overrides and actual action replies are separate. The regression traverses the full 72,576 matrix and checks uniqueness in Russian and English. Explicit friend requests create the existing asynchronous application; chat never grants friendship immediately. No AI or network is required.

Public inbox attention now gates both reply and chat actions. Unacquainted players below 1200 Elo and 15 respect cannot get replies from professional players or stars with 65+ respect, even online. Other strangers are evaluated once per game day using public respect, Elo, familiarity, temperament and tension. Accepted friends retain normal availability checks; hidden aliases do not reveal professional identity. Unread messages do not improve trust or generate actions, and are not automatically replied to later. The UI shows read/unread and the isolated real-career boot test exercises chat text submission.

## FACEIT friend requests and followers
Friends has separate incoming/outgoing tabs, distinct party invites, retained resolution history and cancellation. Unread requests expire after 14 days; real inbox attention and NPC activity gate processing. Five sends per day and twenty open outgoing requests. The public account follower graph earns unique real participant subscriptions for strong settled FACEIT results (rating >=1.30, >=12 rounds) only for EU top-300 accounts. Background and live NPC matches also generate followers; manual follow/unfollow is available on profiles. Respect gains up to eight points logarithmically; original FACEIT achievement cap remains 42, plus follower bonus. No starting followers are fabricated; no auto-subscription for the human or hidden account transfer.

## Compact match and career navigation
Matchroom score, tabs and live controls are pinned outside page scrolling. The scoreboard is the default, with separate teams, rounds, advanced statistics and post-match tabs; all match nodes stay live while hidden. Role confirmation stays pinned. Queue controls lead the FACEIT dashboard; training and calendar use dedicated sections, the live feed uses a responsive grid, and the friend composer precedes history. AIM no longer forces an oversized outer minimum height. Long data lists retain scrolling.

The FACEIT dashboard has Play, Statistics and Friends sections; profile and social navigation remain pinned while long tables scroll. The fast career geometry regression renders a real simulated round and checks all ten player rows at 1920×1080 and 1280×720. Calendar week selection opens the plan editor; automatic redraws do not intentionally reset the current scroll position.
