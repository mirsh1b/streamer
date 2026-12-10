extends SceneTree
# Compare the cooperative paths with the original synchronous semantics.
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")
const Market = preload("res://scripts/club_market.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const Live = preload("res://scripts/live_faceit.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")

var frames: Array[int] = []
var tick := 0

func _initialize() -> void:
	call_deferred("_run")

func _frame() -> void:
	var now := Time.get_ticks_usec()
	frames.append(now-tick)
	tick = now

func _start() -> void:
	frames.clear()
	tick = Time.get_ticks_usec()
	process_frame.connect(_frame)

func _stop(label: String, started: int) -> void:
	process_frame.disconnect(_frame)
	var count := frames.size()
	frames.append(Time.get_ticks_usec()-tick)
	frames.sort()
	print("%s frames=%d max_us=%d elapsed_us=%d" % [label,count,frames[-1],Time.get_ticks_usec()-started])

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var initial: Dictionary
	if args.is_empty():
		initial = Data.fresh_career()
		World.ensure_world(initial)
	else:
		initial = FileAccess.open(args[0],FileAccess.READ).get_var()
	Clock.state(initial)["minute"] = 1080
	var sync: Dictionary = initial.duplicate(true)
	var smooth: Dictionary = initial.duplicate(true)
	var started := Time.get_ticks_usec()
	Queue.refresh(sync,1,1080)
	print("QUEUE_SYNC_US ",Time.get_ticks_usec()-started)
	var old_queue: Dictionary = Queue.state(smooth).duplicate(true)
	var observer := func():
		assert(Queue.state(smooth)==old_queue,"Partial queue publication")
	process_frame.connect(observer)
	_start()
	started = Time.get_ticks_usec()
	await Queue.refresh(smooth,1,1080,[],[],self)
	_stop("QUEUE_SMOOTH",started)
	process_frame.disconnect(observer)
	assert(sync==smooth,"Cooperative queue changes the result")
	print("QUEUE_HASH ",var_to_str(Queue.state(smooth)).sha256_text())
	# Check the actual LIVE integration, including serial, offers and match results.
	var first := Live.new()
	var second := Live.new()
	seed(12345)
	first.advance(sync,1080,30)
	Chronicle.clear_index()
	seed(12345)
	await second.advance(smooth,1080,30,[],self)
	assert(sync==smooth,"Cooperative LIVE differs from synchronous LIVE")
	print("LIVE_HASH ",var_to_str(Live.new().state(smooth)).sha256_text())
	for c in [sync,smooth]:
		for club in Market.state(c)["clubs"].values():
			for deal in club["roster"]: deal["end"] = 1
		c["day"] = 8
	Chronicle.clear_index()
	started = Time.get_ticks_usec()
	Market.advance(sync,8)
	print("MARKET_SYNC_US ",Time.get_ticks_usec()-started)
	Chronicle.clear_index()
	_start()
	started = Time.get_ticks_usec()
	await Market.advance(smooth,8,self)
	_stop("MARKET_SMOOTH",started)
	assert(sync==smooth,"Cooperative market changes the result")
	print("STATE_HASH ",var_to_str(smooth).sha256_text())
	print("PASS cooperative queue, LIVE and market; complete identical state")
	quit()
