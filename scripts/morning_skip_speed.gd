extends RefCounted

const MAXIMUM := 0.0 # Sentinel: no artificial pacing delay, not a numeric multiplier.
const SPEEDS := [1.0,3.0,MAXIMUM]
const STEP_INTERVAL := 0.05


static func caption(speed: float) -> String:
	return "×MAX" if speed==MAXIMUM else "×%d"%int(speed)


static func wait_seconds(speed: float, pacing_scale: float, elapsed_usec: int) -> float:
	if speed==MAXIMUM: return 0.0
	var safe_speed := speed if speed in SPEEDS else 1.0
	var interval := STEP_INTERVAL * maxf(0.05,pacing_scale) / safe_speed
	return maxf(0.0,interval-float(maxi(0,elapsed_usec))/1000000.0)


# Catch up to completed world time without ever predicting unprocessed events.
# Visual motion has no timers, saves or gameplay side effects.
static func display_step(shown: float, committed: int, delta: float, speed: float) -> float:
	var target := float(committed)
	if shown>=target: return target
	var safe_speed := speed if speed in SPEEDS else 1.0
	var gap := target-shown
	var rate := maxf(60.0,gap*10.0)*(6.0 if speed==MAXIMUM else safe_speed)
	var next := move_toward(shown,target,rate*maxf(0.0,delta))
	return target if target-next<0.5 else next
