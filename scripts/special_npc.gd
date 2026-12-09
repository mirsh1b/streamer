extends RefCounted
# Fictional gameplay interpretation, not a biography or a statement about
# any real person's current skill, behavior, health, age or FACEIT account.
const ID := "npc_900130"
const NAME := "EvilArthas"
const START_ELO := 650
const AGE := 30
const POTENTIAL := 94.0
const START := [94.0,92.0,91.0,90.0,94.0,95.0,93.0,85.0,62.0,94.0]
const CAPS := [95.0,94.0,93.0,91.0,95.0,96.0,95.0,88.0,66.0,95.0]
const REMARK := "EVILARTHAS_WIN"

static func is_identity(id: String) -> bool:
	return id==ID

static func remark(language: String) -> String:
	return "Чета изи не почувствовал" if language=="ru" else "Kinda easy, didn't even feel it."

# A real connection can earn a rare exception to his preference for solo queue.
static func party_factor(trust: float, tension: float) -> float:
	return clampf(0.10+maxf(0.0,trust-55.0)*0.012-tension*0.003,0.04,0.64)
