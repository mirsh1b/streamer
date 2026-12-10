extends SceneTree
const Daily = preload("res://scripts/mode_daily_stats.gd")

func _initialize() -> void:
	call_deferred("_run")

# Exact prior implementation, kept here as a parity oracle.
func _legacy_bucket(state: Dictionary,id: String,day: int) -> Dictionary:
	if not state.get("profile_days") is Dictionary: state["profile_days"]={}
	var ledger: Dictionary=state["profile_days"]
	var book: Dictionary=ledger.get(id,{"since":day,"last":-1,"days":{}})
	var days: Dictionary=book["days"]
	if int(book["last"])!=day:
		for key in days.keys():
			if int(key)<day-Daily.DAYS+1: days.erase(key)
		book["last"]=day
	var key := str(day)
	var entry: Dictionary=days.get(key,{})
	days[key]=entry
	ledger[id]=book
	return entry

func _same(a: Dictionary,b: Dictionary) -> bool:
	var copy := a.duplicate(true)
	for book in copy.get("profile_days",{}).values(): book.erase("_retention_checked_day")
	return copy==b

func _run() -> void:
	var fixture := {"profile_days":{"legacy":{"since":1,"last":365,"days":{}},"odd":{"since":1,"last":365,"days":{"001":{"played":3},"00365":{"played":2},"garbage":{"played":1},365:{"played":4},"365":{"played":8}}}}}
	for day in range(1,366): fixture["profile_days"]["legacy"]["days"][str(day)]={"played":day}
	var actual := fixture.duplicate(true)
	var expected := fixture.duplicate(true)
	var schedule := [365,366,366,367,400,399,40,400,401,800,801,802,9999,10000]
	for id in ["new","legacy","odd"]:
		for day in schedule:
			var a := Daily.bucket(actual,id,day)
			var b := _legacy_bucket(expected,id,day)
			a["played"]=int(a.get("played",0))+1
			b["played"]=int(b.get("played",0))+1
			assert(_same(actual,expected),"Retention mismatch for %s on day %d"%[id,day])
	# Check persistent marker across JSON save/load and long gaps.
	actual=JSON.parse_string(JSON.stringify(actual))
	expected=JSON.parse_string(JSON.stringify(expected))
	for day in [10001,10001,9650,10002,10200,11000]:
		Daily.bucket(actual,"legacy",day)["verified"]=true
		_legacy_bucket(expected,"legacy",day)["verified"]=true
		assert(_same(actual,expected))
	# The actual DM, duel and cup writers still preserve counts and exact windows.
	var stats := {}
	Daily.dm(stats,"you",1,"RIFLE",[5,3,2],15)
	Daily.dm(stats,"you",1,"RIFLE",[2,1,1],10)
	Daily.dm_best(stats,"you",1,{"k":7,"d":4})
	Daily.duel(stats,"you",366,"AWP",true,1234)
	Daily.cup(stats,"you",366,true,25)
	var report := Daily.report(stats,"you",366,365)
	assert(not report["days"].has("1") and report["days"]["366"]["wins"]==1 and report["days"]["366"]["prize"]==25)
	print("PASS: exact legacy retention parity, old/malformed keys, late entries, save/load, DM/duel/cup counts")
	quit()
