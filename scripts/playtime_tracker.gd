extends Node

# One independent record per game process: direct launches and launcher
# restarts cannot double-count or overwrite another session's playtime.
const DIRECTORY := "user://playtime"
const CHECKPOINT_MS := 10000
var session_path := ""
var elapsed_ms := 0
var last_tick := 0
var saved_ms := 0
var next_checkpoint_ms := CHECKPOINT_MS
var runtime_session := false

func _ready() -> void:
	# Automated tests and headless server/smoke runs are not player activity.
	if DisplayServer.get_name()=="headless" or "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args():
		set_process(false)
		return
	# The process lifetime includes startup, main menu, pause and loading.
	# Ignore scene-tree time scale and paused gameplay.
	process_mode=Node.PROCESS_MODE_ALWAYS
	begin(DIRECTORY,0)
	runtime_session=not session_path.is_empty()
	if runtime_session: sample(Time.get_ticks_msec())

func begin(directory: String, now: int) -> void:
	if not session_path.is_empty(): return
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:
		set_process(false)
		return
	session_path=directory.path_join("session-%d-%d-%d.time"%[int(Time.get_unix_time_from_system()),OS.get_process_id(),Time.get_ticks_usec()])
	last_tick=now

func sample(now: int) -> void:
	if session_path.is_empty(): return
	var span := now-last_tick
	last_tick=now
	# Count real monotonic elapsed time, not frames or game-clock progress.
	# A long synchronous world generation or frozen render is still time open.
	if span>0: elapsed_ms+=span
	if elapsed_ms>=next_checkpoint_ms:
		checkpoint()
		# Retry a failed atomic write without waiting a whole additional interval.
		next_checkpoint_ms=elapsed_ms+(CHECKPOINT_MS if saved_ms==elapsed_ms else 1000)

func checkpoint() -> void:
	if session_path.is_empty() or elapsed_ms<=saved_ms: return
	var temporary := session_path+".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file==null: return
	file.store_string(str(elapsed_ms))
	file.flush()
	file.close()
	if DirAccess.rename_absolute(temporary,session_path)==OK: saved_ms=elapsed_ms

func _process(_delta: float) -> void:
	sample(Time.get_ticks_msec())

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and runtime_session:
		sample(Time.get_ticks_msec())
		checkpoint()

func _exit_tree() -> void:
	if runtime_session: sample(Time.get_ticks_msec())
	checkpoint()
