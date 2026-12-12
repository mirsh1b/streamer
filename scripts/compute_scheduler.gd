extends RefCounted
## FTL computation coordinator. Only private, independent inputs may enter.
## Never submit live career dictionaries or scene nodes. Calendar reservations,
## dependent events and result publication belong to the calling coordinator.
const PLAYER := 0
const WORLD := 1
const BACKGROUND := 2

static var _mutex := Mutex.new()
static var _pending: Array[Dictionary] = []
static var _running: Array[Dictionary] = []
static var _coordinators: Dictionary = {}
static var _peak_workers := 0
static var _completed := 0

# Retain the established CPU reserve and diagnostic worker_limit semantics.
static func worker_budget(logical_cpus: int,jobs: int,pool_limit: int=-1,requested_limit: int=0) -> int:
	if jobs<=0: return 0
	var cpus := maxi(1,logical_cpus)
	var reserve := maxi(2,ceili(float(cpus)*0.125))
	var budget := maxi(1,cpus-reserve)
	if pool_limit>0: budget=mini(budget,pool_limit)
	if requested_limit>0: budget=mini(budget,requested_limit)
	return mini(budget,jobs)

static func capacity() -> int:
	return worker_budget(OS.get_processor_count(),2147483647,int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)))

# Only a dedicated private-world coordinator may join a pool from another
# thread. Arbitrary pool workers must execute nested work inline.
static func register_coordinator() -> void:
	_mutex.lock()
	_coordinators[OS.get_thread_caller_id()]=true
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
	return WORLD if OS.get_thread_caller_id()==OS.get_main_thread_id() else BACKGROUND

# All ticket fields and queue mutations are under the same mutex. A job never
# needs this mutex to finish. Reap only completed pool IDs, once, before
# admitting more work. Stable FIFO among equal-priority batches.
static func _pump_locked() -> void:
	var used := 0
	for i in range(_running.size()-1,-1,-1):
		var ticket: Dictionary = _running[i]
		var task := int(ticket["task"])
		if WorkerThreadPool.is_group_task_completed(task):
			WorkerThreadPool.wait_for_group_task_completion(task)
			ticket["done"]=true
			_completed+=int(ticket["count"])
			_running.remove_at(i)
		else:
			used+=int(ticket["workers"])
	var limit := capacity()
	while not _pending.is_empty():
		var best := 0
		for i in range(1,_pending.size()):
			if int(_pending[i]["priority"])<int(_pending[best]["priority"]): best=i
		var ticket: Dictionary = _pending[best]
		# Reserve one additional dispatch slot for player work if possible.
		# A one-worker machine remains usable; running jobs are never preempted.
		var ceiling := limit if int(ticket["priority"])==PLAYER or limit<=1 else limit-1
		var available := mini(ceiling-used,limit-used)
		if available<=0: break
		var workers := mini(available,int(ticket["requested"]))
		var task := WorkerThreadPool.add_group_task(ticket["work"],int(ticket["count"]),workers,true,str(ticket["label"]))
		_pending.remove_at(best)
		ticket.erase("work")
		if task<0:
			ticket["failed"]=true
			ticket["done"]=true
			continue
		ticket["task"]=task
		ticket["workers"]=workers
		_running.append(ticket)
		used+=workers
		_peak_workers=maxi(_peak_workers,used)

static func _submit(work: Callable,count: int,requested: int,priority: int,label: String) -> Dictionary:
	var ticket := {"work":work,"count":count,"requested":clampi(requested,1,count),"priority":priority,"label":label,"task":-1,"workers":0,"done":false,"failed":false}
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

static func _failed(ticket: Dictionary) -> bool:
	_mutex.lock()
	var failed := bool(ticket["failed"])
	_mutex.unlock()
	return failed

# Synchronous compatibility path for headless callers / dedicated coordinators.
# Never wait recursively inside a pool worker.
static func run_sync(work: Callable,count: int,requested: int,priority: int=WORLD,label: String="FTL compute") -> void:
	if count<=0: return
	if not can_dispatch():
		for i in range(count): work.call(i)
		return
	var ticket := _submit(work,count,requested,priority,label)
	while not _done(ticket): OS.delay_usec(500)
	if _failed(ticket):
		for i in range(count): work.call(i)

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
	if _failed(ticket):
		for i in range(count):
			work.call(i)
			await tree.process_frame

static func metrics() -> Dictionary:
	_mutex.lock()
	_pump_locked()
	var used := 0
	for ticket in _running: used+=int(ticket["workers"])
	var result := {"capacity":capacity(),"active_workers":used,"queued_groups":_pending.size(),"running_groups":_running.size(),"peak_workers":_peak_workers,"completed_jobs":_completed}
	_mutex.unlock()
	return result
