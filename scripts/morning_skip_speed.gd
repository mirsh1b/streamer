extends RefCounted

const SPEEDS := [1.0,2.0,3.0]
const STEP_INTERVAL := 0.05


static func wait_seconds(speed: float, pacing_scale: float, elapsed_usec: int) -> float:
	var safe_speed := speed if speed in SPEEDS else 1.0
	var interval := STEP_INTERVAL * maxf(0.05,pacing_scale) / safe_speed
	return maxf(0.0,interval-float(maxi(0,elapsed_usec))/1000000.0)
