extends RefCounted

# Fictional game-balance references for already established pros. No name-based
# combat multiplier or Elo grant. All subsequent improvement uses normal XP.
const PROFILES = {
	"npc_0030":{"potential":99,"caps":[100,100,100,100,100,99,99,99,99,100],"start":[99,99,99,99,98,96,95,93,91,97]},
	"npc_0031":{"potential":98.8,"caps":[100,100,96,99,100,98,99,97,96,100],"start":[99,99,94,98,99,96,97,93,91,98]},
	"npc_0035":{"potential":99,"caps":[100,99,99,98,100,100,100,98,98,100],"start":[98,98,96,96,98,99,98,95,94,99]},
	"npc_0039":{"potential":95.5,"caps":[100,96,100,94,99,95,95,91,90,96],"start":[98,94,99,91,97,92,92,87,86,94]},
	"npc_0040":{"potential":95.8,"caps":[98,96,96,94,99,99,100,96,92,99],"start":[95,93,93,91,97,97,98,93,88,97]},
	"npc_0017":{"potential":95.4,"caps":[98,99,90,94,99,98,99,92,91,98],"start":[95,97,87,91,96,95,96,89,87,95]},
	"npc_0018":{"potential":94.6,"caps":[98,99,89,96,98,94,95,90,89,98],"start":[95,97,86,93,96,91,92,87,85,95]},
	"npc_0019":{"potential":94.2,"caps":[98,95,99,94,100,94,94,90,90,96],"start":[95,92,97,91,98,91,91,87,86,93]},
	"npc_0025":{"potential":94,"caps":[98,94,98,93,99,95,96,91,91,97],"start":[95,91,95,90,97,92,93,88,87,94]},
	"npc_0032":{"potential":94.4,"caps":[98,99,96,99,98,94,93,91,90,94],"start":[95,96,93,97,95,91,90,88,87,91]},
	"npc_0033":{"potential":94.5,"caps":[98,96,98,94,99,96,96,92,91,97],"start":[95,93,95,91,97,93,93,89,88,94]},
	"npc_0034":{"potential":94.1,"caps":[97,94,98,93,98,97,97,93,92,96],"start":[94,91,95,90,96,94,94,90,89,93]},
	"npc_0038":{"potential":94.8,"caps":[99,96,99,95,100,96,96,94,93,97],"start":[96,93,96,92,98,93,93,91,90,94]}
}

static func apply(data: Dictionary, identity: String, keys: Array, fresh: bool) -> void:
	if not PROFILES.has(identity) or bool(data.get("elite_ceiling_v1",false)):
		return
	var reference: Dictionary = PROFILES[identity]
	var attrs: Dictionary = data["attributes"]
	var caps: Dictionary = data["attribute_caps"]
	for i in range(keys.size()):
		var key: String = keys[i]
		caps[key] = maxf(float(reference["caps"][i]),float(attrs[key]))
		if fresh:
			attrs[key] = maxf(float(attrs[key]),float(reference["start"][i]))
	var earned := 0.0
	for key in keys:
		earned += float(attrs[key])/float(keys.size())
	data["potential"] = maxf(float(reference["potential"]),earned)
	# Proven professionals need not wait for a generic rookie age ceiling.
	data["signature_initialized_v3"] = true
	data["elite_ceiling_v1"] = true
