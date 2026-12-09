extends RefCounted

# A dedicated coordinator owns the fresh career. WorkerThreadPool still
# computes matches in parallel; the scene tree never crosses thread boundaries.
var _mutex := Mutex.new()
var _progress: Dictionary = {"stage": "population", "done": 0, "total": 0, "rounds": 0}
var _thread := Thread.new()

func _report(stage: String, done: int = 0, total: int = 0, rounds: int = 0) -> void:
	_mutex.lock()
	_progress = {"stage": stage, "done": done, "total": total, "rounds": rounds}
	_mutex.unlock()

func progress() -> Dictionary:
	_mutex.lock()
	var copy := _progress.duplicate()
	_mutex.unlock()
	return copy

func _generate(world: Script, fresh: Dictionary) -> Dictionary:
	world.ensure_world(fresh, Callable(self, "_report"))
	if fresh.get("world_prehistory", {}).is_empty():
		_report("failed")
		return {}
	return fresh

func start(world: Script, fresh: Dictionary) -> Error:
	return _thread.start(Callable(self, "_generate").bind(world, fresh))

func running() -> bool:
	return _thread.is_alive()

func join() -> Dictionary:
	if not _thread.is_started():
		return {}
	var result = _thread.wait_to_finish()
	return result if result is Dictionary else {}
