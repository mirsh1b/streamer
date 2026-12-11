extends RefCounted
# Public audience reference, researched 2026-12-11. Rounded observations
# from recent indexed sources, NOT live figures or paid Twitch subs.
# Stable roster IDs survive nickname changes. Negative means unverified,
# never zero followers. Different platforms are NOT added together.
const CHECKED := "2026-12-11"
const DATA = {
	"npc_900000": ["StRoGo",2370000,"Twitch","https://www.twitchmetrics.net/c/233741947-strogo"],
	"npc_900001": ["m3wsu",360000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900002": ["deko",806000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900003": ["ct0m",581000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900004": ["auNkeRe",793000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900005": ["kelieN",145000,"Twitch","https://streamscharts.com/channels/keliencs"],
	"npc_900006": ["kise",-1,"",""],
	"npc_900007": ["STANISLAW9",172000,"Twitch","https://ucuzagb.com/en/twitch/stanislaw9"],
	"npc_900008": ["des0ut",645000,"Twitch","https://uppsocial.org/creators/twitch/a-z/"],
	"npc_900009": ["karavay46",636000,"Twitch","https://ucuzagb.com/twitch/karavay46"],
	"npc_900010": ["buster",5400000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900011": ["Evelone",2640000,"Twitch","https://streamscharts.com/channels/evelone2004"],
	"npc_900012": ["Shadowkek",1400000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900013": ["Mokrivskyi",1310000,"Twitch","https://streamerradar.com/streamers/twitch/mokrivskyi"],
	"npc_900014": ["OverDrive",239000,"Twitch","https://castaccord.com/stats/twitch/overdrivezzz"],
	"npc_900015": ["Vodkaskndr",89000,"Twitch","https://streamscharts.com/channels/vodkaskndr/live"],
	"npc_900016": ["Skillz0r",445000,"Twitch","https://streamscharts.com/top-channels?game=just-chatting&lang=ru&partner=only_affiliates&platform=twitch&sortBy=followers"],
	"npc_900017": ["Forzorezor",179000,"Twitch","https://streamscharts.com/channels/forz9r"],
	"npc_900018": ["skywhywalker",1400000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900019": ["tried",289000,"Twitch","https://streamscharts.com/channels/hypetried"],
	"npc_900020": ["PCH3LK1N",584000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900021": ["Recrent",2040000,"Twitch","https://streamscharts.com/channels/recrent"],
	"npc_900022": ["sl4m",572000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900023": ["DangerLyoha",1780000,"Twitch","https://www.twitchmetrics.net/c/402093335-dangerlyoha"],
	"npc_900024": ["DmitryLixxx",2000000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900025": ["headmashin1e",-1,"",""],
	"npc_900026": ["baz",327000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900027": ["LE4Rcs",12400,"Twitch","https://castaccord.com/stats/twitch/le4rcs"],
	"npc_900028": ["Quickhuntik",395000,"Twitch","https://castaccord.com/ru/stats/twitch/quickhuntik"],
	"npc_900029": ["ByOwl",754000,"Twitch","https://www.twitchmetrics.net/c/47966045-by_owl"],
	"npc_900030": ["Shoke",206000,"Twitch","https://streamerradar.com/streamers/twitch/shoke"],
	"npc_900031": ["Renatko",551000,"Twitch","https://streamscharts.com/channels/renatko"],
	"npc_900032": ["Baby Melo",100000,"Twitch","https://ucuzagb.com/en/twitch/babymelo_22"],
	"npc_900033": ["CS2NEWS",19000,"Twitch","https://streammetrix.com/channels/tw/step_csgonews"],
	"npc_900034": ["swetsi",7200,"Twitch","https://castaccord.com/ru/stats/twitch/swetsi7"],
	"npc_900035": ["Solo",369000,"Twitch","https://ucuzagb.com/en/twitch/solo"],
	"npc_900036": ["Nix",1300000,"Twitch","https://www.twitchmetrics.net/c/67708794-nix"],
	"npc_900037": ["yariksupra",15800,"Twitch","https://castaccord.com/stats/twitch/yariksupra"],
	"npc_900038": ["risenHAHA",112000,"Twitch","https://ucuzagb.com/en/twitch/risenhaha"],
	"npc_900039": ["fiveskill",192000,"Twitch","https://ucuzagb.com/en/twitch/fiveskill"],
	"npc_900040": ["D9D9VOLODYA",60700,"Twitch","https://castaccord.com/ru/stats/twitch/d9d9volodya111"],
	"npc_900041": ["Karat22",-1,"",""],
	"npc_900042": ["GUACAMOLEMOLLY",597000,"Twitch","https://streamscharts.com/channels/guacamolemolly"],
	"npc_900043": ["airscape",88000,"Twitch","https://castaccord.com/stats/twitch/airscape"],
	"npc_900044": ["mbaype",15100,"Telegram","https://t.me/s/mbaype00?before=936"],
	"npc_900045": ["SEREGA PIRAT",496000,"Twitch","https://castaccord.com/stats/twitch/serega_pirat"],
	"npc_900046": ["RachelR",412000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900047": ["Dadte",30100,"Twitch","https://streamersbase.ru/streamers/dadte"],
	"npc_900048": ["FpSSS",84200,"Twitch","https://ndbx.top/ru/twitch/fpssssssssssssssssssss"],
	"npc_900049": ["YUNGWAY",24600,"Twitch","https://castaccord.com/ru/stats/twitch/yungwayting"],
	"npc_900050": ["Cooman",446000,"Twitch","https://ucuzagb.com/en/twitch/justcooman"],
	"npc_900051": ["Bulah",72700,"Telegram","https://t.me/markbulahmoney"],
	"npc_900052": ["leva2k",567000,"Twitch","https://www.twitchmetrics.net/c/162757011-leva2k"],
	"npc_900053": ["Ufenok77",-1,"",""],
	"npc_900054": ["relax",145000,"Twitch","https://streamscharts.com/channels/relaxcis"],
	"npc_900055": ["dyrachyo",534000,"Twitch","https://castaccord.com/stats/twitch/dyrachyo"],
	"npc_900056": ["Stariy bog",849000,"Twitch","https://castaccord.com/stats/twitch/stariy_bog"],
	"npc_900057": ["kuertov",340000,"Twitch","https://streammetrix.com/channels/tw/kuertov"],
	"npc_900058": ["Jamside",365000,"Twitch","https://castaccord.com/stats/twitch/jamside"],
	"npc_900059": ["rostikfacekid",1160000,"Twitch","https://www.twitchmetrics.net/c/711044449-rostikfacekid"],
	"npc_900130": ["EvilArthas",100400,"Kick","https://kick.com/Arthas"],
	"npc_900139": ["shroud",11280000,"Twitch","https://streamscharts.com/teams/loadedllc/channels"],
	"npc_900141": ["bratishkinoff",3850000,"Twitch","https://www.twitchmetrics.net/c/99899949-bratishkinoff"],
	"npc_900142": ["fANDER",504000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900143": ["Jerry",135000,"Twitch","https://ucuzagb.com/en/twitch/jerry256cs2"],
	"npc_900144": ["WorldEdit",73600,"Twitch","https://ucuzagb.com/en/twitch/worldedit"],
	"npc_900145": ["NS",790000,"Twitch","https://www.twitchmetrics.net/c/42316376-just_ns"],
	"npc_900146": ["summit1g",6420000,"Twitch","https://streamscharts.com/top-channels?game=wardogs"],
	"npc_900147": ["launders",174000,"YouTube","https://tubeai.app/youtube/channels/launders"],
	"npc_900148": ["WarOwl",1430000,"YouTube","https://www.bestyoutuber.com/creator/thewarowl"],
	"npc_900149": ["m0E",895000,"Twitch","https://www.followercharts.com/games/twitch/counter-strike"],
	"npc_900150": ["FURIOUSSS",525000,"Twitch","https://ucuzagb.com/en/twitch/furi"]
}

# Fictional starting audiences only; never presented as real channel counts.
# Keep the raw public reference at -1 until an actual source is available.
const GAME_ESTIMATES = {"npc_900006":2500,"npc_900025":6500,"npc_900041":12000,"npc_900053":15000}

static func estimated(id: String) -> bool:
	return GAME_ESTIMATES.has(id) and int(DATA[id][1])<0

static func count(id: String) -> int:
	var data := entry(id)
	if data.is_empty(): return -1
	return int(GAME_ESTIMATES.get(id,-1)) if int(data[1])<0 else int(data[1])

static func platform(id: String) -> String:
	var data := entry(id)
	return "" if data.is_empty() else ("GAME" if estimated(id) else str(data[2]))

static func tint(id: String) -> Color:
	match platform(id):
		"Twitch": return Color("#b69aff")
		"Kick": return Color("#7de68a")
		"YouTube": return Color("#ff8b89")
		"Telegram": return Color("#65cfff")
		_: return Color("#e5ba73")

static func entry(id: String) -> Array:
	return DATA.get(id,[])

static func compact(count: int,ru: bool) -> String:
	if count<0: return "—"
	if count>=1000000:
		return ("%0.2f"% (float(count)/1000000.0)).replace(".","," if ru else ".")+" "+("млн" if ru else "M")
	if count>=1000:
		return ("%0.1f"%(float(count)/1000.0)).replace(".","," if ru else ".")+" "+("тыс." if ru else "K")
	return str(count)

static func caption(id: String,ru: bool) -> String:
	var data := entry(id)
	if data.is_empty(): return ""
	if estimated(id): return "≈ "+compact(count(id),ru)+" · "+("игровая оценка" if ru else "game estimate")
	if int(data[1])<0: return "Аудитория не подтверждена" if ru else "Audience unverified"
	return "≈ "+compact(int(data[1]),ru)+" · "+str(data[2])

static func tooltip(id: String,ru: bool) -> String:
	var data := entry(id)
	if data.is_empty(): return ""
	if estimated(id): return "Вымышленная стартовая аудитория для игры. Реальное число не подтверждено." if ru else "Fictional starting audience for gameplay. Real count unverified."
	if int(data[1])<0: return "Нет надёжной публичной цифры; не считается нулём." if ru else "No reliable public count; not zero."
	return (("Ориентир аудитории, проверено "+CHECKED+". Не платные подписки.\n") if ru else ("Public audience reference, checked "+CHECKED+". Not paid subscriptions.\n"))+str(data[3])

static func rows() -> Array:
	var result: Array=[]
	for id in DATA:
		var data: Array=DATA[id]
		result.append({"id":str(id),"name":str(data[0]),"count":count(str(id)),"platform":platform(str(id)),"estimated":estimated(str(id))})
	result.sort_custom(func(a,b):
		if bool(a["estimated"])!=bool(b["estimated"]): return not bool(a["estimated"])
		if int(a["count"])!=int(b["count"]): return int(a["count"])>int(b["count"])
		return str(a["name"]).nocasecmp_to(str(b["name"]))<0)
	return result
