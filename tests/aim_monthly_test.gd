extends SceneTree
const Monthly = preload("res://scripts/aim_monthly.gd")
const Dates = preload("res://scripts/career_dates.gd")
const Data = preload("res://scripts/game_data.gd")
const Aim = preload("res://scripts/aim_hub.gd")
const Pro = preload("res://scripts/career_contract_data.gd")

static func _result(day: int,won: bool,ranked: bool=true) -> Dictionary:
	# A deterministic map fixture with a complete round timeline.
	var rounds: Array = []
	for i in range(13): rounds.append(0 if won else 1)
	for i in range(8): rounds.append(1 if won else 0)
	return {"day":day,"ranked":ranked,"our_score":13 if won else 8,"enemy_score":8 if won else 13,"rounds":rounds,"won":won}

static func verify() -> void:
	var c := Data.fresh_career()
	var month := Dates.month_bounds(int(c["day"]))
	var s := Monthly.state(c)
	assert(int(s["active"]["start"])==month.x and int(s["active"]["end"])==month.y)
	assert(Monthly.standings(s["active"]).is_empty())
	var lifetime := Aim.state(c).duplicate(true)
	c["skin_market"] = {"npc":{}}
	for i in range(6):
		c["skin_market"]["npc"]["test%d"%i] = {"balance":100,"prizes":0}
	Monthly.record(c,_result(0,true),"you","Rookie","test0","Test 0")
	Monthly.record(c,_result(1,true,false),"you","Rookie","test0","Test 0")
	var fake := _result(1,true)
	fake["rounds"] = []
	Monthly.record(c,fake,"you","Rookie","test0","Test 0")
	var cash := _result(1,true)
	cash["money_stake"] = 5
	Monthly.record(c,cash,"you","Rookie","test0","Test 0")
	assert(int(s["active"]["matches"])==0)
	Monthly.record(c,_result(1,true),"you","Rookie","test0","Test 0")
	assert(int(s["active"]["rows"]["you"]["elo"])==16 and int(s["active"]["rows"]["test0"]["elo"])==0)
	# Six opponents and player compete; only the first five are paid.
	for i in range(1,6):
		for j in range(i):
			Monthly.record(c,_result(1,true),"test%d"%i,"Test %d"%i,"test0","Test 0")
	Monthly.record(c,_result(month.y,true),"you","Rookie","test5","Test 5")
	var rows := Monthly.standings(s["active"])
	assert(rows.size()==7)
	assert(Monthly.own_rank(rows) in [1,2,3,4,5],"Test must exercise an actual player payout")
	assert(int(s["active"]["matches"])==17)
	var total := 0
	for row in rows:
		total += int(row["played"])
		assert(int(row["played"])==int(row["wins"])+int(row["losses"]))
	assert(total==34)
	c["day"] = month.y
	Monthly.sync(c)
	assert(s["archives"].is_empty())
	c["day"] = month.y+1
	Monthly.sync(c)
	assert(s["archives"].size()==1 and int(s["archives"][0]["fund"])==Monthly.FUND)
	assert(s["active"]["rows"].is_empty() and int(s["active"]["matches"])==0)
	assert(s["pending"].is_empty())
	var paid := 0
	for i in range(rows.size()):
		var id := str(rows[i]["id"])
		var amount := Monthly.prize(i+1)
		paid += amount
		assert(int(s["earned"].get(id,0))==amount)
		if id=="you": assert(int(Pro.state(c)["balance"])==amount)
		else:
			assert(int(c["skin_market"]["npc"][id]["balance"])==100+amount)
			assert(int(c["skin_market"]["npc"][id]["prizes"])==amount)
	assert(paid==600 and Aim.state(c)==lifetime)
	var letters: Array = c["player_mail"]["messages"]
	assert(letters.size()==1 and letters[0]["subject"]=="AIM_MONTHLY_RESULT")
	assert(int(letters[0]["terms"]["prize"])==Monthly.prize(Monthly.own_rank(rows)))
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	var snapshot := JSON.stringify(restored)
	Monthly.sync(restored)
	Monthly.sync(restored)
	assert(JSON.stringify(restored)==snapshot,"Month rollover must be idempotent after reload")
	Monthly.record(restored,_result(month.y,true),"you","Rookie","test0","Test 0")
	assert(int(restored["aim_monthly"]["active"]["matches"])==0)
	Monthly.record(restored,_result(month.y+1,true),"you","Rookie","test0","Test 0")
	assert(int(restored["aim_monthly"]["active"]["rows"]["you"]["elo"])==16)
	var legacy := Data.fresh_career()
	legacy["day"] = month.x+10
	var old := Monthly.state(legacy)
	assert(int(old["active"]["tracked_from"])==month.x+10)
	Monthly.record(legacy,_result(month.x,true),"you","Rookie","test0","Test 0")
	assert(old["active"]["rows"].is_empty())
	# Exact leap-year month boundary, independent of fixed 30-day seasons.
	var leap := 1+roundi(float(Time.get_unix_time_from_datetime_dict({"year":2028,"month":2,"day":29})-Dates.EPOCH)/86400.0)
	var bounds := Dates.month_bounds(leap)
	assert(bounds.y-bounds.x+1==29 and bounds.y==leap)
	assert(Dates.month_bounds(leap+1).x==leap+1)
	var ordinary_feb := 1+roundi(float(Time.get_unix_time_from_datetime_dict({"year":2027,"month":2,"day":28})-Dates.EPOCH)/86400.0)
	assert(Dates.month_bounds(ordinary_feb).y==ordinary_feb)
	# No phantom awards in empty months; incomplete wallets keep their exact prize pending.
	var pending := Data.fresh_career()
	var ps := Monthly.state(pending)
	Monthly.record(pending,_result(1,true),"you","Rookie","absent_wallet","Archived")
	pending["day"] = month.y+1
	Monthly.sync(pending)
	assert(int(ps["archives"][0]["fund"])==400 and int(Pro.state(pending)["balance"])==250)
	assert(ps["pending"].size()==1 and not ps["earned"].has("absent_wallet"))
	pending["skin_market"] = {"npc":{"absent_wallet":{"balance":7,"prizes":0}}}
	Monthly.sync(pending)
	Monthly.sync(pending)
	assert(ps["pending"].is_empty() and int(pending["skin_market"]["npc"]["absent_wallet"]["balance"])==157)
	pending["day"] = Dates.month_bounds(int(pending["day"])).y+1
	Monthly.sync(pending)
	assert(int(ps["archives"][0]["fund"])==0 and int(Pro.state(pending)["balance"])==250)
	# Exact tie-break order. No reliance on rounded percentages or dictionary insertion order.
	var ties := {"rows":{"a":{"id":"a","elo":30,"wins":2,"played":3},"b":{"id":"b","elo":30,"wins":3,"played":4},"c":{"id":"c","elo":30,"wins":6,"played":8},"d":{"id":"d","elo":31,"wins":0,"played":5}}}
	assert(Monthly.standings(ties).map(func(row): return row["id"])==["d","c","b","a"])
	print("PASS: monthly Elo, ranked only, complete rounds, calendar/leap month, top-five wallets, total $600, save/load, old saves, lifetime unchanged")
	verify_permanent_archive()
	verify_archive_chart()

static func verify_archive_chart() -> void:
	var ui_skin: Script = load("res://scripts/aim_monthly_ui.gd")
	var chart: Control = ui_skin.HistoryChart.new()
	chart.size=Vector2(310,104)
	var second := Dates.month_bounds(1).y+1
	var third := Dates.month_bounds(second).y+1
	chart.set("entries",[{"start":1,"rank":25,"elo":40,"played":5,"wins":3,"losses":2},{"start":second,"rank":0,"elo":0,"played":0,"wins":0,"losses":0},{"start":third,"rank":10,"elo":75,"played":8,"wins":6,"losses":2}])
	var before := JSON.stringify(chart.get("entries"))
	var area: Rect2 = chart.call("_plot")
	for i in range(3):
		var point := Vector2(area.position.x+area.size.x/3.0*(float(i)+0.5),area.get_center().y)
		var entry: Dictionary = chart.call("_entry_at",point)
		assert(int(entry["start"])==[1,second,third][i])
		chart.set("locale","ru")
		var tip: String = chart.call("_get_tooltip",point)
		assert(tip.contains(Dates.month_title(int(entry["start"]),"ru")))
		if i==1: assert(tip.contains("Без рейтинга"))
		else: assert(tip.contains("#%d"%int(entry["rank"])))
	assert(chart.call("_entry_at",Vector2(0,20)).is_empty())
	assert(JSON.stringify(chart.get("entries"))==before)
	chart.free()
	print("PASS: archive chart month mapping, localized exact values, inactive gaps and read-only hover")

static func verify_permanent_archive() -> void:
	var c := Data.fresh_career()
	c["skin_market"] = {"npc":{"archive_npc":{"balance":0,"prizes":0}}}
	var s := Monthly.state(c)
	var first: Dictionary = {}
	var total := 0
	var participated := 0
	for i in range(30):
		var day := int(c["day"])
		if i%5!=2:
			Monthly.record(c,_result(day,true),"you","Rookie","archive_npc","Archive Rival")
			participated += 1
			total += 250
		c["day"] = Dates.month_bounds(day).y+1
		Monthly.sync(c)
		assert(s["archives"].size()==i+1)
		if i==0: first=s["archives"][0].duplicate(true)
	assert(s["archives"].back()==first,"Oldest season must survive all later seasons")
	assert(int(first["awards"]["you"])==250 and int(first["paid_days"]["you"])==int(first["closed_day"]))
	var before := JSON.stringify(c)
	var stats := Monthly.progress(s)
	assert(int(stats["best_rank"])==1 and int(stats["top_five"])==participated)
	assert(int(stats["played"])==participated and int(stats["wins"])==participated and int(stats["earned"])==total)
	assert(stats["months"].size()==30 and int(stats["months"][2]["rank"])==0)
	assert(JSON.stringify(c)==before,"Reading progress must never mutate saves")
	var restored: Dictionary=JSON.parse_string(before)
	Monthly.sync(restored)
	assert(JSON.stringify(restored)==JSON.stringify(JSON.parse_string(before)))
	assert(int(Pro.state(restored)["balance"])==total)
	var old := first.duplicate(true)
	old.erase("awards")
	assert(Monthly.archived_prize(old,1)==250)
	print("PASS: 30 permanent seasons, immutable oldest snapshot, inactive gaps, read-only progress, frozen prizes, JSON reload")

func _initialize() -> void:
	verify()
	quit()
