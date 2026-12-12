extends RefCounted

# Public handles never use a player's FACEIT name or the simulation RNG.
# Preserve the order of both tables so older careers keep the same handles.
const ROOTS := ["Ash","Flux","Nyx","Void","Hex","Rift","Vex","Zen","Luna","Echo","Ivy","Frost","Jade","Volt","Dust","Kite","Zero","Orca","Jet","Nova","Mist","Aero","Sage","Sly","Jinx","Rook","Gold","Kuro","Onyx","Tide","Mint","Axel","Wolf","Neo","Moss","Zinc","Haze","Dusk","Blitz","Vibe","Skye","Atom","Glow","Rune","Owl","Rust","Kira","Grey","Dash","Mono","Yuki","Dawn","Mars","Apex","Koi","Noir","Ruby","Bolt","Kyro","Sora","Vega","Opal","Zed","Iris"]
const TAGS := ["Byte","Pulse","Wave","Drift","Ray","Fox","Rush","Core","Peak","Mind","Lux","Mode","Arc","Drop","Rain","Wind","Shift","Loop","Path","Sync","Stone","Beat","Moon","Storm","Link","Step","Side","Spark","Ghost","Flow","Dash","Cloud"]
const PICKS := ["NightShift","ТихийХод","PixelRush","Север","LowPing","Шторм","ClutchLab","Мираж","AfterHours","Полночь","FastLane","НаСвязи"]
const LIMIT := 18

static func npc(owner: String) -> String:
	var raw:=owner.trim_prefix("npc_")
	if not raw.is_valid_int() or not owner.begins_with("npc_"):
		return "Guest_"+owner.sha256_text().left(8)
	var serial:=int(raw)
	# Odd stride permutes each 2048-name block without collisions.
	var block:=ROOTS.size()*TAGS.size()
	var k:=posmod(serial*1493+317,block)
	var suffix:="" if serial<block else str(serial/block+1)
	return str(ROOTS[k%ROOTS.size()])+str(TAGS[k/ROOTS.size()])+suffix

static func player(c: Dictionary) -> String:
	var profile: Variant=c.get("darknet_service",{}).get("player_profile",{})
	if profile is Dictionary and not str(profile.get("nickname","")).is_empty():
		return str(profile["nickname"])
	return PICKS[0]

static func error(raw: String) -> String:
	var nick:=raw.strip_edges()
	if nick.length()<3 or nick.length()>LIMIT: return "Нужно от 3 до 18 символов."
	for ch in nick.to_lower():
		if not "abcdefghijklmnopqrstuvwxyzабвгдеёжзийклмнопрстуфхцчшщъыьэюя0123456789_-".contains(ch):
			return "Используй русские или латинские буквы, цифры, дефис и подчёркивание."
	var lower:=nick.to_lower()
	if lower in ["darknet","admin","support","system","админ","поддержка","система"] or lower.begins_with("anon_") or lower.begins_with("guest_"):
		return "Этот ник зарезервирован."
	# Reserve the NPC namespace, including future generations and retired workers.
	var base:=lower.rstrip("0123456789")
	var digits:=lower.substr(base.length())
	if digits.is_empty() or (not digits.begins_with("0") and int(digits)>=2):
		for prefix in ROOTS:
			if lower.begins_with(str(prefix).to_lower()) and base.substr(len(prefix)).capitalize() in TAGS:
				return "Этот ник занят бустером. Выбери другой."
	return ""
