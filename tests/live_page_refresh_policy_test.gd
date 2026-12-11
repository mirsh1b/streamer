extends SceneTree
# Pure scheduling regression: no world generation, scene tree attachment,
# game-clock advancement or match simulation.
const Main = preload("res://scripts/main.gd")

func _initialize() -> void:
	var game=Main.new()
	game.career={"day":1,"calendar":{"minute":480},"profile_match_archive":{"serial":10}}
	game.active_page="LADDER"
	game._live_page_rendered()
	game.career["calendar"]["minute"]=483
	game._mark_live_page_refresh()
	assert(not game.clock_refresh_due)
	game.career["profile_match_archive"]["serial"]=11
	game._mark_live_page_refresh()
	assert(game.clock_refresh_due,"A settled match must invalidate the ladder immediately")
	game._live_page_rendered()
	game.career["calendar"]["minute"]=540
	game._mark_live_page_refresh()
	assert(game.clock_refresh_due,"Non-match eligibility changes have an hourly fallback")
	for route in ["FACEIT_MONTHLY","FACEIT_SEASON","PROFILE","STATS","PRO_STATS","SOCIAL","INBOX","AIM","DARKNET","SKIN_MARKET","CAREER","MARKET","CLUBS","SCENE","TOURNAMENTS","ROSTER","AWARDS","NEWS","OVERVIEW","TRAINING","CALENDAR","LIVE"]:
		game.active_page=route
		assert(game._live_page_interval()>0,route)
		game._live_page_rendered()
		game.career["day"]+=1
		game._mark_live_page_refresh()
		assert(game.clock_refresh_due,route)
	game.active_page="CYBERSHOKE"
	game.dm_tab="SERVERS"
	assert(game._live_page_interval()==0,"DM servers already have an in-place refresh path")
	for tab in ["RECORDS","PERSONAL","ANALYTICS","SUBSCRIPTIONS","PROFILES","SEASON","COACH"]:
		game.dm_tab=tab
		assert(game._live_page_interval()==15)
	game.free()
	print("PASS: live route cadence and settled-match/day invalidation")
	quit()
