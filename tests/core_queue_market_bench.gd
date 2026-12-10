extends SceneTree
# Optional fixture: a FileAccess.store_var() career snapshot.
const Data = preload("res://scripts/game_data.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const World = preload("res://scripts/faceit_world.gd")
const Live = preload("res://scripts/live_faceit.gd")
const Market = preload("res://scripts/club_market.gd")
const Respect = preload("res://scripts/player_respect.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var c: Dictionary
	if args.is_empty():
		c = Data.fresh_career()
		World.ensure_world(c)
	else:
		var fixture := FileAccess.open(args[0],FileAccess.READ)
		if fixture == null:
			push_error("Unable to open benchmark fixture")
			quit(1)
			return
		c = fixture.get_var()
	print("POPULATION ",c["faceit_players"].size())
	Clock.state(c)["minute"] = 1080
	c["clock_faceit_v2"] = true
	var day := int(c["day"])
	var t := Time.get_ticks_usec()
	for minute in range(1080,1200,15):
		Queue.refresh(c,day,minute)
	print("QUEUE_US ",Time.get_ticks_usec()-t)
	print("QUEUED ",Queue.count(c))
	var results: Array = []
	t = Time.get_ticks_usec()
	for i in range(24):
		var radius: int = [100,400,999999][i%3]
		results.append(World.make_lobby(c,[],"MIRAGE",i+42,radius,i%2==0))
	print("SEARCH_US ",Time.get_ticks_usec()-t)
	print("LOBBY_HASH ",var_to_str(results).sha256_text())
	var live := Live.new()
	t = Time.get_ticks_usec()
	for minute in range(1080,1140,15):
		live.ensure(c,day,18,[],minute)
	print("LIVE_US ",Time.get_ticks_usec()-t)
	print("ROOMS ",live.state(c)["active"].size())
	t = Time.get_ticks_usec()
	for i in range(100):
		Respect.refresh_ladder(c)
	print("RANK_US ",Time.get_ticks_usec()-t)
	print("RANK_HASH ",var_to_str(c["respect_ladder"]).sha256_text())
	var s := Market.state(c)
	# Expire every contract so the weekly market exercises releases and signings.
	for club in s["clubs"].values():
		for deal in club["roster"]:
			deal["end"] = day
	c["day"] = day+7
	Chronicle.clear_index()
	t = Time.get_ticks_usec()
	Market.advance(c,day+7)
	print("MARKET_US ",Time.get_ticks_usec()-t)
	print("MARKET_EVENTS ",s["news"].size())
	print("STATE_HASH ",var_to_str(c).sha256_text())
	quit()
