extends Node
const Worker = preload("res://scripts/compute_benchmark.gd")
var worker: Thread
var engine: RefCounted

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" or args.size()!=3 or args[0]!="--ftl-benchmark" or not args[1] in ["cpu","cuda"] or not args[2].is_absolute_path():
		get_tree().quit(2)
		return
	engine=Worker.new()
	engine.mode=args[1]
	engine.report_path=args[2]
	engine.publish({"state":"running","step":"startup","progress":0.0,"jobs":0})
	worker=Thread.new()
	if worker.start(Callable(engine,"run").bind(args[1],args[2]))!=OK:
		worker=null
		engine.publish({"state":"error","error":"Unable to start benchmark worker"})
		get_tree().quit(2)
		return

func _process(_delta: float) -> void:
	if worker!=null and not worker.is_alive():
		var code := int(worker.wait_to_finish())
		worker=null
		get_tree().quit(code)

func _exit_tree() -> void:
	if worker!=null and worker.is_started(): worker.wait_to_finish()
