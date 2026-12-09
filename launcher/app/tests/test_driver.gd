extends "res://launcher.gd"
var opened: Array[String] = []
var launched: Array[String] = []
func _release_base() -> String:
	return OS.get_environment("NR_TEST_BASE")
func _open_external(path: String) -> int:
	opened.append(path)
	return OK
func _start_game(path: String) -> int:
	launched.append(path)
	return -1
