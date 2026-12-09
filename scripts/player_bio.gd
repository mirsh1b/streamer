extends RefCounted

const Lore = preload("res://scripts/player_lore_catalog.gd")
const VERIFIED = {
  "npc_0030": {
    "name": "donk",
    "ru": "Данил Крышковец вырос из академии Spirit в звезду основного состава. В 2024 году выиграл Shanghai Major и его MVP, стал первым в рейтинге HLTV, а в 2025-м занял второе место.",
    "en": "Danil Kryshkovets progressed from Spirit Academy to the main roster. In 2024 he won the Shanghai Major and its MVP, finished first in HLTV's ranking, then placed second in 2025.",
    "source": "https://www.hltv.org/news/43609/top-20-players-of-2025-donk-2"
  },
  "npc_0031": {
    "name": "m0NESY",
    "ru": "Илья Осипов закрепился среди сильнейших снайперов мира в G2. В 2024 году получил три награды MVP и стал вторым в рейтинге HLTV; в 2025-м занял четвёртое место.",
    "en": "Ilya Osipov established himself among elite AWPers with G2. He earned three MVP medals and placed second in HLTV's 2024 ranking, then fourth in 2025.",
    "source": "https://www.hltv.org/news/43585/top-20-players-of-2025-m0nesy-4"
  },
  "npc_0035": {
    "name": "ZywOo",
    "ru": "Матьё Эрбо — французский снайпер Vitality, выступающий на высшем уровне с 2019 года. В 2019, 2020, 2023 и 2025 годах становился первым в рейтинге HLTV.",
    "en": "Mathieu Herbaut is a French Vitality AWPer who has played at the elite level since 2019. He topped HLTV's annual ranking in 2019, 2020, 2023 and 2025.",
    "source": "https://www.hltv.org/news/43610/top-20-players-of-2025-zywoo-1"
  },
  "npc_0039": {
    "name": "NiKo",
    "ru": "Никола Ковач — боснийский рифлер, выигравший IEM Cologne 2023 вместе с G2. Получил MVP турнира, а год завершил вторым в рейтинге HLTV.",
    "en": "Nikola Kovač is a Bosnian rifler who won IEM Cologne 2023 with G2. He received the event MVP and finished the year second in HLTV's ranking.",
    "source": "https://www.hltv.org/news/37952/top-20-players-of-2023-niko-2"
  },
  "npc_0043": {
    "name": "s1mple",
    "ru": "Александр Костылев — украинский профессиональный игрок в Counter-Strike. Возглавлял рейтинг HLTV в 2018, 2021 и 2022 годах.",
    "en": "Oleksandr Kostyliev is a Ukrainian professional Counter-Strike player. He topped HLTV's ranking in 2018, 2021 and 2022.",
    "source": "https://www.hltv.org/players/top20"
  },
  "npc_0017": {
    "name": "sh1ro",
    "ru": "Дмитрий Соколов — профессиональный игрок в Counter-Strike. В итоговом рейтинге HLTV за 2025 год занял 5-е место.",
    "en": "Dmitry Sokolov is a professional Counter-Strike player. He placed 5th in the 2025 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0032": {
    "name": "flameZ",
    "ru": "Шахар Шушан — профессиональный игрок в Counter-Strike. В итоговом рейтинге HLTV за 2025 год занял 7-е место.",
    "en": "Shahar Shushan is a professional Counter-Strike player. He placed 7th in the 2025 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0040": {
    "name": "ropz",
    "ru": "Робин Коол прошёл путь от FACEIT Pro League до мировой профессиональной сцены. В 2025 году эстонский рифлер перешёл из FaZe в Vitality и повторил свой результат 2023 года — третье место в рейтинге HLTV.",
    "en": "Robin Kool progressed from FACEIT Pro League to elite Counter-Strike. In 2025 the Estonian rifler moved from FaZe to Vitality and matched his 2023 achievement of third place in HLTV's ranking.",
    "source": "https://www.hltv.org/news/43608/top-20-players-of-2025-ropz-3"
  },
  "npc_0018": {
    "name": "molodoy",
    "ru": "Данил Голубенко начинал в казахстанских ALLINNERS, затем выступал за DMS и AMKAL. Весной 2025 года перешёл в FURIA, выиграл четыре турнира, получил два MVP и стал шестым игроком года по HLTV.",
    "en": "Danil Golubenko began with Kazakhstan's ALLINNERS before joining DMS and AMKAL. In spring 2025 he moved to FURIA, won four events, claimed two MVPs and placed sixth in HLTV's ranking.",
    "source": "https://www.hltv.org/news/43576/top-20-players-of-2025-molodoy-6"
  },
  "npc_0033": {
    "name": "frozen",
    "ru": "Давид Чернянский — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 8-е место.",
    "en": "David Čerňanský is a professional Counter-Strike player. He placed 8th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0025": {
    "name": "KSCERATO",
    "ru": "Кайке Серато — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 9-е место.",
    "en": "Kaike Cerato is a professional Counter-Strike player. He placed 9th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0034": {
    "name": "Spinx",
    "ru": "Лотан Гилади — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 10-е место.",
    "en": "Lotan Giladi is a professional Counter-Strike player. He placed 10th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0038": {
    "name": "Twistzz",
    "ru": "Рассел Ван Далкен — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 11-е место.",
    "en": "Russel Van Dulken is a professional Counter-Strike player. He placed 11th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0028": {
    "name": "mezii",
    "ru": "Уильям Мерриман — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 12-е место.",
    "en": "William Merriman is a professional Counter-Strike player. He placed 12th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0297": {
    "name": "Senzu",
    "ru": "Азбаяр Мунхболд перешёл из NKT в The MongolZ в 2023 году. С молодым монгольским составом дошёл до финала Austin Major 2025 и стал 13-м игроком года по HLTV.",
    "en": "Azbayar Munkhbold moved from NKT to The MongolZ in 2023. He reached the Austin Major 2025 final and finished thirteenth in HLTV's annual ranking.",
    "source": "https://www.hltv.org/news/43528/top-20-players-of-2025-senzu-13"
  },
  "npc_0024": {
    "name": "XANTARES",
    "ru": "Исмаилджан Дёрткардеш — турецкий рифлер, выступавший за Eternal Fire. В 2024 году сыграл в финале CCT Global Finals против Liquid; в 2025-м занял 14-е место в рейтинге HLTV.",
    "en": "Ismailcan Dörtkardeş is a Turkish rifler who represented Eternal Fire in the 2024 CCT Global Finals decider against Liquid. He placed fourteenth in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/matches/2372096/liquid-vs-eternal-fire-cct-global-finals-2024"
  },
  "npc_0026": {
    "name": "YEKINDAR",
    "ru": "Марекс Галинскис — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 15-е место.",
    "en": "Mareks Gaļinskis is a professional Counter-Strike player. He placed 15th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0027": {
    "name": "xertioN",
    "ru": "Дориан Берман — израильский рифлер MOUZ. В 2024 году помог команде выиграть ESL Pro League Season 19; в 2025-м занял 16-е место в рейтинге HLTV.",
    "en": "Dorian Berman is an Israeli MOUZ rifler. He helped win ESL Pro League Season 19 in 2024 and finished sixteenth in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/news/38969/mouz-smother-vitality-to-win-esl-pro-league-s19"
  },
  "npc_0044": {
    "name": "torzsi",
    "ru": "Адам Торжаш — венгерский снайпер MOUZ. Вместе с командой выиграл ESL Pro League Season 19 в 2024 году; в 2025-м занял 17-е место в рейтинге HLTV.",
    "en": "Ádám Torzsás is a Hungarian AWPer who won ESL Pro League Season 19 with MOUZ in 2024 and placed seventeenth in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/news/38969/mouz-smother-vitality-to-win-esl-pro-league-s19"
  },
  "npc_0021": {
    "name": "iM",
    "ru": "Михай Иван — румынский рифлер, который вместе с NAVI выиграл PGL Major Copenhagen 2024. Эта победа сделала его первым представителем Румынии, ставшим чемпионом Major.",
    "en": "Mihai Ivan is a Romanian rifler who won PGL Major Copenhagen 2024 with NAVI. He became the first Romanian to win a Major.",
    "source": "https://navi.gg/en/publications/navi-player-statistics-pgl-major-copenhagen"
  },
  "npc_0019": {
    "name": "b1t",
    "ru": "Валерий Ваховский — украинский рифлер NAVI. Выиграл Major в 2021 и 2024 годах, став двукратным чемпионом и получив чемпионские стикеры на обоих турнирах.",
    "en": "Valeriy Vakhovskiy is a Ukrainian NAVI rifler. He won Majors in 2021 and 2024, receiving champion stickers for both victories.",
    "source": "https://navi.gg/en/publications/navi-player-statistics-pgl-major-copenhagen"
  },
  "npc_0007": {
    "name": "Jame",
    "ru": "Джами Али — снайпер и капитан Outsiders на IEM Rio Major 2022. Привёл команду к победе и получил MVP с рейтингом 1.30 на основной стадии турнира.",
    "en": "Dzhami Ali captained Outsiders as their AWPer at IEM Rio Major 2022. He led the team to victory and won the MVP with a 1.30 rating in the main stage.",
    "source": "https://www.hltv.org/news/35071/jame-claims-iem-rio-major-mvp-award"
  },
  "npc_0015": {
    "name": "Aleksib",
    "ru": "Алекси Виролайнен — финский капитан, ранее выступавший за ENCE. В 2024 году привёл NAVI к победе на первом Major по CS2 и стал первым финским чемпионом Major.",
    "en": "Aleksi Virolainen is a Finnish in-game leader formerly of ENCE. In 2024 he led NAVI to the first CS2 Major title, becoming Finland's first Major champion.",
    "source": "https://navi.gg/en/publications/navi-player-statistics-pgl-major-copenhagen"
  },
  "npc_0041": {
    "name": "device",
    "ru": "Николай Ридтц — датский снайпер, ставший четырёхкратным чемпионом Major в составе Astralis. Его достижения отмечены в профиле HLTV.",
    "en": "Nicolai Reedtz is a Danish AWPer who won four Majors with Astralis. His achievements are documented on HLTV.",
    "source": "https://www.hltv.org/player/7592/device"
  },
  "npc_0023": {
    "name": "broky",
    "ru": "Хелвийс Саукантс — профессиональный игрок в Counter-Strike. Занял 8-е место в рейтинге HLTV за 2024 год.",
    "en": "Helvijs Saukants is a professional Counter-Strike player. He placed 8th in the 2024 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2024"
  },
  "npc_0020": {
    "name": "w0nderful",
    "ru": "Игорь Жданов — украинский снайпер NAVI. На PGL Major Copenhagen 2024 помог команде выиграть первый Major по CS2 и закончил турнир с рейтингом 1.11.",
    "en": "Ihor Zhdanov is a Ukrainian NAVI AWPer. He helped the team win the first CS2 Major in Copenhagen in 2024, finishing with a 1.11 rating.",
    "source": "https://navi.gg/en/publications/navi-player-statistics-pgl-major-copenhagen"
  },
  "npc_0029": {
    "name": "malbsMd",
    "ru": "Марио Самайоа — профессиональный игрок в Counter-Strike. Занял 12-е место в рейтинге HLTV за 2024 год.",
    "en": "Mario Samayoa is a professional Counter-Strike player. He placed 12th in the 2024 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2024"
  },
  "npc_0022": {
    "name": "Jimpphat",
    "ru": "Йими Сало — финский рифлер, выступавший за молодой состав MOUZ. В 2024 году выиграл ESL Pro League Season 19 и занял 17-е место в годовом рейтинге HLTV.",
    "en": "Jimi Salo is a Finnish rifler who played in MOUZ's young roster. He won ESL Pro League Season 19 in 2024 and finished seventeenth in HLTV's annual ranking.",
    "source": "https://www.hltv.org/news/38969/mouz-smother-vitality-to-win-esl-pro-league-s19"
  },
  "npc_0042": {
    "name": "EliGE",
    "ru": "Джонатан Яблоновски — американский рифлер, ставший одним из лидеров Team Liquid. В 2019 году выиграл Intel Grand Slam Season 2, а в 2024-м занял 19-е место в годовом топ-20 HLTV.",
    "en": "Jonathan Jablonowski is an American rifler who became a leading player for Team Liquid. He won Intel Grand Slam Season 2 in 2019 and finished nineteenth in HLTV's 2024 ranking.",
    "source": "https://www.hltv.org/news/33046/nitr0-makes-csgo-return-with-liquid"
  },
  "npc_0037": {
    "name": "Magisk",
    "ru": "Эмиль Рейф — датский профессиональный игрок в Counter-Strike. Выступал за Astralis и Team Vitality.",
    "en": "Emil Reif is a Danish professional Counter-Strike player. He has represented Astralis and Team Vitality.",
    "source": "https://commons.wikimedia.org/wiki/Category:Magisk_(gamer)"
  },
  "npc_0011": {
    "name": "neo",
    "ru": "Филип Кубский — польский ветеран Counter-Strike. В составе Virtus.pro выиграл EMS One Katowice 2014, а в 2020 году вместе с TaZ создал команду HONORIS.",
    "en": "Filip Kubski is a Polish Counter-Strike veteran. He won EMS One Katowice 2014 with Virtus.pro and co-founded HONORIS with TaZ in 2020.",
    "source": "https://www.hltv.org/news/29658/neo-taz-reunite-in-honoris"
  },
  "npc_0036": {
    "name": "apEX",
    "ru": "Дан Мадесклер — французский игрок и капитан команды. К концу 2025 года выиграл четыре Major: в Клуж-Напоке, Париже, Остине и Будапеште.",
    "en": "Dan Madesclaire is a French player and in-game leader. By the end of 2025 he had won four Majors: Cluj-Napoca, Paris, Austin and Budapest.",
    "source": "https://www.hltv.org/news/43476/after-winning-his-fourth-major-apex-sets-new-targets"
  },
  "npc_0342": {
    "name": "rain",
    "ru": "Ховард Нюгор — норвежский игрок в Counter-Strike. Выиграл PGL Major Antwerp 2022 с FaZe и получил награду MVP турнира.",
    "en": "Håvard Nygaard is a Norwegian Counter-Strike player. He won PGL Major Antwerp 2022 with FaZe and earned its MVP award.",
    "source": "https://www.hltv.org/news/33884/rain-claims-pgl-major-antwerp-mvp-award"
  },
  "npc_0012": {
    "name": "TaZ",
    "ru": "Виктор Войтас — польский ветеран Counter-Strike. В 2014 году выиграл Major в Катовице вместе с Virtus.pro.",
    "en": "Wiktor Wojtas is a Polish Counter-Strike veteran. In 2014 he won the Katowice Major with Virtus.pro.",
    "source": "https://www.hltv.org/news/35890/taz-announces-retirement-from-competitive-counter-strike"
  },
  "npc_0331": {
    "name": "Tarik",
    "ru": "Тарик Челик выиграл ELEAGUE Major Boston 2018 в составе Cloud9. HLTV признал его самым ценным игроком турнира.",
    "en": "Tarik Celik won ELEAGUE Major Boston 2018 with Cloud9. HLTV named him the tournament MVP.",
    "source": "https://www.hltv.org/news/22638/tarik-claims-eleague-major-mvp-award"
  },
  "npc_0008": {
    "name": "FL1T",
    "ru": "Евгений Лебедев присоединился к составу Virtus.pro незадолго до Stockholm Major 2021. В следующем сезоне выиграл IEM Rio Major под тегом Outsiders и претендовал на MVP.",
    "en": "Evgenii Lebedev joined the Virtus.pro roster shortly before the Stockholm Major in 2021. The next season he won IEM Rio Major under the Outsiders name and was an MVP contender.",
    "source": "https://www.hltv.org/news/35071/jame-claims-iem-rio-major-mvp-award"
  },
  "npc_0009": {
    "name": "n0rb3r7",
    "ru": "Давид Данилян выступал за K23, а в мае 2022 года вошёл в обновлённый состав Virtus.pro. Через несколько месяцев стал чемпионом IEM Rio Major вместе с Outsiders.",
    "en": "David Danielyan played for K23 before joining Virtus.pro in May 2022. A few months later he became an IEM Rio Major champion with Outsiders.",
    "source": "https://www.hltv.org/news/35349/kair0n-replaces-n0rb3r7-on-outsiders"
  },
  "npc_0010": {
    "name": "fame",
    "ru": "Пётр Болышев перешёл из K23 в Virtus.pro вместе с n0rb3r7 весной 2022 года. Уже в первый сезон в новом составе выиграл IEM Rio Major под тегом Outsiders.",
    "en": "Petr Bolyshev moved from K23 to Virtus.pro alongside n0rb3r7 in spring 2022. In his first season with the new roster he won IEM Rio Major under the Outsiders name.",
    "source": "https://www.hltv.org/news/35349/kair0n-replaces-n0rb3r7-on-outsiders"
  },
  "npc_0004": {
    "name": "sdy",
    "ru": "Виктор Оруджев — украинский игрок, ранее выступавший за NAVI. В январе 2023 года присоединился к Monte, разделял капитанские обязанности и помог команде выйти в плей-офф Paris Major.",
    "en": "Viktor Orudzhev is a Ukrainian player formerly of NAVI. He joined Monte in January 2023, shared in-game leadership duties and helped the team reach the Paris Major playoffs.",
    "source": "https://www.hltv.org/news/38348/sdy-departs-monte-by-mutual-agreement"
  },
  "npc_0005": {
    "name": "biguzera",
    "ru": "Родриго Биттенкурт — бразильский игрок paiN. В 2025 году вместе с командой победил FURIA в четвертьфинале Austin Major и дошёл до полуфинала турнира.",
    "en": "Rodrigo Bittencourt is a Brazilian paiN player. In 2025 he helped the team beat FURIA in the Austin Major quarterfinals and reach the semifinals.",
    "source": "https://www.hltv.org/news/42014/pain-grind-out-inferno-overtime-decider-to-win-brazilian-derby"
  },
  "npc_0006": {
    "name": "Krimbo",
    "ru": "Карим Мусса прошёл академию BIG и выступал за ALTERNATE aTTaX и cowana. В марте 2022 года стал первым игроком академии BIG, которого на постоянной основе перевели в основной состав.",
    "en": "Karim Moussa came through BIG Academy and played for ALTERNATE aTTaX and cowana. In March 2022 he became the first BIG Academy player permanently promoted to the main roster.",
    "source": "https://www.hltv.org/news/33403/big-promote-krimbo-to-main-squad"
  },
  "npc_0013": {
    "name": "tN1R",
    "ru": "Андрей Татаринович выступал за HEROIC с января по сентябрь 2025 года. После этого продолжил профессиональную карьеру в Team Spirit.",
    "en": "Andrey Tatarinovich played for HEROIC from January to September 2025 before continuing his professional career with Team Spirit.",
    "source": "https://www.hltv.org/player/19808/tn1r"
  },
  "npc_0066": {
    "name": "huNter-",
    "ru": "Неманья Ковач — рифлер, выступавший в международном составе G2 вместе с NiKo и m0NESY. В 2023 году выиграл IEM Cologne, где G2 победила ENCE в финале.",
    "en": "Nemanja Kovač is a rifler who played on G2's international roster alongside NiKo and m0NESY. In 2023 he won IEM Cologne as G2 defeated ENCE in the final.",
    "source": "https://www.hltv.org/news/36832/g2-triumph-over-ence-to-take-iem-cologne-trophy"
  },
  "npc_0078": {
    "name": "HooXi",
    "ru": "Расмус Нильсен — датский капитан, возглавлявший международный состав G2 в 2023 году. Вместе с командой выиграл IEM Cologne, завершив финал против ENCE победой 3:1.",
    "en": "Rasmus Nielsen is a Danish in-game leader who captained G2's international roster in 2023. He won IEM Cologne with the team after a 3–1 final against ENCE.",
    "source": "https://www.hltv.org/news/36832/g2-triumph-over-ence-to-take-iem-cologne-trophy"
  },
  "npc_0068": {
    "name": "SunPayus",
    "ru": "Альваро Гарсия — испанский снайпер, перешедший в ENCE в середине 2022 года. В 2023-м выиграл IEM Dallas, получил MVP турнира и занял шестое место в рейтинге HLTV.",
    "en": "Álvaro García is a Spanish AWPer who joined ENCE in mid-2022. In 2023 he won IEM Dallas, earned its MVP and placed sixth in HLTV's ranking.",
    "source": "https://www.hltv.org/news/37927/top-20-players-of-2023-sunpayus-6"
  },
  "npc_0097": {
    "name": "Maden",
    "ru": "Павле Бошкович выступал за ENCE с января 2022 года. Дошёл с командой до полуфинала PGL Major Antwerp, а в 2023 году выиграл IEM Dallas.",
    "en": "Pavle Bošković joined ENCE in January 2022. He reached the PGL Major Antwerp semifinals with the team and won IEM Dallas in 2023.",
    "source": "https://www.hltv.org/news/36418/sunpayus-shines-bright-as-ence-romp-to-iem-dallas-title-over-mouz"
  },
  "npc_0070": {
    "name": "NertZ",
    "ru": "Гай Илуз — израильский рифлер, проявивший себя в составе ENCE. В финале IEM Dallas 2023 помог команде победить MOUZ и выиграть титул.",
    "en": "Guy Iluz is an Israeli rifler who made his mark with ENCE. He helped the team defeat MOUZ in the IEM Dallas 2023 final and take the title.",
    "source": "https://www.hltv.org/news/36418/sunpayus-shines-bright-as-ence-romp-to-iem-dallas-title-over-mouz"
  },
  "npc_0100": {
    "name": "Snappi",
    "ru": "Марко Пфайффер — датский капитан, руководивший международным составом ENCE. В 2023 году выиграл IEM Dallas, где команда победила MOUZ в финале.",
    "en": "Marco Pfeiffer is a Danish in-game leader who captained ENCE's international roster. In 2023 he won IEM Dallas after the team defeated MOUZ in the final.",
    "source": "https://www.hltv.org/news/36418/sunpayus-shines-bright-as-ence-romp-to-iem-dallas-title-over-mouz"
  },
  "npc_0071": {
    "name": "siuhy",
    "ru": "Камиль Шкарадек — польский капитан, руководивший молодым составом MOUZ. В 2024 году привёл его к победе в ESL Pro League Season 19, обыграв Vitality в финале 3:0.",
    "en": "Kamil Szkaradek is a Polish in-game leader who led the young MOUZ roster. In 2024 he won ESL Pro League Season 19 after sweeping Vitality 3–0.",
    "source": "https://www.hltv.org/news/38969/mouz-smother-vitality-to-win-esl-pro-league-s19"
  },
  "npc_0047": {
    "name": "bLitz",
    "ru": "Гаридмагнай Бямбасурэн выступал на Major в Антверпене, Рио и Париже. После перестройки команды в 2023 году привёл The MongolZ к финалу Austin Major 2025.",
    "en": "Garidmagnai Byambasuren competed at the Antwerp, Rio and Paris Majors. After rebuilding the roster in 2023, he led The MongolZ to the Austin Major 2025 final.",
    "source": "https://www.hltv.org/news/43528/top-20-players-of-2025-senzu-13"
  },
  "npc_0050": {
    "name": "Techno",
    "ru": "Содбаяр Мунхболд выступал на трёх Major подряд в Антверпене, Рио и Париже. В 2025 году вместе с The MongolZ дошёл до финала Austin Major.",
    "en": "Sodbayar Munkhbold competed at three consecutive Majors in Antwerp, Rio and Paris. In 2025 he reached the Austin Major final with The MongolZ.",
    "source": "https://www.hltv.org/news/43528/top-20-players-of-2025-senzu-13"
  },
  "npc_0046": {
    "name": "910",
    "ru": "Усухбаяр Банзрагч присоединился к обновлённому монгольскому составу в 2023 году. В 2025 году вместе с The MongolZ дошёл до финала Austin Major.",
    "en": "Usukhbayar Banzragch joined the rebuilt Mongolian roster in 2023. In 2025 he reached the Austin Major final with The MongolZ.",
    "source": "https://www.hltv.org/news/43528/top-20-players-of-2025-senzu-13"
  },
  "npc_0049": {
    "name": "mzinho",
    "ru": "Аюш Батболд вошёл в молодой состав The MongolZ в 2023 году. В 2025-м вместе с командой сыграл в финале Austin Major, одном из главных достижений монгольской сцены.",
    "en": "Ayush Batbold joined The MongolZ's young roster in 2023. In 2025 he played in the Austin Major final, a landmark achievement for Mongolian Counter-Strike.",
    "source": "https://www.hltv.org/news/43528/top-20-players-of-2025-senzu-13"
  },
  "npc_0048": {
    "name": "controlez",
    "ru": "Монгольский игрок, которого The MongolZ привлекла к составу на Budapest Major 2025. Это произошло после сезона, в котором команда дошла до финала Austin Major и выиграла Esports World Cup.",
    "en": "A Mongolian player who was brought into The MongolZ for the Budapest Major 2025. The call-up followed a season in which the team reached the Austin Major final and won the Esports World Cup.",
    "source": "https://www.hltv.org/news/43072/the-mongolz-to-play-budapest-major-with-controlez"
  },
  "npc_0052": {
    "name": "MAJ3R",
    "ru": "Энгин Кюпели — капитан турецкого Counter-Strike, выступавший за Eternal Fire. В 2024 году сыграл в финале CCT Global Finals против Liquid вместе с XANTARES, woxic и Wicadia.",
    "en": "Engin Küpeli is a Turkish Counter-Strike captain who represented Eternal Fire. In 2024 he played the CCT Global Finals decider against Liquid alongside XANTARES, woxic and Wicadia.",
    "source": "https://www.hltv.org/matches/2372096/liquid-vs-eternal-fire-cct-global-finals-2024"
  },
  "npc_0054": {
    "name": "woxic",
    "ru": "Озгюр Экэр — турецкий снайпер, выступавший за Eternal Fire. В 2024 году играл в финале CCT Global Finals против Liquid в составе турецкой пятёрки.",
    "en": "Özgür Eker is a Turkish AWPer who represented Eternal Fire. In 2024 he played the CCT Global Finals decider against Liquid with the Turkish roster.",
    "source": "https://www.hltv.org/matches/2372096/liquid-vs-eternal-fire-cct-global-finals-2024"
  },
  "npc_0053": {
    "name": "Wicadia",
    "ru": "Али Хайдар Ялчын — молодой турецкий рифлер Eternal Fire. В 2024 году сыграл в финале CCT Global Finals против Liquid вместе с опытными соотечественниками.",
    "en": "Ali Haydar Yalçın is a young Turkish rifler who represented Eternal Fire. In 2024 he played the CCT Global Finals decider against Liquid alongside experienced compatriots.",
    "source": "https://www.hltv.org/matches/2372096/liquid-vs-eternal-fire-cct-global-finals-2024"
  },
  "npc_0335": {
    "name": "HObbit",
    "ru": "Абай Хасенов — казахстанский рифлер, который перешёл из Tengri в Gambit на правах аренды в 2016 году. С Gambit выиграл PGL Major Krakow 2017, после чего клуб выкупил его контракт.",
    "en": "Abay Khassenov is a Kazakh rifler who joined Gambit on loan from Tengri in 2016. He won PGL Major Krakow 2017 with Gambit before the club bought out his contract.",
    "source": "https://www.hltv.org/news/21183/gambit-buy-out-hobbit-for-100000"
  },
  "npc_0310": {
    "name": "FalleN",
    "ru": "Габриэл Толедо — бразильский снайпер и капитан, ставший одним из лидеров возвращения Бразилии на вершину CS:GO. В 2016 году выиграл два Major подряд под тегами Luminosity и SK Gaming.",
    "en": "Gabriel Toledo is a Brazilian AWPer and captain who helped bring Brazil back to the top of CS:GO. In 2016 he won consecutive Majors with Luminosity and SK Gaming.",
    "source": "https://www.hltv.org/news/19655/top-20-players-of-2016-fallen-2"
  },
  "npc_0449": {
    "name": "electroNic",
    "ru": "Денис Шарипов — профессиональный рифлер, проявивший себя в составе NAVI. В 2021 году получил девять наград EVP и занял седьмое место в рейтинге HLTV, отличившись на Major и IEM Cologne.",
    "en": "Denis Sharipov is a professional rifler who made his mark with NAVI. In 2021 he earned nine EVP awards and finished seventh in HLTV's ranking, with strong performances at the Major and IEM Cologne.",
    "source": "https://www.hltv.org/news/33121/top-20-players-of-2021-electronic-7"
  },
  "npc_900014": {
    "name": "OverDrive",
    "ru": "Алексей Бирюков — скаут и автор материалов о Counter-Strike. Участвовал в подборе игроков для академии Spirit и в интервью HLTV рассказывал о поиске талантов и работе с молодыми игроками.",
    "en": "Aleksei Birukov is a Counter-Strike scout and commentator on the scene. He helped select players for Spirit's academy and discussed talent scouting and youth development in an HLTV interview.",
    "source": "https://www.hltv.org/news/41043/overdrive-interview-scouting-leaks-donk-and-kyousuke"
  },
  "npc_0069": {
    "name": "NAF",
    "ru": "Кит Маркович — канадский рифлер, выступавший за Team Liquid. В 2019 году вместе с EliGE и nitr0 выиграл второй сезон Intel Grand Slam.",
    "en": "Keith Markovic is a Canadian rifler who represented Team Liquid. In 2019 he won the second Intel Grand Slam alongside EliGE and nitr0.",
    "source": "https://www.hltv.org/news/33046/nitr0-makes-csgo-return-with-liquid"
  },
  "npc_0148": {
    "name": "nitr0",
    "ru": "Николас Каннелла выступал за Team Liquid и выиграл с ней Intel Grand Slam Season 2 в 2019 году. После перерыва в CS:GO вернулся в состав Liquid в 2022-м.",
    "en": "Nicholas Cannella played for Team Liquid and won Intel Grand Slam Season 2 in 2019. After a break from CS:GO he returned to Liquid in 2022.",
    "source": "https://www.hltv.org/news/33046/nitr0-makes-csgo-return-with-liquid"
  },
  "npc_0247": {
    "name": "Qikert",
    "ru": "Алексей Голубев был одним из опытных игроков состава Outsiders перед IEM Rio Major 2022. В ноябре того года выиграл Major вместе с Jame, FL1T, fame и n0rb3r7.",
    "en": "Aleksei Golubev was an experienced member of Outsiders heading into IEM Rio Major 2022. In November he won the Major alongside Jame, FL1T, fame and n0rb3r7.",
    "source": "https://www.hltv.org/news/35084/valve-release-iem-rio-major-champions-stickers-announce-new-rmr-invite-system"
  }
}
const CUSTOM_FICTION = {
  "npc_0000": {
    "ru": "s0n1c начинал с вечерних миксов и долгих разборов демо. В игре он ищет постоянный состав, где сможет раскрыть свой потенциал, а не просто гоняться за Elo.",
    "en": "s0n1c started in evening mixes and spent hours reviewing demos. In the game he hopes to find a steady roster where he can develop instead of just chasing Elo."
  },
  "npc_0001": {
    "ru": "skyito привык учиться на ошибках сильных соперников. Мечтает однажды пройти открытые квалификации вместе с друзьями, с которыми начинал играть.",
    "en": "skyito learns from mistakes against strong opponents. He hopes to qualify for an open tournament with the friends he started playing with."
  },
  "npc_0002": {
    "ru": "kiwi2004 начинал на домашнем компьютере и постепенно освоил командную игру в любительских лигах. Собирает собственную библиотеку раскидок и хочет попасть на первый LAN.",
    "en": "kiwi2004 started on a home computer and learned teamwork in amateur leagues. He collects utility lineups and hopes to reach his first LAN."
  },
  "npc_0003": {
    "ru": "apex_snow пришёл в соревновательный CS через небольшие онлайн-турниры. Его цель — стать надёжным тиммейтом, которому доверяют в решающих раундах.",
    "en": "apex_snow entered competitive CS through small online tournaments. His goal is to become a reliable teammate trusted in decisive rounds."
  }
}

static func describe(p: Dictionary, language: String = "ru") -> Dictionary:
	var ru := language == "ru"
	var id := str(p.get("id",""))
	if id == "you":
		return {"kind":"PLAYER","text":"Твоя история формируется по ходу карьеры." if ru else "Your story develops as your career progresses."}
	if bool(p.get("is_alias",false)) or id.begins_with("npc_alt_"):
		return {"kind":"PRIVATE","text":"Биография этого аккаунта не раскрыта." if ru else "This account has no public biography."}
	if VERIFIED.has(id):
		var entry: Dictionary = VERIFIED[id]
		return {"kind":"VERIFIED","text":entry["ru" if ru else "en"],"source":entry["source"]}
	var reference := Lore.describe_reference(id,ru)
	if not reference.is_empty():
		return reference
	if CUSTOM_FICTION.has(id):
		return {"kind":"FICTION","text":CUSTOM_FICTION[id]["ru" if ru else "en"]}
	return {"kind":"FICTION","text":Lore.fictional(id,ru)}
