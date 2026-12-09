extends RefCounted

# Pure calculations, independent of the career and match state.
const WEIGHTS = {
	"PISTOL":{"aim":0.21,"reaction":0.13,"crosshair":0.10,"movement":0.09,"spray":0.02},
	"SMG":{"aim":0.12,"reaction":0.10,"crosshair":0.07,"movement":0.16,"spray":0.10},
	"RIFLE":{"aim":0.16,"reaction":0.09,"crosshair":0.10,"movement":0.07,"spray":0.13},
	"AWP":{"aim":0.16,"reaction":0.19,"crosshair":0.13,"movement":0.06,"spray":0.01}
}

static func mechanical(a: Dictionary, weapon: String) -> float:
	var weights: Dictionary = WEIGHTS.get(weapon,WEIGHTS["RIFLE"])
	var power := 0.0
	for key in weights:
		power += float(a.get(key,34.0))*float(weights[key])
	return power

static func decision(a: Dictionary, step: int, ct: bool) -> float:
	return float(a.get("game_sense",34.0))*0.065 + float(a.get("positioning",34.0))*(0.085 if ct else 0.055) + float(a.get("utility",34.0))*0.025 + float(a.get("communication",34.0))*0.025 + (float(a.get("game_sense",34.0))*0.03 if step>=4 else 0.0)

static func contact_weight(role: String, step: int, ct: bool, tactic: String) -> float:
	var weight := 1.0
	match role:
		"ENTRY": weight = 1.50 if step<3 and not ct else 1.05
		"AWP": weight = 1.20 if step<3 and ct else 0.88
		"SUPPORT": weight = 0.72 if step<3 else 1.10
		"RIFLER": weight = 1.12
		"IGL": weight = 0.85
	if tactic=="FAST" and role=="ENTRY":
		weight *= 1.15
	return weight

static func trade_chance(cohesion: float, communication: float, remaining: int) -> float:
	return clampf((0.07+cohesion*0.17+communication*0.0015)*minf(1.0,float(remaining)/3.0),0.03,0.42)

static func headshot_chance(a: Dictionary, weapon: String, condition: float) -> float:
	if weapon=="AWP":
		return clampf(0.06+float(a.get("aim",34.0))*0.001+condition*0.0007,0.03,0.22)
	return clampf(0.18+float(a.get("aim",34.0))*0.003+float(a.get("crosshair",34.0))*0.0018+condition*0.0015,0.12,0.75)

static func duel_chance(first: float, second: float, numbers: float) -> float:
	return clampf(0.5+(first-second)/155.0+numbers*0.025,0.18,0.82)
