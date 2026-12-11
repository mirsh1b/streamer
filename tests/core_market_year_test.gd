extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Market = preload("res://scripts/club_market.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var c: Dictionary
	if args.is_empty():
		c = Data.fresh_career()
		World.ensure_world(c)
	else:
		c = FileAccess.open(args[0],FileAccess.READ).get_var()
	var start := int(c["day"])
	var state := Market.state(c)
	var samples: Array[int] = []
	var total := Time.get_ticks_usec()
	for day in range(start+1,start+366):
		c["day"] = day
		var t := Time.get_ticks_usec()
		Market.advance(c,day)
		samples.append(Time.get_ticks_usec()-t)
		var used := {}
		for club in state["clubs"].values():
			assert(club["roster"].size()>=5)
			for d in club["roster"]:
				assert(not used.has(d["id"]))
				used[d["id"]] = true
		assert(int(state["last_day"])==day)
		if (day-start)%30==0: print("MARKET_DAY ",day-start," clubs=",state["clubs"].size()," occupied=",used.size())
		Report.day(day-start,365,{"clubs":state["clubs"].size(),"occupied":used.size(),"elapsed_us":samples[-1]})
	samples.sort()
	print("MARKET_YEAR days=365 total_us=%d p95_us=%d max_us=%d" % [Time.get_ticks_usec()-total,samples[floori(float(samples.size()-1)*0.95)],samples[-1]])
	print("PASS isolated 365-day market and payroll profile (no LIVE matches)")
	quit()
