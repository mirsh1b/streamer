extends RefCounted

# Only initialized, independently owned match engines enter this module.
# Never give workers a career, pending-session registry or scene node.
# The coordinator remains responsible for result order and publication.
const Batch=preload("res://scripts/npc_match_batch.gd")

static func worker_count(jobs: int) -> int:
	# A pool worker must not block waiting for a second group on that pool.
	if OS.get_thread_caller_id()!=OS.get_main_thread_id(): return 1
	return Batch.worker_budget(OS.get_processor_count(),jobs,int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)))

static func _finish(sim: RefCounted) -> void:
	while not sim.finished: sim.play_round()

static func finish_group(engines: Array,parallel: bool=true) -> void:
	if engines.is_empty(): return
	var workers:=worker_count(engines.size()) if parallel else 1
	var seen: Dictionary={}
	for sim in engines:
		if seen.has(sim.get_instance_id()):
			workers=1
			break
		seen[sim.get_instance_id()]=true
	if workers<=1:
		for sim in engines: _finish(sim)
		return
	var execute:=func(index: int): _finish(engines[index])
	var task:=WorkerThreadPool.add_group_task(execute,engines.size(),workers,true,"Independent prepared maps")
	WorkerThreadPool.wait_for_group_task_completion(task)
	# If a worker returned early, continue from its actual state, never
	# restart or fabricate a finished match.
	for sim in engines:
		if not sim.finished: _finish(sim)
