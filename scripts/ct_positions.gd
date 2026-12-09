extends RefCounted

# Situational CT position modifiers, shared by live and synchronous matches.
# These are duel-power points and relative contact weights, not kill chances.
const VERSION := 1
const TYPES := {
	"MIRAGE":{"A ANCHOR":"HOLD","CONNECTOR":"CONTEST","WINDOW":"LONG","SHORT":"ROTATE","B ANCHOR":"CLOSE"},
	"INFERNO":{"A PIT":"HOLD","A SITE":"ROTATE","ARCH":"LONG","BANANA":"CONTEST","B SITE":"CLOSE"},
	"ANCIENT":{"A SITE":"HOLD","MID":"CONTEST","DONUT":"ROTATE","CAVE":"CLOSE","B SITE":"LONG"},
	"NUKE":{"A SITE":"HOLD","RAMP":"CONTEST","OUTSIDE":"LONG","SECRET":"ROTATE","B SITE":"CLOSE"},
	"ANUBIS":{"A SITE":"HOLD","MID":"CONTEST","CANAL":"LONG","CONNECTOR":"ROTATE","B SITE":"CLOSE"}
}
const POWER := {"LONG":[3.0,1.0,-2.0],"CONTEST":[2.0,1.0,-2.0],"ROTATE":[-2.0,3.0,3.0],"HOLD":[-1.0,1.0,4.0],"CLOSE":[1.0,2.0,0.0]}
const WEAPON := {"LONG":{"AWP":3.0,"SMG":-2.0,"PISTOL":-1.0},"CONTEST":{"RIFLE":1.0,"SMG":1.0,"AWP":-1.0},"ROTATE":{"RIFLE":1.0},"HOLD":{"RIFLE":1.0,"SMG":1.0},"CLOSE":{"SMG":3.0,"RIFLE":1.0,"AWP":-3.0,"PISTOL":1.0}}
const CONTACT := {"LONG":[1.15,1.0,0.82],"CONTEST":[1.27,0.95,0.85],"ROTATE":[0.86,1.10,1.15],"HOLD":[0.82,0.95,1.20],"CLOSE":[1.05,1.15,0.98]}
const SHORT_RU := {"LONG":"AWP / старт","CONTEST":"ранние дуэли","ROTATE":"перетяжки","HOLD":"поздняя защита","CLOSE":"ближний бой"}
const SHORT_EN := {"LONG":"AWP / opening","CONTEST":"early duels","ROTATE":"rotations","HOLD":"late defense","CLOSE":"close fights"}
const HINT_RU := {"LONG":"Дальние углы: AWP и начало раунда; слабее вблизи и поздно.","CONTEST":"Больше ранних дуэлей с автоматом; выше риск ранней смерти.","ROTATE":"Сильнее в середине и конце раунда; меньше ранних контактов.","HOLD":"Меньше ранних дуэлей, сильнее поздняя защита точки.","CLOSE":"Ближние дуэли: ПП и пистолеты; AWP менее эффективна."}
const HINT_EN := {"LONG":"Long angles: AWP and early fights; weaker late or up close.","CONTEST":"More early rifle fights; greater early death exposure.","ROTATE":"Stronger mid/late round; fewer opening contacts.","HOLD":"Fewer opening fights; stronger late site defense.","CLOSE":"Close fights favor SMGs and pistols; AWP is weaker."}
const ROLE_RU := {"ENTRY":"Ранние дуэли, выше риск","AWP":"Дальние дуэли с AWP","SUPPORT":"Гранаты и ассисты","RIFLER":"Дуэли с автоматом","IGL":"Бонус координации команды"}
const ROLE_EN := {"ENTRY":"Early fights, higher risk","AWP":"Long AWP duels","SUPPORT":"Utility and assists","RIFLER":"Rifle duels","IGL":"Team coordination bonus"}

static func kind(map_name: String,position: String) -> String:
	return str(TYPES.get(map_name.to_upper(),{}).get(position.to_upper(),""))

static func phase(step: int) -> int:
	return 0 if step<3 else (1 if step<4 else 2)

static func power(type: String,step: int,weapon: String,ct: bool) -> float:
	if not ct or not POWER.has(type): return 0.0
	return float(POWER[type][phase(step)])+float(WEAPON[type].get(weapon,0.0))

static func contact(type: String,step: int,ct: bool) -> float:
	return float(CONTACT[type][phase(step)]) if ct and CONTACT.has(type) else 1.0

static func short_hint(map_name: String,position: String,ru: bool) -> String:
	return str((SHORT_RU if ru else SHORT_EN).get(kind(map_name,position),""))

static func hint(map_name: String,position: String,ru: bool) -> String:
	return str((HINT_RU if ru else HINT_EN).get(kind(map_name,position),""))

static func role_hint(role: String,ru: bool) -> String:
	return str((ROLE_RU if ru else ROLE_EN).get(role,""))
