extends RefCounted

# Lightweight shared role selector: safe to load even in the main menu.
const ROLES = ["ENTRY", "AWP", "SUPPORT", "RIFLER", "IGL"]
const LABELS_RU = {"ENTRY":"Энтри-фраггер", "AWP":"Снайпер", "SUPPORT":"Саппорт", "RIFLER":"Рифлер", "IGL":"Капитан"}
const LABELS_EN = {"ENTRY":"Entry fragger", "AWP":"AWP", "SUPPORT":"Support", "RIFLER":"Rifler", "IGL":"In-game leader"}
const DETAILS_RU = {"ENTRY":"Первым открывает перестрелки и создаёт пространство для команды.", "AWP":"Контролирует дальние позиции и ищет первые убийства со снайперской винтовкой.", "SUPPORT":"Помогает гранатами, флешками, разменами и командной игрой.", "RIFLER":"Универсальные дуэли с автоматом, контроль карты и размены.", "IGL":"Координирует команду, принимает тактические решения и ведёт раунды."}
const DETAILS_EN = {"ENTRY":"Opens fights and creates space for the team.", "AWP":"Controls long angles and looks for opening picks.", "SUPPORT":"Uses utility, assists and trades to help the team.", "RIFLER":"Flexible rifle duels, map control and trades.", "IGL":"Coordinates the team and calls tactical decisions."}

static func needs_choice(career: Dictionary) -> bool:
	return career.get("role_choice_confirmed", false)!=true or not str(career.get("preferred_role","")) in ROLES

static func choose(career: Dictionary, role: String) -> bool:
	if not role in ROLES: return false
	career["preferred_role"] = role
	career["role_choice_confirmed"] = true
	return true

static func title(role: String, ru: bool) -> String:
	return str((LABELS_RU if ru else LABELS_EN).get(role,role))

static func description(role: String, ru: bool) -> String:
	return str((DETAILS_RU if ru else DETAILS_EN).get(role,""))

static func picker(role: String, ru: bool) -> OptionButton:
	var option := OptionButton.new()
	option.custom_minimum_size.y = 42
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in ROLES:
		option.add_item(title(id,ru)+"  ·  "+id if ru else title(id,ru))
	option.select(maxi(0,ROLES.find(role)))
	return option

static func selected(option: OptionButton, fallback: String = "ENTRY") -> String:
	if not is_instance_valid(option) or option.selected < 0 or option.selected >= ROLES.size():
		return fallback if fallback in ROLES else "ENTRY"
	return str(ROLES[option.selected])

# UI-only role metadata; historical rows never fall back to today's profile.
static func recorded(row: Dictionary) -> String:
	var role := str(row.get("role","")).strip_edges().to_upper()
	return role if role in ROLES else "—"

static func preferred(row: Dictionary) -> String:
	var role := str(row.get("preferred_role","")).strip_edges().to_upper()
	return role if role in ROLES else "—"

static func ink(role: String) -> Color:
	match role:
		"ENTRY": return Color("#ffad76")
		"AWP": return Color("#77d7ff")
		"SUPPORT": return Color("#8ee0ad")
		"RIFLER": return Color("#b5a3ff")
		"IGL": return Color("#f0cf79")
		_: return Color("#9cb1c8")

static func hint(role: String,ru: bool,history: bool=true) -> String:
	if role not in ROLES: return "Роль не сохранена" if ru else "Role unavailable"
	return title(role,ru)+" · "+(("Роль в этом матче" if ru else "Role in this match") if history else ("Основная роль" if ru else "Preferred role"))
