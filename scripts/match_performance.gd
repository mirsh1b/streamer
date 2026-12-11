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

# Probability that a registered kill is a headshot, not shot accuracy.
# AWP kills are predominantly torso shots; pistol/rifle kills can still be HS.
static func headshot_chance(a: Dictionary, weapon: String, condition: float) -> float:
	var aim := clampf(float(a.get("aim",34.0)),0.0,100.0)
	var crosshair := clampf(float(a.get("crosshair",34.0)),0.0,100.0)
	var form := clampf(condition,-60.0,35.0)
	match weapon:
		"AWP":
			return clampf(0.012+aim*0.00035+crosshair*0.00018+form*0.0003,0.01,0.08)
		"PISTOL":
			return clampf(0.24+aim*0.0028+crosshair*0.0018+form*0.0015,0.18,0.73)
		"SMG":
			return clampf(0.14+aim*0.0021+crosshair*0.0014+form*0.0015,0.10,0.55)
		_:
			return clampf(0.18+aim*0.0028+crosshair*0.0016+form*0.0015,0.12,0.67)

# Legacy aggregate results lack weapon events. Estimate a role-specific weapon mix
# only for newly reconstructed entries, never rewrite recorded historical kills.
static func aggregate_headshot_chance(profile: Dictionary) -> float:
	var base := float(profile.get("skill",34.0))
	var attributes: Dictionary = profile.get("development",{}).get("attributes",{"aim":base,"crosshair":base})
	var role := str(profile.get("role",profile.get("preferred_role","RIFLER")))
	var awp_share := 0.50 if role=="AWP" else 0.0
	return awp_share*headshot_chance(attributes,"AWP",0.0) + (0.75-awp_share)*headshot_chance(attributes,"RIFLE",0.0) + 0.15*headshot_chance(attributes,"PISTOL",0.0) + 0.10*headshot_chance(attributes,"SMG",0.0)

static func aggregate_headshots(profile: Dictionary, kills: int, rng: RandomNumberGenerator) -> int:
	var chance := aggregate_headshot_chance(profile)
	var count := 0
	for i in range(maxi(0,kills)):
		count += int(rng.randf()<chance)
	return count

static func duel_chance(first: float, second: float, numbers: float) -> float:
	return clampf(1.0/(1.0+exp(-clampf((first-second)/30.0+numbers*0.10,-8.0,8.0))),0.04,0.96)

# Legacy map-day shock. Keep this exact calculation for frozen models 1..5.
# In-progress LIVE rooms replay from their saved seed and model version.
static func match_variation(rng: RandomNumberGenerator, consistency: float) -> float:
	var roll := rng.randfn(0.0,1.0)
	var tail := signf(roll)*pow(maxf(0.0,absf(roll)-1.0),1.6)*12.0
	var stability := lerpf(1.25,0.85,clampf(consistency/100.0,0.0,1.0))
	return clampf((roll*8.0+tail)*stability,-36.0,36.0)

const LOW_VARIANCE_VERSION := 6
const LOW_VARIANCE_LIMIT := 3.0

# New maps have only a small, zero-centered execution fluctuation. Actual
# readiness (sleep, form, fatigue, motivation, practice and tilt) is already
# modeled elsewhere. No heavy-tailed per-map skill lottery, and no identity
# or controller-dependent coefficients. Retain one randfn draw per player.
static func map_variation(rng: RandomNumberGenerator, consistency: float, style: String, model: int) -> float:
	if model<LOW_VARIANCE_VERSION:
		return clampf(match_variation(rng,consistency)*style_variation(style),-42.0,42.0)
	var stability := lerpf(1.25,0.85,clampf(consistency/100.0,0.0,1.0))
	return clampf(rng.randfn(0.0,1.0)*stability*style_variation(style),-LOW_VARIANCE_LIMIT,LOW_VARIANCE_LIMIT)

# Hot/cold players also take more/fewer fights, while their assigned role
# retains its own contact weight. Never invent kills outside the round ledger.
static func match_contact_multiplier(variation: float) -> float:
	return clampf(1.0+variation*0.011+maxf(0.0,variation-24.0)*0.025,0.78,1.70)

# A style describes risk and fight selection, not an automatic stat bonus.
# Signatures belong to the development snapshot, so alternate accounts inherit them.
const STYLES := ["AGGRESSIVE", "PRECISION_AWP", "COMPLETE", "RIFLE_PRECISION", "POSITIONAL", "TEAM_SUPPORT", "TACTICIAN"]

static func playing_style(data: Dictionary, preferred_role: String) -> String:
	var explicit := str(data.get("playing_style",""))
	if explicit in STYLES:
		return explicit
	match str(data.get("signature_style","")):
		"Entry prodigy": return "AGGRESSIVE"
		"Fast AWP": return "PRECISION_AWP"
		"Complete player": return "COMPLETE"
		"Rifle precision": return "RIFLE_PRECISION"
		"Positioning specialist": return "POSITIONAL"
	return str({"ENTRY":"AGGRESSIVE","AWP":"PRECISION_AWP","RIFLER":"RIFLE_PRECISION","SUPPORT":"TEAM_SUPPORT","IGL":"TACTICIAN"}.get(preferred_role,"COMPLETE"))

static func style_contacts(style: String, step: int, weapon: String) -> float:
	match style:
		"AGGRESSIVE": return 1.38 if step<3 else 1.22
		"PRECISION_AWP": return 0.83 if weapon=="AWP" else 0.89
		"POSITIONAL": return 0.85 if step<3 else 1.02
		"TEAM_SUPPORT": return 0.86 if step<3 else 1.03
		"TACTICIAN": return 0.93
	return 1.0

static func style_power(style: String, step: int, weapon: String) -> float:
	match style:
		"AGGRESSIVE": return 2.0 if step<3 else -1.0
		"PRECISION_AWP": return 6.0 if weapon=="AWP" else 0.0
		"RIFLE_PRECISION": return 2.0 if weapon=="RIFLE" else 0.0
		"POSITIONAL": return 2.0 if step>=3 else 0.0
	return 0.0

static func style_variation(style: String) -> float:
	match style:
		"AGGRESSIVE": return 1.10
		"PRECISION_AWP": return 0.85
		"POSITIONAL": return 0.90
		"COMPLETE": return 0.92
	return 1.0

# A trade is a preferential encounter, not a guaranteed kill. Strong players
# can win the follow-up, and a cautious player is less exposed to immediate trades.
static func trade_exposure(style: String) -> float:
	match style:
		"AGGRESSIVE": return 1.12
		"PRECISION_AWP", "POSITIONAL": return 0.76
	return 1.0

static func style_label(style: String, russian: bool) -> String:
	var names := {"AGGRESSIVE":["Aggressive entry","Агрессивный энтри"],"PRECISION_AWP":["Precision sniper","Точный снайпер"],"COMPLETE":["Complete player","Универсал"],"RIFLE_PRECISION":["Rifle precision","Винтовочный специалист"],"POSITIONAL":["Positional player","Позиционный игрок"],"TEAM_SUPPORT":["Team support","Командный саппорт"],"TACTICIAN":["Tactician","Тактик"]}
	return str(names.get(style,["Unknown","Не определён"])[1 if russian else 0])
