extends RefCounted

const Lore = preload("res://scripts/player_lore_catalog.gd")
const VERIFIED = {
  "npc_0030": {
    "name": "donk",
    "ru": "Данил Крышковец — профессиональный игрок в Counter-Strike. В итоговом рейтинге HLTV за 2025 год занял 2-е место.",
    "en": "Danil Kryshkovets is a professional Counter-Strike player. He placed 2nd in the 2025 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0031": {
    "name": "m0NESY",
    "ru": "Илья Осипов — профессиональный игрок в Counter-Strike. В итоговом рейтинге HLTV за 2025 год занял 4-е место.",
    "en": "Ilya Osipov is a professional Counter-Strike player. He placed 4th in the 2025 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0035": {
    "name": "ZywOo",
    "ru": "Матьё Эрбо — французский профессиональный игрок в Counter-Strike. В итоговом рейтинге HLTV за 2025 год занял 1-е место.",
    "en": "Mathieu Herbaut is a French professional Counter-Strike player. He placed 1st in the 2025 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0039": {
    "name": "NiKo",
    "ru": "Никола Ковач — профессиональный игрок в Counter-Strike. В итоговом рейтинге HLTV за 2025 год занял 18-е место.",
    "en": "Nikola Kovač is a professional Counter-Strike player. He placed 18th in the 2025 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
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
    "ru": "Робин Коол — профессиональный игрок в Counter-Strike. В итоговом рейтинге HLTV за 2025 год занял 3-е место.",
    "en": "Robin Kool is a professional Counter-Strike player. He placed 3rd in the 2025 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0018": {
    "name": "molodoy",
    "ru": "Данил Голубенко — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 6-е место.",
    "en": "Danil Golubenko is a professional Counter-Strike player. He placed 6th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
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
    "ru": "Азбаяр Мунхболд — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 13-е место.",
    "en": "Azbayar Munkhbold is a professional Counter-Strike player. He placed 13th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0024": {
    "name": "XANTARES",
    "ru": "Исмаилджан Дёрткардеш — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 14-е место.",
    "en": "Ismailcan Dörtkardeş is a professional Counter-Strike player. He placed 14th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0026": {
    "name": "YEKINDAR",
    "ru": "Марекс Галинскис — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 15-е место.",
    "en": "Mareks Gaļinskis is a professional Counter-Strike player. He placed 15th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0027": {
    "name": "xertioN",
    "ru": "Дориан Берман — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 16-е место.",
    "en": "Dorian Berman is a professional Counter-Strike player. He placed 16th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0044": {
    "name": "torzsi",
    "ru": "Адам Торжаш — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 17-е место.",
    "en": "Ádám Torzsás is a professional Counter-Strike player. He placed 17th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0021": {
    "name": "iM",
    "ru": "Михай Иван — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 19-е место.",
    "en": "Mihai Ivan is a professional Counter-Strike player. He placed 19th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0019": {
    "name": "b1t",
    "ru": "Валерий Ваховский — профессиональный игрок в Counter-Strike. В годовом рейтинге HLTV за 2025 год занял 20-е место.",
    "en": "Valeriy Vakhovskiy is a professional Counter-Strike player. He placed 20th in HLTV's 2025 ranking.",
    "source": "https://www.hltv.org/players/top20/2025"
  },
  "npc_0007": {
    "name": "Jame",
    "ru": "Джами Али — профессиональный игрок в Counter-Strike из России. Выступал как в CS:GO, так и в CS2.",
    "en": "Dzhami Ali is a professional Counter-Strike player from Russia. He has competed in both CS:GO and CS2.",
    "source": "https://liquipedia.net/counterstrike/Jame"
  },
  "npc_0015": {
    "name": "Aleksib",
    "ru": "Алекси Виролайнен — финский профессиональный игрок в Counter-Strike. Выступал на профессиональной сцене CS:GO и CS2.",
    "en": "Aleksi Virolainen is a Finnish professional Counter-Strike player. He has competed professionally in CS:GO and CS2.",
    "source": "https://liquipedia.net/counterstrike/Aleksib"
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
    "ru": "Игорь Жданов — профессиональный игрок в Counter-Strike. Занял 11-е место в рейтинге HLTV за 2024 год.",
    "en": "Ihor Zhdanov is a professional Counter-Strike player. He placed 11th in the 2024 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2024"
  },
  "npc_0029": {
    "name": "malbsMd",
    "ru": "Марио Самайоа — профессиональный игрок в Counter-Strike. Занял 12-е место в рейтинге HLTV за 2024 год.",
    "en": "Mario Samayoa is a professional Counter-Strike player. He placed 12th in the 2024 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2024"
  },
  "npc_0022": {
    "name": "Jimpphat",
    "ru": "Йими Сало — профессиональный игрок в Counter-Strike. Занял 17-е место в рейтинге HLTV за 2024 год.",
    "en": "Jimi Salo is a professional Counter-Strike player. He placed 17th in the 2024 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2024"
  },
  "npc_0042": {
    "name": "EliGE",
    "ru": "Джонатан Яблоновски — профессиональный игрок в Counter-Strike. Занял 19-е место в рейтинге HLTV за 2024 год.",
    "en": "Jonathan Jablonowski is a professional Counter-Strike player. He placed 19th in the 2024 HLTV ranking.",
    "source": "https://www.hltv.org/players/top20/2024"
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
