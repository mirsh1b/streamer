extends RefCounted

# Only initialized, independently owned match engines enter this module.
# Never give workers a career, pending-session registry or scene node.
# The coordinator remains responsible for result order and publication.
const Scheduler=preload("res://scripts/compute_scheduler.gd")

static func worker_count(jobs: int) -> int:
	# A pool worker must not block waiting for a second group on that pool.
	if not Scheduler.can_dispatch(): return 1
	return Scheduler.worker_budget(OS.get_processor_count(),jobs,int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)))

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
	Scheduler.run_sync(execute,engines.size(),workers,Scheduler.world_priority(),"Independent prepared maps")
	# If a worker returned early, continue from its actual state, never
	# restart or fabricate a finished match.
	for sim in engines:
		if not sim.finished: _finish(sim)

# One dependent map cannot run in parallel with its successor. It can still
# leave the render thread free while an already initialized engine computes.
# Call only from an explicitly locked calendar activity, with no live engine
# published to a page. An arbitrary pool worker always stays synchronous.
static func finish_one_cooperative(sim,tree: SceneTree,priority: int=Scheduler.PLAYER) -> void:
	if tree==null or OS.get_thread_caller_id()!=OS.get_main_thread_id():
		_finish(sim)
		return
	await Scheduler.run_cooperative(func(_i: int): _finish(sim),1,1,tree,priority,"Prepared official map")
	if not sim.finished:
		await Scheduler.run_cooperative(func(_i: int): _finish(sim),1,1,tree,priority,"Resume prepared official map")

# Prepared engines are private until ordered settlement. Duplicate references
# remain serial, including the fallback path.
static func finish_group_cooperative(engines: Array,tree: SceneTree,parallel: bool=true,priority: int=Scheduler.WORLD) -> void:
	if engines.is_empty(): return
	if tree==null:
		finish_group(engines,parallel)
		return
	var workers := worker_count(engines.size()) if parallel else 1
	var seen: Dictionary={}
	for sim in engines:
		if seen.has(sim.get_instance_id()):
			workers=1
			break
		seen[sim.get_instance_id()]=true
	var execute:=func(i: int): _finish(engines[i])
	await Scheduler.run_cooperative(execute,engines.size(),workers,tree,priority,"Independent prepared maps")
	for sim in engines:
		if not sim.finished: await finish_one_cooperative(sim,tree,priority)
