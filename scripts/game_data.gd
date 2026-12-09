extends RefCounted


static func fresh_career() -> Dictionary:
	return {
		"player_name": "ROOKIE",
		"elo": 650,
		"skill": 34.0,
		"matches": 0,
		"wins": 0,
		"losses": 0,
		"streak": 0,
		"day": 1,
		"live_faceit": {},
		"faceit_accounts": {},
		"aim_hub": {},
		"faceit_moderation": {},
		"account_buyers_initialized": false,
		"living_world": {},
		"history": [],
		"faceit_players": [],
		"faceit_history": [],
		"last_match": {},
		"stats_totals": {},
		"map_stats": {},
		"match_archive": [],
		"peak_elo": 650,
		"pro_career": {},
		"faceit_social": {},
		"faceit_season": {},
		"tournaments": {},
		"single_region_migrated": false,
		"preferred_role": "ENTRY",
		"role_skills": {},
		"role_matches": {},
		"condition": {}
	}


static func tier_for_elo(elo: int) -> String:
	if elo >= 2100:
		return "T1"
	if elo >= 1750:
		return "T2"
	if elo >= 1400:
		return "T3"
	if elo >= 1000:
		return "SEMI-PRO"
	return "ROOKIE"


static func next_target(elo: int) -> Dictionary:
	if elo < 1400:
		return {"tier": "T3", "elo": 1400, "floor": 650}
	if elo < 1750:
		return {"tier": "T2", "elo": 1750, "floor": 1400}
	if elo < 2100:
		return {"tier": "T1", "elo": 2100, "floor": 1750}
	return {"tier": "T1", "elo": 2100, "floor": 2100}


static func scene_rosters() -> Array[Dictionary]:
	return [
		{
			"tier": "T3",
			"threshold": 1400,
			"subtitle": "CHALLENGER CIRCUIT",
			"teams": [
				{"name": "POLAR CIRCUIT", "tag": "POL", "rating": 78, "star": "sable", "players": ["sable", "m1st", "kairo", "wisp", "nori"]},
				{"name": "LOWBUY CLUB", "tag": "LBC", "rating": 75, "star": "m1st", "players": ["m1st", "sora", "daze", "orbit", "moss"]},
				{"name": "NORTHSTAR", "tag": "NTH", "rating": 73, "star": "kairo", "players": ["kairo", "nexx", "luma", "juno", "rask"]}
			]
		},
		{
			"tier": "T2",
			"threshold": 1750,
			"subtitle": "ADVANCED LEAGUE",
			"teams": [
				{"name": "VANTA", "tag": "VNT", "rating": 86, "star": "shiro", "players": ["shiro", "riven", "nex", "frost", "kova"]},
				{"name": "COLDFRONT", "tag": "CDF", "rating": 84, "star": "riven", "players": ["riven", "mori", "vexx", "taro", "lynx"]},
				{"name": "ZERO HOUR", "tag": "ZHR", "rating": 82, "star": "nex", "players": ["nex", "drift", "saku", "volt", "onyx"]}
			]
		},
		{
			"tier": "T1",
			"threshold": 2100,
			"subtitle": "PREMIER STAGE",
			"teams": [
				{"name": "NOVA PROTOCOL", "tag": "NVP", "rating": 96, "star": "kaizen", "players": ["kaizen", "vanta", "synn", "reign", "atlas"]},
				{"name": "AURORA FIVE", "tag": "AUR", "rating": 94, "star": "vega", "players": ["vega", "fable", "kaze", "rune", "sol"]},
				{"name": "VERTEX", "tag": "VRX", "rating": 92, "star": "zero", "players": ["zero", "mira", "kyro", "dusk", "ace"]}
			]
		}
	]
