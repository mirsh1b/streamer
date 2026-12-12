extends RefCounted
## FTL computation coordinator. Only private, independent inputs may enter.
## Never submit live career dictionaries or scene nodes. Calendar reservations,
## dependent events and result publication belong to the calling coordinator.
const PLAYER := 0
const WORLD := 1
const BACKGROUND := 2
const GENERATION := 3

static var _mutex := Mutex.new()
static var _pending: Array[Dictionary] = []
static var _running: Array[Dictionary] = []
static var _coordinators: Dictionary = {}
static var _peak_workers := 0
static var _completed := 0
static var _generation_peak := 0

# Private generation gets every logical CPU. Keep the gameplay reserve and
# explicit diagnostic limits; the engine's actual pool size remains authoritative.
static func worker_budget(logical_cpus: int,jobs: int,pool_limit: int=-1,requested_limit: int=0,generation: bool=false) -> int:
	if jobs<=0: return 0
	var cpus := maxi(1,logical_cpus)
	var reserve := 0 if generation else maxi(2,ceili(float(cpus)*0.125))
	var budget := maxi(1,cpus-reserve)
	if pool_limit>0: budget=mini(budget,pool_limit)
	if requested_limit>0: budget=mini(budget,requested_limit)
	return mini(budget,jobs)

static func capacity(generation: bool=false) -> int:
	return worker_budget(OS.get_processor_count(),2147483647,int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)),0,generation)

# Only a dedicated private-world coordinator may join a pool from another
# thread. Arbitrary pool workers must execute nested work inline.
static func register_coordinator(generation: bool=false) -> void:
	_mutex.lock()
	if generation and not _coordinators.values().has(GENERATION): _generation_peak=0
	_coordinators[OS.get_thread_caller_id()]=GENERATION if generation else BACKGROUND
	_mutex.unlock()

static func unregister_coordinator() -> void:
	_mutex.lock()
	_coordinators.erase(OS.get_thread_caller_id())
	_mutex.unlock()

static func can_dispatch() -> bool:
	var id := OS.get_thread_caller_id()
	if id==OS.get_main_thread_id(): return true
	_mutex.lock()
	var allowed := _coordinators.has(id)
	_mutex.unlock()
	return allowed

static func world_priority() -> int:
	var id := OS.get_thread_caller_id()
	if id==OS.get_main_thread_id(): return WORLD
	_mutex.lock()
	var priority := int(_coordinators.get(id,BACKGROUND))
	_mutex.unlock()
	return priority

static func generation_coordinator() -> bool:
	return world_priority()==GENERATION

# All ticket fields and queue mutations are under the same mutex. A job never
# needs this mutex to finish. Reap only completed pool IDs, once, before
# admitting more work. A large ticket is sliced into bounded waves and
# requeued after each completed wave: new player requests and short world
# jobs can use the freed budget rather than wait behind an entire batch.
static func _pump_locked() -> void:
	var used := 0
	for i in range(_running.size()-1,-1,-1):
		var ticket: Dictionary = _running[i]
		var task := int(ticket["task"])
		if WorkerThreadPool.is_group_task_completed(task):
			WorkerThreadPool.wait_for_group_task_completion(task)
			_completed+=int(ticket["wave_count"])
			_running.remove_at(i)
			if int(ticket["next"])>=int(ticket["count"]):
				ticket["done"]=true
				ticket.erase("work")
			else:
				# No other wave of this ticket runs at the same time. Its
				# original job indices remain stable, including fallback.
				_pending.append(ticket)
		else:
			used+=int(ticket["workers"])
	var gameplay_limit := capacity()
	var generation_limit := capacity(true)
	while not _pending.is_empty():
		var best := 0
		for i in range(1,_pending.size()):
			if int(_pending[i]["priority"])<int(_pending[best]["priority"]): best=i
		var ticket: Dictionary = _pending[best]
		# Reserve one additional dispatch slot for player work if possible.
		# Small hosts retain their full budget; running jobs are never preempted.
		# Private generation has no human action waiting for an extra slot.
		var priority := int(ticket["priority"])
		var limit := generation_limit if priority==GENERATION else gameplay_limit
		var ceiling := limit if priority in [PLAYER,GENERATION] or limit<=2 else limit-1
		var available := mini(ceiling-used,limit-used)
		if available<=0: break
		var offset := int(ticket["next"])
		var remaining := int(ticket["count"])-offset
		var workers := mini(remaining,mini(available,int(ticket["requested"])))
		# Small groups stay single-dispatch. Background waves are shorter
		# so they relinquish capacity sooner; world/player waves amortize
		# pool setup across a second set of independent jobs.
		var wave_factor := 3 if priority==GENERATION else (1 if priority==BACKGROUND else 2)
		var wave_count := mini(remaining,workers*wave_factor)
		var work: Callable=ticket["work"]
		var execute := func(index: int): work.call(offset+index)
		var task := WorkerThreadPool.add_group_task(execute,wave_count,workers,true,str(ticket["label"]))
		_pending.remove_at(best)
		if task<0:
			ticket["failed"]=true
			ticket["done"]=true
			ticket.erase("work")
			continue
		ticket["next"]=offset+wave_count
		ticket["wave_count"]=wave_count
		ticket["task"]=task
		ticket["workers"]=workers
		_running.append(ticket)
		used+=workers
		_peak_workers=maxi(_peak_workers,used)
		if priority==GENERATION: _generation_peak=maxi(_generation_peak,workers)

static func _submit(work: Callable,count: int,requested: int,priority: int,label: String) -> Dictionary:
	var ticket := {"work":work,"count":count,"next":0,"wave_count":0,"requested":clampi(requested,1,count),"priority":priority,"label":label,"task":-1,"workers":0,"done":false,"failed":false}
	_mutex.lock()
	_pending.append(ticket)
	_pump_locked()
	_mutex.unlock()
	return ticket

static func _done(ticket: Dictionary) -> bool:
	_mutex.lock()
	_pump_locked()
	var complete := bool(ticket["done"])
	_mutex.unlock()
	return complete

static func _fallback_start(ticket: Dictionary) -> int:
	_mutex.lock()
	var start := int(ticket["next"]) if bool(ticket["failed"]) else int(ticket["count"])
	_mutex.unlock()
	return start

# Synchronous compatibility path for headless callers / dedicated coordinators.
# Never wait recursively inside a pool worker.
static func run_sync(work: Callable,count: int,requested: int,priority: int=WORLD,label: String="FTL compute") -> void:
	if count<=0: return
	if not can_dispatch():
		for i in range(count): work.call(i)
		return
	var ticket := _submit(work,count,requested,priority,label)
	while not _done(ticket): OS.delay_usec(200 if priority==GENERATION else 500)
	for i in range(_fallback_start(ticket),count): work.call(i)

# The GUI caller yields while queued/running. Only the scheduler joins a
# completed group. A failure to create a pool task falls back without dropping
# a job or inventing a result.
static func run_cooperative(work: Callable,count: int,requested: int,tree: SceneTree,priority: int=WORLD,label: String="FTL compute") -> void:
	if count<=0: return
	if tree==null or OS.get_thread_caller_id()!=OS.get_main_thread_id():
		run_sync(work,count,requested,priority,label)
		return
	var ticket := _submit(work,count,requested,priority,label)
	while not _done(ticket): await tree.process_frame
	# Only the never-submitted suffix is retried. Completed waves must
	# never be reexecuted (e.g. a LIVE engine would play another round).
	for i in range(_fallback_start(ticket),count):
		work.call(i)
		await tree.process_frame

# Sampling does not pump tasks from the render thread.
static func generation_metrics() -> Dictionary:
	_mutex.lock()
	var assigned := 0
	for ticket in _running:
		if int(ticket["priority"])==GENERATION: assigned+=int(ticket["workers"])
	var result := {"capacity":capacity(true),"assigned":assigned,"peak":_generation_peak}
	_mutex.unlock()
	return result

static func metrics() -> Dictionary:
	_mutex.lock()
	_pump_locked()
	var used := 0
	for ticket in _running: used+=int(ticket["workers"])
	var queued_jobs := 0
	for ticket in _pending: queued_jobs+=int(ticket["count"])-int(ticket["next"])
	for ticket in _running: queued_jobs+=int(ticket["count"])-int(ticket["next"])
	var result := {"capacity":capacity(),"active_workers":used,"queued_groups":_pending.size(),"running_groups":_running.size(),"queued_jobs":queued_jobs,"peak_workers":_peak_workers,"completed_jobs":_completed}
	_mutex.unlock()
	return result
