extends RefCounted

# Calibrated against complete MR12 matches. Preserve component weights and
# relative performances; do not normalize each lobby to a forced average.
static func calculate(kills: float, deaths: float, assists: float, kast_fraction: float, rounds: float) -> float:
	if rounds <= 0.0:
		return 0.0
	return snappedf(clampf(0.29 + kills / rounds * 0.75 - deaths / rounds * 0.32 + assists / rounds * 0.25 + clampf(kast_fraction,0.0,1.0) * 0.45, 0.25, 2.5), 0.01)
