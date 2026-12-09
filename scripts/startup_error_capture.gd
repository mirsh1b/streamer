extends Logger

var _mutex := Mutex.new()
var _errors: Array[String] = []

func _log_message(message: String, error: bool) -> void:
	if error and (message.contains("Parse Error") or message.contains("SCRIPT ERROR") or message.contains("Compile Error")):
		_record(message.strip_edges())

func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == Logger.ERROR_TYPE_WARNING:
		return
	var detail: String = rationale if not rationale.is_empty() else code
	if not detail.is_empty():
		_record("%s (%s:%d, %s)" % [detail, file, line, function])

func _record(message: String) -> void:
	_mutex.lock()
	if not _errors.has(message):
		_errors.append(message)
		if _errors.size() > 80:
			_errors.pop_front()
	_mutex.unlock()

func details() -> String:
	_mutex.lock()
	var snapshot: Array[String] = _errors.duplicate()
	_mutex.unlock()
	var primary: PackedStringArray = []
	for message in snapshot:
		if (message.contains("Parse Error") or message.contains("Compile Error") or message.contains("Cannot infer") or message.contains("Cannot use") or message.contains("signature")) and not message.contains("Failed to compile depended scripts"):
			primary.append(message)
			if primary.size() >= 3:
				break
	if primary.is_empty():
		for i in range(mini(3, snapshot.size())):
			primary.append(snapshot[i])
	return "\n".join(primary)
