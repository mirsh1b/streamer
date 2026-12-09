extends RefCounted

# Public pro handles and locally authored aliases. All simulated careers are fictional.
const GENIUSES = {"npc_0030":{"role":"ENTRY","style":"Entry prodigy","caps":[100,97,98,98,94,91,88,83,84,92],"start":[97,94,95,95,91,86,84,78,79,88]},"npc_0031":{"role":"AWP","style":"Fast AWP","caps":[98,100,86,96,98,93,95,85,83,97],"start":[95,98,82,92,95,88,91,79,78,94]},"npc_0035":{"role":"AWP","style":"Complete player","caps":[98,97,94,93,98,98,97,92,92,100],"start":[95,94,90,89,95,95,94,87,87,97]},"npc_0039":{"role":"RIFLER","style":"Rifle precision","caps":[98,95,100,92,98,94,94,88,88,95],"start":[96,92,97,88,95,90,90,83,83,91]},"npc_0040":{"role":"RIFLER","style":"Positioning specialist","caps":[96,94,94,92,98,98,100,94,87,97],"start":[92,90,90,88,95,95,97,89,82,93]}}
const NAMES = [
	"f0x", "deadin5ide", "S1lent", "xX_KaPa_Xx", "sdy", "BIGUZERA", "Krimbo", "Jame", "FL1T", "n0rb3r7",
	"fame", "NEO", "TaZ", "markeloff", "Edward", "Zeus", "Dosia", "sh1ro", "molodoy", "b1t",
	"w0nderful", "iM", "jL", "broky", "XANTARES", "KSCERATO", "YEKINDAR", "xertioN", "mezii", "malbsMd",
	"donk", "m0NESY", "flameZ", "frozen", "Spinx", "ZywOo", "apEX", "Magisk", "Twistzz", "NiKo",
	"ropz", "device", "EliGE", "s1mple", "extiny", "-rat-", "clutch1337", "calm-fear", "giga.vlad", "realsweet",
	"boris-cave", "-garlic-", "RushLexa", "pyatnica", "ecohero", "SaNy4", "void_37", "waffle-mega", "notrade", "SeregaDust",
	"-rainy-", "soloqueuer", "flick", "honey_lost", "soft_fps", "lexa.exe", "black_96", "scout_main", "ivan.exe", "1.6veteran",
	"-mist-", "RedVoid", "frame_ivan", "novovan", "lazy_kz", "BlueRotate", "-lost-", "imsky", "LunarVoid", "p33k",
	"realmolly", "grief_awp", "rat228", "grief_fps", "star_only", "nodust", "kappa2004", "p0k3r", "longplayer", "peek.exe",
	"FlashMango", "meteor", "SunKiwi", "clutch_47", "b1tt3r", "kaktus", "arcade-sonic", "astral_42", "danya_dust", "ak47_peek",
	"M0p03", "bezshuma", "sonic-sigma", "saturn_19", "PeachCola", "poker", "aimless", "lost.outside", "crowzz", "balamut",
	"grief228", "b1g", "unlucky", "nosad", "vovan2004", "alpha.echo", "TiredRotate", "c0la", "melon_93", "plutoovsky",
	"rat_30", "bitter77", "zloy", "trace", "zen.night", "byte.nexus", "MoonKotik", "max_28", "saturn_91", "sw1ft",
	"pixel.nuke", "itsburger", "-winter-", "-bear-", "faith77", "echo_83", "lazy", "-cyber-", "makima", "pixel.exe",
	"pluto666", "motyl", "haze.ice", "mad.sober", "artem_fps", "silence_59", "cyx", "frame_soft", "nitr0", "Mr.Green",
	"igor_ivan", "plant_alpha", "crow_fps", "zen-dream", "realgiga", "ash_83", "s1gma", "notyourhero", "lastseen", "bear.exe",
	"MistSurf", "flame_21", "tolian-zeta", "rigelito", "plant1337", "raven_38", "max", "candy", "HydroFlash", "short2009",
	"notmax", "palace-green", "oldmouse", "dima-lemon", "nexus-ash", "surfik", "vitya-rifle", "-onion-", "fox.tap", "kostya-poly",
	"griefito", "star-frame", "recoil_51", "lake", "orion.exe", "p1rat", "quickq", "frost_35", "art2009", "waffle",
	"omega_secret", "-molly-", "turbo.bacon", "awake", "kotik_89", "honey99", "smoke_27", "white_rifle", "notlazy", "green_sky",
	"-jupiter-", "exflash", "olofmeister", "mango", "Lain.exe", "-peach-", "storm.flame", "3arly", "swift-roma", "lonely_red",
	"vovan_fps", "-1hp-", "old_kinetic", "D0ntCry", "TinyDimon", "nowaffle", "honey_big", "NeonWinter", "-Lesnik-", "bhopzZ",
	"kisel_97", "storm.tape", "lemon_main", "orion_kisel", "noodle.tiny", "ZloyKot", "loud_73", "frost-timur", "mango_fps", "grey1337",
	"GigaMango", "soft.peek", "lunatik", "storm-bread", "sun.bitter", "onlyaero", "rigel.mono", "PlutoRaven", "loud_old", "snake.lag",
	"lag_41", "storm", "winter_serg", "sharp.exe", "lynx_peek", "timur.exe", "hydr0", "atlasq", "nawwk", "early_65",
	"fox.exe", "tradepls", "stakan", "ping.exe", "tolian_88", "PeachCrow", "XyJIuGaH", "quiet.bread", "omega_11", "flick.noodle",
	"ultra", "max666", "comet_cheese", "zloy77", "slava.exe", "ivan.byte", "fear-altair", "notrainy", "deagle_only", "grenade_enjoyer",
	"deagle_85", "cheese.awp", "realkebab", "grey_trade", "molly-serg", "hope", "imrifle", "cryoito", "lynx", "smoke_late",
	"slavazz", "astral_pepper", "plum.exe", "deagle_23", "noodle-banana", "coffee2004", "ak47.exe", "usp_enjoyer", "smoke_dream", "s0lar",
	"milk_cs", "flusha", "crow.exe", "snowik", "nofeelings", "kotik_ak47", "bitter-dream", "tap_33", "KOT_B_TAHKE", "lazy_sad",
	"awp", "grief-moon", "k1r1ll", "p1ng", "altair_cyber", "sober", "banana_peek", "sugar", "thunder.exe", "moon.peek",
	"FalleN", "CanalNexus", "beztebya", "igor.exe", "f3ar", "vitya.exe", "miniq", "onion_11", "potato2009", "dsn",
	"asuka7", "stas_43", "cadiaN", "thunder666", "CePbIu", "burger.ultra", "canal", "ancientik", "Gr1sha", "owl",
	"river", "cyber2004", "realsharp", "giga_pit", "rzhaviy", "fisker", "berry_boris", "gr3nad3", "-shadow-", "-dog-",
	"stas-mist", "v1tya", "rain", "waffle_sonic", "cloud_98", "aero.lazy", "MityaiMelon", "roma77", "sprayx", "t1ny",
	"kennyS", "lakeovsky", "grief_71", "entryinho", "anubis_aim", "whiffmaster", "ultra-denis", "onlymeteor", "mono666", "tolian",
	"lowbuy", "happy_67", "window_78", "6e3ymec", "-sonic-", "vapor.exe", "pepper_peek", "cryo-lake", "egor.exe", "ShortEcho",
	"justwolf", "peekovsky", "bear228", "zonic", "artem.exe", "bitterovsky", "-sober-", "n3xus", "kappa.loud", "Xyp9x",
	"canal-lime", "kotik_56", "cl_righthand", "bear_65", "salt.exe", "-sad-", "teammatezero", "justmax", "boris-comet", "late-awake",
	"lyosha.exe", "0rb1t", "honey.exe", "AltairRiver", "fps40", "grief99", "r1fl3", "justkotik", "white_noise", "bhop.exe",
	"BearRotate", "a_only", "ScreaM", "meteor.exe", "p250off", "timingdiff", "brokenmouse", "lobbylegend", "darkroom", "bitter",
	"LatePale", "sharp", "kappa", "cyber-murz", "AnubisZeta", "smoke_92", "swift_grey", "lyosha2007", "honey", "max.soft",
	"tuman", "ded_v_kedah", "kotleta", "green", "mrtape", "scout_fps", "-kappa-", "lunar", "bitter.anubis", "makar",
	"n30n", "skyq", "noserega", "CloudHaze", "notsnow", "red_75", "-plum-", "LexaAwp", "teaq", "PitLake",
	"RainyBear", "m1d", "egor_lake", "lake_enjoyer", "-dream-", "cyber.mega", "SpawN", "ultra_cs", "orbit_cave", "cola",
	"inferno.exe", "lexaq", "rat666", "loud", "garlic.exe", "ryzhiy", "blunt77", "rifle99", "-danya-", "entry_51",
	"mrmilk", "burger_awp", "pasha", "shadow", "giga.star", "sigma_37", "crouchpeek", "underpass", "imblunt", "omega_fps",
	"frostq", "B9tKa", "ice_63", "stavn", "st0rm", "delta-bhop", "itachi_san", "ghostik", "star_97", "kinetic-lynx",
	"-burger-", "tiny-danya", "glitch.exe", "FaithHydro", "retro_echo", "orion_76", "candy_15", "vovan.jupiter", "TeHb", "hope_orbit",
	"young2009", "c0nn3ct0r", "mityai_fps", "nuke_30", "r0tat3", "star_68", "wind_awp", "astral", "kostya.rat", "vsegdaodin",
	"ancient77", "pepper-red", "refrezh", "JupiterKappa", "black.recoil", "pashaBiceps", "snegir", "polunoch", "mad", "salt",
	"underpass_main", "ice_flash", "dream.rice", "p0var", "serg_fps", "lime.ultra", "nopoly", "quietik", "tiger.kebab", "BeZyMeC",
	"rifle.nikita", "samurai", "fast_peek", "flick.rain", "nikolay-grey", "lunarik", "-slava-", "SeregaVega", "f0rest", "-anubis-",
	"0xDima", "rotate", "nerpa", "realcloud", "REZ", "akiraaa", "lunar.green", "storm_43", "sad_46", "tape666",
	"alex", "notorbit", "-KILLER-", "-deagle-", "cyberovsky", "ash.exe", "pixel.kotik", "banana_only", "yato", "notcrow",
	"painless", "thunderik", "gr13f", "hydro", "snow", "roman", "w1nd", "-awp-", "eren_x", "1lya",
	"novaito", "misha.exe", "quiet77", "ghost_enjoyer", "CoffeePoker", "BearTolian", "night-rat", "Vov4ik", "BitterArcade", "kosmonavt",
	"B0JIK", "sirius_cs", "sasha.exe", "UspWaffle", "onlydeagle", "-lyosha-", "neon-clutch", "trade", "gl1tch", "Brollan",
	"BhopTolian", "-swift-", "GeT_RiGhT", "-rifle-", "wind.exe", "wolf_84", "omega_enjoyer", "gob_b", "BlacK_TigeR", "beta.exe",
	"mini.exe", "nostatic", "Hiko", "cArn", "vinylinho", "b_site_life", "rice", "inferno", "n1k1ta", "tap228",
	"DuskAncient", "surf4life", "dima_85", "cave_papka", "early_85", "fastq", "cyber_grief", "notwhite", "sad_kappa", "roma_enjoyer",
	"HzShadow", "glitch228", "breadito", "poker.exe", "KzSmoke", "-bhop-", "gh0st", "ave", "kirillinho", "-potato-",
	"lemon_rush", "moon.exe", "mityaiq", "fireman", "-underpass-", "DefusePit", "garlic_82", "lime_99", "ya_splyu", "kaneki-kun",
	"danya.lexa", "itspyro", "exkotik", "deadm0rning", "tishina", "starinho", "frost_34", "grey-kisel", "altair_35", "-thunder-",
	"rei-", "sugar_main", "surfinho", "snake", "apex_82", "realyoung", "PashaV2", "murasame", "midcontrol", "void-igor",
	"peach_cs", "haze228", "dust2only", "justcold", "lunarito", "honey.melon", "synth99", "mango_16", "onlypluto", "cheese",
	"lastbullet", "orion_23", "window_89", "hope_main", "atlasinho", "vinyl", "tabseN", "mars.exe", "d1mka", "dust.exe",
	"lake_22", "calm", "walle", "ThunderVapor", "andr3y", "realsirius", "shadow.honey", "vstrecha", "zl0y", "aero_76",
	"black.exe", "altairx", "thunder-cave", "bhop_26", "sigma_poker", "big1337", "red_30", "nexusinho", "mityai_awp", "smoke_20",
	"dupreeh", "mid-astral", "tiger", "bacon228", "-flame-", "w1nd0w", "-rush-", "HeatoN", "white-window", "bes",
	"-sadboy-", "MirageGhost", "coffee_peek", "dimon228", "MegaOnion", "TeSeS", "antonx", "danya_enjoyer", "awp.kostya", "hampus",
	"kostyax", "rain-broken", "tiny_cherry", "KiselGreen", "quick.onion", "rifle", "DanyaMini", "b3ar", "shox", "aim_86",
	"TYPuCT", "pluto2009", "poteryalsya", "gatsu", "grey_kiwi", "pale", "realpit", "shinji", "imandrey", "rush",
	"caveik", "LakeRamp", "ramp_98", "black", "silenceinho", "kz_13", "pelmen", "save_my_awp", "limon", "star-timur",
	"immeteor", "itskisel", "smokeovsky", "ch3rry", "giga_glitch", "CTaPuK", "riverek", "sugar-lazy", "k1s3l", "dust_kz",
	"ghost_44", "peach_fps", "ivan_31", "nebudu", "sw1tch", "FastBlack", "fRoD", "cherep", "night_67", "giga",
	"Batyanya_228", "saltik", "window.exe", "RigelMono", "anubis_44", "lag666", "nikita.peach", "fullsave", "forfun", "stormovsky",
	"lunar2004", "pixel_main", "lexa_96", "bhop2007", "saturnito", "blunt", "ice_kid", "sourcekid", "saturnovsky", "coldzera",
	"sakuraz", "smoke_kz", "PlutoStatic", "grey", "sky", "nevesomost", "MurzLost", "pasha_murz", "moon_99", "berry.quick",
	"-mityai-", "raven.exe", "SecretIce", "SmokeStar", "tolian_giga", "moon_enjoyer", "-wolf-", "SigmaStatic", "KZ_addict", "serega_peek",
	"atlas_lexa", "mist.rigel", "bacon_peek", "zeroimpact", "stas", "egor_32", "nikolay2007", "3JIo6a", "usp", "retro",
	"jupiter77", "short", "sleepwalker", "flame_zeta", "net_graph", "sasha-zen", "silence_banana", "karrigan", "delta_94", "rotate_31",
	"ghost.exe", "grief-anubis", "long.exe", "offlineagain", "salt_calm", "clutch", "cola.exe", "vaporzz", "d3n1s", "window_synth",
	"dog-ultra", "quick_kid", "burger.awp", "neonoff", "moon_kid", "flame_awp", "dushnila", "kysel", "banana", "excola",
	"BrokenSurf", "quick_art", "zer0two", "alpha_cs", "s1l3nc3", "leftalone", "s3doy", "pizza_donut", "r3tr0", "deagle_murz",
	"nohydro", "samson", "nohelmet", "fast_81", "justinferno", "RigelMelon", "badping", "omega.short", "loner", "vitya_egor",
	"lynx_94", "novazz", "AwakeCyber", "spray-hope", "venus-cave", "night228", "jupiterinho", "vpoiske", "tiny-ak47", "notflick",
	"burg3r", "s0n1c", "r0maN", "rigel.banana", "IgorFox", "serg_peek", "exshadow", "noatlas", "clutch_fps", "sharpq",
	"vapor_35", "DanyaSober", "nexus.anubis", "trade.soup", "rush.sharp", "kotik.green", "misha2007", "CrowDust", "garl1c", "goodbye_summer",
	"fer", "-outside-", "plantpls", "river_13", "acoR", "Sunde", "dima_candy", "SolarIce", "danyax", "BetaSilence",
	"rat.exe", "mega.ivan", "venus.exe", "-dust-", "KostyaGarlic", "plutoq", "notired", "-grenade-", "peachx", "lemon.exe",
	"LyoshaHoney", "venus.kiwi", "monophobia", "lime_94", "m00n", "chess.exe", "berry", "entry.secret", "9l_n0o6", "-star-",
	"NeonSilence", "sw33t", "chess.mini", "defuse_melon", "grief2009", "KRIMZ", "tiny_kz", "dust", "bitteroff", "Mr.Nobody",
	"surfq", "t1mur", "4eJloBeK", "frameoff", "mist_kz", "GreyBerry", "entry_52", "marsik", "white.exe", "lonely_chess",
	"OnionArt", "tape_denis", "RetroShort", "mango_86", "burger2009", "exsigma", "mars_papka", "s0up", "blue_97", "syrsoN",
	"mist_enjoyer", "pixel_79", "VegaLong", "HappySugar", "grenade-big", "wolf-usp", "-art-", "imhydro", "zen-peek", "lagcomp",
	"pale.dog", "Snax", "honey-synth", "jabbi", "milk.aero", "holloweyes", "-nuke-", "pirozhok", "murzik", "kisel_papka",
	"4amplayer", "notowl", "sun", "cold", "rice-alex", "-nexus-", "poly_91", "GuardiaN", "3aika", "vapor.synth",
	"broken.nuke", "-vovan-", "-coffee-", "pale.exe", "winter.bitter", "rainy.exe", "KineticKirill", "noflash", "pit", "lost.exe",
	"flame_haze", "mrmityai", "cyber_kid", "snake_46", "pepper77", "nomad", "grenade.exe", "calm2004", "late_31", "justplay"
]

static func for_index(index: int) -> String:
	return str(NAMES[index]) if index>=0 and index<NAMES.size() else "local_"+str(index)

static func migrate(career: Dictionary) -> void:
	if bool(career.get("nickname_pack_v1",false)):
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
	career["nickname_pack_v1"] = true
