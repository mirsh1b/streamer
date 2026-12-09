extends SceneTree
const U = preload("res://updater.gd")
func fixture(ch: String, data: String) -> Dictionary:
	var m := {"commit":ch.repeat(40),"files":{}}
	var path := U.directory(m)
	assert(DirAccess.make_dir_recursive_absolute(path)==OK)
	for n in U.FILES:
		var f := FileAccess.open(path.path_join(n),FileAccess.WRITE)
		assert(f!=null)
		f.store_string(data+n)
		f.close()
		m["files"][n] = {"size":(data+n).to_utf8_buffer().size(),"sha256":FileAccess.get_sha256(path.path_join(n))}
	return m
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	assert(OS.has_environment("NR_LAUNCHER_TEST"),"Use an isolated user data directory")
	var first := fixture("a","old")
	var second := fixture("b","new")
	assert(U.valid(first) and U.verify(first))
	assert(not U.valid({"commit":"../bad","files":{}}))
	assert(U.activate(first) and U.installed()["commit"]==first["commit"])
	assert(U.activate(second) and U.installed()["commit"]==second["commit"])
	assert(U.read("user://current.bak")["commit"]==first["commit"])
	var f := FileAccess.open(U.directory(second).path_join("NextRound.exe"),FileAccess.WRITE)
	f.store_string("BAD")
	f.close()
	assert(not U.verify(second) and not U.activate(second))
	assert(U.activate(first) and U.installed()["commit"]==first["commit"])
	print("PASS: manifest bounds, SHA-256, activation, previous-version recovery and corruption rejection")
	quit()
