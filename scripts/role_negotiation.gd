extends RefCounted

# A reaction is a behavioral state, not just a dialogue variant.
# Four independent 3-bit dispositions give 8^4 possible response vectors.
const STYLES = ["BALANCED", "SHOW SKILL", "TEAM FIRST", "FIRM"]
const REACTIONS = ["LEADS", "SUPPORTS", "ACCEPTS", "NEGOTIATES", "RELUCTANT", "FRUSTRATED", "ARGUES", "WITHDRAWS"]
const STRESS = [-1.4, -0.8, 0.0, 0.5, 1.2, 2.0, 3.2, 4.0]
const COMMITMENT = [1.0, 0.8, 0.5, 0.25, -0.2, -0.5, -0.8, -1.0]
const RELATION = [2, 2, 1, 0, 0, -1, -2, -2]
const LINES = [
	["I can call the setup.", "Let's organize the opening.", "I'll coordinate rotations."],
	["Works for me. I'll help.", "Good plan. I'll cover you.", "Let's make this work."],
	["Fine by me.", "Okay, locked.", "Ready."],
	["Can we review the setup?", "Let's agree on the trade.", "Can we swap later if needed?"],
	["Not my best spot, but okay.", "I would prefer something else.", "I'll try to fill."],
	["I'm not comfortable here.", "This isn't the setup I wanted.", "We need a better plan."],
	["I disagree with that call.", "Why are we forcing this setup?", "We should rethink these roles."],
	["I'll play, but don't expect calls.", "I'm staying out of the discussion.", "Just start the match."]
]

static func disposition(seed: int, slot: int) -> int:
	return (seed >> (3 * slot)) & 7

static func preference_weight(id: String, slot: int, context: Dictionary) -> float:
	if context.is_empty():
		return 0.0
	var affinity := float(context.get("relationships", {}).get(id, 0))
	var mood := float(disposition(int(context.get("seed", 0)), slot))
	var style := str(context.get("style", "BALANCED"))
	return clampf(mood * 1.7 - affinity * 0.4 + (4.0 if style == "TEAM FIRST" else 0.0), -5.0, 18.0)

static func evaluate(team: Array, assignments: Dictionary, positions: Dictionary, preferred_positions: Dictionary, context: Dictionary) -> Dictionary:
	var reactions := {}
	var chat: Array = []
	var vector := PackedStringArray()
	var friction := 0.0
	var commitment := 0.0
	var slot := 0
	var seed := int(context.get("seed", 0))
	var style := str(context.get("style", "BALANCED"))
	var authority := 0.0
	for member in team:
		if str(member["id"])=="you":
			authority = float(member.get("respect",0.0))
	for p in team:
		var id := str(p["id"])
		if id == "you":
			continue
		var state := disposition(seed, slot)
		slot += 1
		var role := str(assignments[id])
		var role_conflict := role != str(p["preferred_role"])
		var ct_conflict := str(positions[id]) != str(preferred_positions[id])
		var affinity := float(context.get("relationships", {}).get(id, 0))
		var personality := absi(id.hash()) % 100
		var temper := 1.3 if personality < 14 else (0.65 if personality < 48 else 0.9)
		var stress := float(STRESS[state]) + (2.5 * temper if role_conflict else -0.5) + (0.8 * temper if ct_conflict else 0.0) - affinity * 0.12
		var mastery: Dictionary = p.get("role_skills", {})
		var gap := float(mastery.get(p["preferred_role"], p["skill"])) - float(mastery.get(role, p["skill"]))
		if style == "SHOW SKILL":
			stress -= 0.9 if gap <= 3.0 else -0.5
		elif style == "TEAM FIRST":
			stress -= 1.3
		elif style == "FIRM":
			stress += 1.2 if role_conflict or ct_conflict else 0.15
		if str(context.get("backed_id", "")) == id:
			stress -= 1.6
		if p.has("respect") and (role_conflict or ct_conflict):
			stress -= clampf((authority-float(p["respect"]))*0.045,-2.5,3.5)
		stress = clampf(stress, -2.5, 8.0)
		var effort := clampf(float(COMMITMENT[state]) - stress * 0.08, -1.5, 1.5)
		var relation := clampi(int(RELATION[state]) + (1 if style == "TEAM FIRST" else 0) - int(role_conflict and stress > 3.0), -3, 3)
		reactions[id] = {"state": REACTIONS[state], "stress": stress, "commitment": effort, "relationship_delta": relation, "role_conflict": role_conflict, "ct_conflict": ct_conflict}
		vector.append(str(state))
		friction += stress
		commitment += effort
		var line: String = LINES[state][absi(("%s:%d:%s:%s" % [id, seed, role, positions[id]]).hash()) % 3]
		chat.append("%s: %s %s / CT %s." % [p["name"], line, role, positions[id]])
	return {"reactions": reactions, "signature": "-".join(vector), "friction": clampf(friction, -5.0, 24.0), "commitment": commitment / maxf(1.0, slot), "chat": chat}


# Each response remains possible, but stable personalities and past relationships
# bias how frequently the NPC starts a match in each state.
static func roll_seed(team: Array, relationships: Dictionary, rng: RandomNumberGenerator) -> int:
	var seed := 0
	var slot := 0
	var authority := 0.0
	for member in team:
		if str(member["id"])=="you":
			authority = float(member.get("respect",0.0))
	for p in team:
		var id := str(p["id"])
		if id == "you":
			continue
		var bucket := absi(id.hash()) % 100
		var weights: Array = [1, 2, 3, 3, 4, 5, 6, 3] if bucket < 14 else ([5, 6, 5, 3, 2, 1, 1, 1] if bucket < 48 else [1, 2, 5, 3, 4, 2, 1, 5])
		var affinity := float(relationships.get(id, 0))
		if p.has("respect"):
			affinity += clampf((authority-float(p["respect"]))*0.16,-12.0,12.0)
		var total := 0.0
		for i in range(8):
			weights[i] = maxf(0.25, float(weights[i]) + affinity * (3.5 - i) * 0.09)
			total += float(weights[i])
		var point := rng.randf() * total
		var selected := 7
		for i in range(8):
			point -= float(weights[i])
			if point <= 0.0:
				selected = i
				break
		seed |= selected << (slot * 3)
		slot += 1
	return seed
