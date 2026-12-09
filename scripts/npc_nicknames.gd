extends RefCounted

# Public pro handles and locally authored aliases. All simulated careers are fictional.
const GENIUSES = {"npc_0030":{"role":"ENTRY","style":"Entry prodigy","caps":[100,97,98,98,94,91,88,83,84,92],"start":[97,94,95,95,91,86,84,78,79,88]},"npc_0031":{"role":"AWP","style":"Fast AWP","caps":[98,100,86,96,98,93,95,85,83,97],"start":[95,98,82,92,95,88,91,79,78,94]},"npc_0035":{"role":"AWP","style":"Complete player","caps":[98,97,94,93,98,98,97,92,92,100],"start":[95,94,90,89,95,95,94,87,87,97]},"npc_0039":{"role":"RIFLER","style":"Rifle precision","caps":[98,95,100,92,98,94,94,88,88,95],"start":[96,92,97,88,95,90,90,83,83,91]},"npc_0040":{"role":"RIFLER","style":"Positioning specialist","caps":[96,94,94,92,98,98,100,94,87,97],"start":[92,90,90,88,95,95,97,89,82,93]}}
const NAMES = [
	"Wolffe", "mason", "brett", "Andrew", "sdy", "biguzera", "Krimbo", "Jame", "FL1T", "n0rb3r7",
	"fame", "neo", "TaZ", "tN1R", "zweih", "Aleksib", "makazze", "sh1ro", "molodoy", "b1t",
	"w0nderful", "iM", "Jimpphat", "broky", "XANTARES", "KSCERATO", "YEKINDAR", "xertioN", "mezii", "malbsMd",
	"donk", "m0NESY", "flameZ", "frozen", "Spinx", "ZywOo", "apEX", "Magisk", "Twistzz", "NiKo",
	"ropz", "device", "EliGE", "s1mple", "torzsi", "jcobbb", "910", "bLitz", "controlez", "mzinho",
	"Techno", "jottAAA", "MAJ3R", "Wicadia", "woxic", "alex666", "esenthial", "headtr1ck", "kensizor", "npl",
	"dumau", "latto", "lux", "n1ssim", "saadzin", "HeavyGod", "huNter-", "MATYS", "SunPayus", "NAF",
	"NertZ", "siuhy", "ultimate", "bodyy", "Ex3rcice", "Graviti", "Lucky", "Maka", "HooXi", "Staehr",
	"AW", "BELCHONOKK", "nota", "xiELO", "Alkaren", "LNZ", "nilo", "xfl0ud", "yxngstxr", "dav1deuS",
	"dgt", "nqz", "cmtry", "dem0n", "dziugss", "Krabeni", "lauNX", "Maden", "r1nkle", "sjuush",
	"Snappi", "xKacpersky", "Grim", "hallzerk", "JT", "Kvem", "nicx", "Ag1l", "aragornN", "krazy",
	"MUTiRiS", "story", "br0", "Jeorge", "oSee", "Sonic", "hypex", "Tauson", "ztr", "chelo",
	"noway", "skullz", "try", "VINI", "ArtFr0st", "Boombl4", "d1Ledez", "Magnojez", "S1ren", "dav1g",
	"MartinezSa", "mopoz", "sausol", "dukefissura", "frontales", "kAlash", "mizu", "JBa", "s1n", "slaxz-",
	"Swisher", "blameF", "fEAR", "jackasmo", "jambo", "bobeksde", "dex", "JW", "nitr0", "maxster",
	"Ro1f", "INS", "jks", "nettik", "regali", "Vexite", "kashl1d", "qw1nk1", "relaxxie", "X5G7V",
	"xeedo", "bnox", "cej0t", "kraghen", "raalz", "shield", "max", "FreeZe", "gr1ks", "JDC",
	"prosus", "Anlelele", "nut nut", "sirah", "TMB", "afro", "AZUWU", "Bymas", "Gizmy", "ryu",
	"arT", "decenty", "kye", "Lake", "Lucaozy", "zevy", "myltsi", "Neityu", "podi", "rigoN",
	"beastik", "kisserek", "Pepo", "SHOCK", "stressarN", "buda", "cass1n", "Noktse", "timo", "tomaszin",
	"avid", "eraa", "poiii", "twist", "upE", "bajmi", "moonwalk", "olimp", "reiko", "SaMey",
	"alpha", "bl1x1", "glowiing", "notineki", "zorte", "C4LLM3SU3", "EmiliaQAQ", "Starry", "Westmelon", "z4kr",
	"AntyVirus", "fanatyk", "Frontsiderr", "SpavaQu", "suonko", "cairne", "Dawy", "Flierax", "onic", "zeRRoFIX",
	"doc", "gafolo", "koala", "maxxkor", "rdnzao", "adamb", "arrozdoce", "Chr1zN", "nicoodoz", "spooke",
	"ICY", "Perfecto", "tO0RO", "brnz4n", "exit", "insani", "kl1m", "Qikert", "nawwk", "h1te",
	"MaSvAl", "sFade8", "sstiNiX", "tENZY", "mag1k3Y", "Sdaim", "SELLTER", "tex1y", "yiksrezo", "ChildKing",
	"L1haNg", "Marek", "Summer", "Attacker", "JamYoung", "Jee", "Mercury", "Moseyuh", "Beccie", "Cabbi",
	"MistR", "smooya", "Zyphon", "HUASOPEEK", "levi", "Luken", "urban0", "dycha", "flayy", "innocent",
	"Qlocuu", "Sobol", "clax", "danistzz", "Norwi", "Patsi", "r3salt", "flouzer", "m1QUSE", "Re1GN",
	"senka", "z1k4", "draken", "HEAP", "jocab", "Lekr0", "Sapec", "2high", "Altekz", "delle",
	"gxx-", "k1to", "ay0k", "Joey", "Nikodeon", "opdust", "xelex", "sugaR", "chop", "Cxzi",
	"FalleN", "Grizz", "viz", "WolfY", "Brooxsy", "Chucky", "Djoko", "misutaaa", "NBK-", "DGL",
	"KEi", "Kunai", "Kylar", "mynio", "CeRq", "CYPHER", "kRaSnaL", "Rainwaker", "volt", "Bart4k",
	"cobrazera", "nin9", "sk0R", "xerolte", "cronuss", "HObbit", "interz", "lattykk", "oz1k", "Dani",
	"GaBi", "Olga", "rain", "poppins", "yungher", "bsd", "felps", "JOTA", "NEKIZ", "shz",
	"expSasiKi", "rage", "rubeN", "SPine", "suki", "bluewh1te", "executor", "kinqie", "KIRO", "z1Nny",
	"ASTRA", "Emmsan", "Hanka", "kyossa", "vicu", "bondik", "j3kie", "Marix", "s4ltovsk1yy", "Smash",
	"Banjo", "FinigaN", "paz", "soulfly", "Dytor", "forsyy", "kreaz", "nbqq", "spardaus", "chayJESUS",
	"drop", "history", "kauez", "venomzera", "Dragon", "isak", "Jackinho", "MaiL09", "1NVISIBLEE", "Djon8",
	"k4nfuz", "SoLb", "yuramyata", "1eeR", "khaN", "riskyb0b", "sowalio", "Xant3r", "fozil", "H4SAN4TOR",
	"Kaide", "maQuein", "sh1nejezzz", "dea", "Infinite", "nosraC", "shane", "snav", "Cryptic", "junior",
	"laxiee", "MarKE", "Walco", "CutzMeretz", "danoco", "desh", "t9rnay", "vsm", "AwaykeN", "KalubeR",
	"shaiK", "Skrimo", "SPELLAN", "7kick", "fostar", "hAdji", "Jorko", "nEMANHA", "amster", "kL1o",
	"Malkiss", "marat2k", "OneUn1que", "ASTR", "meowpop", "Neqy", "r1ch", "RaY5ive", "CRUC1AL", "n0te",
	"Nexius", "tein", "Thomas", "F1KU", "Peeping", "phzy", "stanislaw", "aNdu", "CacaNito", "electroNic",
	"nexa", "ksloks", "naitte", "WOOD7", "Chill", "DSSj", "Get_Jeka", "Raijin", "Ryujin", "fREQ",
	"KAISER", "ninjaZ", "piriajr", "zock", "0SAMAS", "Bibu", "BOROS", "m1N1", "sinnopsyy", "b1elany",
	"Matheos", "n1Xen", "Tapewaare", "3gl", "Biuckmt", "chengking", "salmon", "Trash", "aVN", "brutmonster",
	"Cjoffo", "Kiryasoo", "kurosse", "Mokuj1n", "robo", "syph0", "bacc", "destiny", "gbb", "nython",
	"tomate", "cool4st", "Efire", "ROUX", "tikuak", "yAmi", "ChipaaN", "discplex", "Frip", "hexoq",
	"yaankz", "Goody", "KusMe", "Something", "spirit", "youka", "Br4tkO", "Kiy0o", "Magic", "nikitea",
	"yab0ku-", "b0RUP", "birdfromsky", "Burmylov", "cptkurtka023", "Keoz", "anber", "nopzy", "nukkye", "Scr0b",
	"szejn", "aidKiT", "choiv7", "Kind0", "VLDN", "xavi", "abizz", "BK1", "ivz", "nacho",
	"naz", "ct0m", "deko", "kelieN", "REZ", "m3wsu", "StRoGo", "c0llins", "dan1", "amanek",
	"alex", "ex1st", "POLO", "SBT", "sk1tt", "bokor", "Eleven", "LyttleZ", "REGIANE", "Sofiaxyz",
	"Blytz", "BTN", "fnl", "s0und", "snow", "XELLOW", "fr0k", "icyvl0ne", "malinov", "shoxs",
	"wetfy", "def1zer", "modeSavage", "neaLaN", "Pump", "tasman", "bekker", "Maze", "Mol011", "N4XX1S",
	"qx", "adai", "Aldikon", "Botpa1", "dan4o", "Maison", "K1-FiDa", "M1key", "MoriiSko", "Brollan",
	"NEOFRAG", "woozzzi", "FraGuTy", "meyern", "next", "rzk", "tom1jed", "Calyx", "EMSTAR", "imoRR",
	"jresy", "lugseN", "AdrieN", "maaryy", "Markoś", "mASKED", "Nami", "detr0ittJ", "hardzao", "lukiz",
	"PKL", "xureba", "rikon", "swetsi", "Alxc", "ottob", "p3kko", "puuha", "uli", "dpr",
	"swerzieN", "Texta", "tucks", "zune", "El1an", "Forester", "Lack1", "NickelBack", "aliStair", "asap",
	"dexter", "Liazz", "TjP", "ben1337", "Bwills", "d4rty", "Fruitcupx", "SLIGHT", "bizinha", "gabs",
	"izaa", "kaahSENSEI", "lulitenz", "ADDICT", "hazr", "keen", "SaVage", "shadiy", "buster", "demente",
	"kade0", "kumao", "noni", "aiM", "Nayomy", "Qiyarah", "vilga", "Zana", "cadnyx", "Darendeli",
	"eNs", "scolleN", "Vej", "devoduvek", "drac", "JACKZ", "SIXER", "Tarkky", "j0w", "Lacerda",
	"nardes", "revoltz", "tele", "KaiR0N-", "KENSI", "mo0N", "tabseN", "nafany", "TRAVIS", "AquaRS",
	"F0R3VER", "kaito", "TriBorgg1", "Ax1Le", "FL4MUS", "shalfey", "ADK", "chelleos", "ju1ces", "Terryyy",
	"viridian", "Boye", "IceBerg", "leakz", "NickyB", "salazar", "wEAVER", "957", "Hack1ng", "LaiKeXu",
	"VanceKK", "Zero", "Tiger", "Bambosh", "fakerealityy", "levantino", "OWNER", "Tr0ublE", "Blick", "Cliqq",
	"millert", "Schwarz", "teme", "ANa", "Kat", "TeSeS", "tory", "twenty3", "wieenN", "apocdud",
	"damyo", "Omichella", "pz", "vision", "Demho", "Dr3nquu", "Melavi", "Prism", "empathy", "Fawx",
	"raven", "Serendipity", "Stx", "Jun7", "karl", "Miszary", "tutu", "zdr", "Icarus", "NOPEEJ",
	"snapy", "stadodo", "dwushka", "faydett", "h1kaN", "fury5k", "MagnumZ", "sideffect", "viscera", "xenization",
	"dosikk", "dune", "lom1k", "tEO", "tsukumeow", "BehinDx", "stesso", "Viggo", "B1NGO", "flying",
	"lan", "Miami", "Roninbaby", "rafaxF", "Slaxx", "Sprayy", "Stepa", "8Juho8", "arvid", "Myggis",
	"oopee", "Puteli", "laser", "Misfit", "reversive", "righi", "trindade", "DEPRESHN", "JennyR", "Joanana",
	"meli", "spike", "xia", "AGL", "dott1", "Hezz", "lenci", "pavv", "h0t", "coldzera",
	"M1KA", "P3R3IIRA", "seabraez", "snowiee", "Ayteel", "TOAO", "Avou", "Botman", "Bukhavez", "KralleJ",
	"Noruyp", "gas", "HiNa", "Purely", "qqGOD", "sATOR1", "anttzz", "eightz999", "PsychoDoctor", "slaxejezzz",
	"Wadeshot", "sliimey", "keis", "virtuoso", "Xydoo", "ayano", "HeCkBNk", "k1ssly", "Mikejio", "zealot",
	"BiBiAhn", "Emy", "GooseBreeder", "marie", "vanessa", "arTisT", "bevve", "karrigan", "Extinct", "Vacancy",
	"dvrk", "fuzenko", "marekiew", "sasha", "Zucar", "consti", "djay", "kmrn", "Sandman", "hyped",
	"kyuubii", "ADRON", "Ciocardau", "d1maje", "ragga", "starplajerz", "4TAYLOR", "AMC", "b1", "Majesticzz",
	"spamzzy", "Cooper", "fl0m", "hyza", "PwnAlone", "Trucklover86", "kwezz", "Patti", "SinK", "thamlike",
	"Zanto", "bnc", "cerolzin", "ckzao", "f4stzin", "RCF", "Evan", "freshie", "ogwizard", "reck",
	"TR0JN", "KAD1M", "N1KOLAJ", "realzen", "Siko", "w4rden", "bkzcurs3d", "Cozen", "Kamui", "Paranormal",
	"soloooS", "74LOR", "Jynx", "Mechanical", "N1ghtraid", "w0mbat", "4X1s", "Alv", "deeN", "torox",
	"clouden", "hasteka", "HenX", "hoolig4n", "ElayDzha", "for2na", "OxygeN", "R3LiFwOw", "rinn", "Gabe",
	"H0NeST", "jchancE", "mds", "Redman", "acoR", "emocore", "irbitka", "Margo", "sosya", "v1spel",
	"CAJUN", "CoolComs", "FxRE", "HAMBOOGA", "Pose1doNN", "ayaka", "Elizabeth", "f6tal", "Ivoli", "mJ",
	"Alisson", "divine", "happ", "Leomonster", "zmb", "DemQQ", "Topa", "Woro2k", "Lich", "MITHPUTTINI",
	"prisma", "spinnie", "xns", "aelor", "calamity", "KRIMZ", "jsfeltner", "Scorchyy", "TyRa", "juliano",
	"Kaoday", "Monkey D Julie", "RacheLL", "ramziiN", "juanflatroo", "SENER1", "Frazehh", "Prime", "Tadpole", "Angelka",
	"Hikomi", "julih", "LETi", "NAYLLA", "MahaR", "MisteM", "rud", "sL1m3", "annaEX", "Babs",
	"Brendinha", "Cellax", "josi", "blazekiNho", "danss", "Labreenc", "makaroff", "sqreet", "dare", "slump",
	"ALENNNCAR", "Snax", "Lukita", "jabbi", "sakamoto", "Thuister", "vzn", "Dante", "gloRinsz", "oreosss",
	"roca", "S5J", "sun", "brunakiller", "fly", "hera", "Samys", "tamizinha", "Jayy2s", "Bloody",
	"hf", "HZI", "pavast4r", "PokemoN", "reason", "Tw1nk1e17", "z1ayr", "blood", "ELFMELK", "gump",
	"Val", "Winnieeeee", "aiveri", "Nem1za", "suns1de", "unknxwn", "chopper", "kyxsan", "kyousuke", "yuurih"
]

static func for_index(index: int) -> String:
	return str(NAMES[index]) if index>=0 and index<NAMES.size() else "local_"+str(index)

static func migrate(career: Dictionary) -> void:
	if bool(career.get("nickname_pack_v2",false)):
		return
	var reserved := {}
	var accounts: Dictionary = career.get("faceit_accounts",{})
	for group in ["own","npc"]:
		var records: Dictionary = accounts.get(group,{})
		for record in records.values():
			if record is Dictionary:
				reserved[str(record.get("name","")).to_lower()] = true
	reserved[str(career.get("player_name","ROOKIE")).to_lower()] = true
	for key in ["retired", "retired_aliases"]:
		for p in career.get("npc_generations", {}).get(key, {}).values():
			reserved[str(p.get("name", "")).to_lower()] = true
	for p in career.get("faceit_players", []):
		if p.has("debut_day"):
			reserved[str(p["name"]).to_lower()] = true
	for p in career.get("faceit_players",[]):
		var id := str(p["id"])
		if p.has("debut_day"):
			continue
		var index := int(id.trim_prefix("npc_"))
		var candidate := for_index(index)
		var unique := candidate
		var attempt := 0
		while reserved.has(unique.to_lower()):
			attempt += 1
			unique = candidate.left(15)+"_"+str(attempt)
		reserved[unique.to_lower()] = true
		if str(p.get("name","")) != unique:
			p["previous_nickname"] = str(p.get("name",""))
		p["name"] = unique
		p["public_handle"] = candidate
	career["nickname_pack_v2"] = true
