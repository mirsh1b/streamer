extends RefCounted

# Only initialized, independently owned match engines enter this module.
# Never give workers a career, pending-session registry or scene node.
# The coordinator remains responsible for result order and publication.
const Batch=preload("res://scripts/npc_match_batch.gd")

static func worker_count(jobs: int) -> int:
	# A pool worker must not block waiting for a second group on that pool.
	if OS.get_thread_caller_id()!=OS.get_main_thread_id(): return 1
	return Batch.worker_budget(OS.get_processor_count(),jobs,int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)))

static func _finish(sim) -> void:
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

# One dependent map cannot run in parallel with its successor. It can still
# leave the render thread free while an already initialized engine computes.
# Call only from an explicitly locked calendar activity, with no live engine
# published to a page. An arbitrary pool worker always stays synchronous.
static func finish_one_cooperative(sim,tree: SceneTree) -> void:
	if tree==null or OS.get_thread_caller_id()!=OS.get_main_thread_id():
		_finish(sim)
		return
	var task:=WorkerThreadPool.add_task(func(): _finish(sim),true,"Prepared official map")
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if not sim.finished: _finish(sim)
