extends RefCounted
## Compact test-only progress records. No RNG, simulation, saves or world scans.

static func day(completed_days: int, target_days: int, metrics: Dictionary = {}) -> void:
	var record: Dictionary = metrics.duplicate()
	record["completed_days"] = completed_days
	record["target_days"] = target_days
	record["progress_pct"] = snappedf(100.0 * float(completed_days) / float(maxi(1,target_days)),0.01)
	record["process_uptime_ms"] = Time.get_ticks_msec()
	print("DAY_PROGRESS ",JSON.stringify(record))
