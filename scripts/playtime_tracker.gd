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

func _ready() -> void:
	# Automated tests and headless server/smoke runs are not player activity.
	if DisplayServer.get_name()=="headless" or "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args():
		set_process(false)
		return
	begin(DIRECTORY,Time.get_ticks_msec())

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
	# Long gaps (suspend, debugger, system sleep) are not active game time.
	if span>0 and span<=5000: elapsed_ms+=span
	if elapsed_ms>=next_checkpoint_ms:
		next_checkpoint_ms=elapsed_ms+CHECKPOINT_MS
		checkpoint()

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

func _exit_tree() -> void:
	checkpoint()
