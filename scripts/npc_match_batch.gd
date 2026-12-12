extends RefCounted
const CombatInputSnapshot = preload("res://scripts/match_input_snapshot.gd")
const MatchIdentity = preload("res://scripts/identity_match_session.gd")

const Snapshot = preload("res://scripts/news_event_snapshot.gd")
const Roles = preload("res://scripts/role_system.gd")
const RankedGrief=preload("res://scripts/ranked_grief.gd")
const AntiCheat=preload("res://scripts/faceit_anticheat.gd")
## Zero means automatic. A positive limit is useful for diagnostics and restricted hosts.
var worker_limit: int = 0
var collect_worker_metrics := false
var _active_workers := 0
var _peak_workers := 0
var _thread_ids := {}
var _jobs: Array = []
var _results: Array = []
var _retry_indices: Array[int] = []
var _job_count := 0
var _worker_count := 0
var _engine: Script
var _detailed := false
var _lock := Mutex.new()

# Only copy combat inputs. The persistent career, history, social graph and
# save manager are never shared with workers.
static func _snapshot(p: Dictionary) -> Dictionary:
	var out := {}
	for key in ["id", "name", "elo", "skill", "development", "condition", "preferred_role", "role_skills", "role_matches", "role", "role_skill", "ct_position", "respect", "requested_role", "requested_ct", "account_buyer", "potential_account_buyer", "potential_smurf", "_ac_mode", "ranked_psychology", "matches"]:
		if p.has(key):
			var value = p[key]
			out[key] = CombatInputSnapshot.field(key,value)
	out["_ac_mode"]=AntiCheat.mode(p)
	out["_ac_model"]=AntiCheat.EFFECTS_VERSION
	out["dynamic_career"]={"motivation":p.get("dynamic_career",{}).get("motivation",70.0)}
	out["grief_protected"]=RankedGrief.protected_player(p)
	return out

static func _average(team: Array) -> float:
	var total := 0.0
	for p in team:
		total += float(p["elo"])
	return total / maxf(1.0, team.size())

static func job(ours: Array, theirs: Array, map_name: String, seed_value: int, career: Dictionary = {}) -> Dictionary:
	var a: Array = []
	var b: Array = []
	for p in ours:
		a.append(_snapshot(p))
	for p in theirs:
		b.append(_snapshot(p))
	var lobby := {"ours": a, "theirs": b, "our_avg": _average(a), "enemy_avg": _average(b),"auto_role_seed":seed_value}
	if not career.is_empty(): MatchIdentity.freeze(career,lobby,ours,theirs)
	return {"seed": seed_value, "map": map_name, "lobby":lobby}

# Every job runs the same engine as the interactive match room. Full round
# events exist during simulation; only completed scoreboards are retained in
# the daily batch, unless a caller explicitly requests the full ledger.
func _execute(index: int) -> void:
	if collect_worker_metrics:
		_lock.lock()
		_active_workers += 1
		_peak_workers = maxi(_peak_workers,_active_workers)
		_thread_ids[OS.get_thread_caller_id()] = true
		_lock.unlock()
	# job() already freezes combat inputs. start_match() takes the one owned
	# deep lobby snapshot before any mutation; do not copy it a second time.
	var item: Dictionary = _jobs[index]
	var sim = _engine.new()
	var result: Dictionary = sim.simulate_match({}, str(item["map"]), int(item["seed"]), item["lobby"])
	if not _valid_result(result):
		if collect_worker_metrics:
			_lock.lock()
			_active_workers -= 1
			_lock.unlock()
		return
	var output: Dictionary = result if _detailed else {"won": result["won"], "map": result["map"], "our_score": result["our_score"], "enemy_score": result["enemy_score"], "elo_delta": result["elo_delta"], "scoreboard": result["scoreboard"], "round_count": result["rounds"].size(), "engine_version": result["engine_version"], "seed": item["seed"], "mvp": result["mvp"], "chemistry_evidence":result.get("chemistry_evidence",[]), "anticheat_evidence":result.get("anticheat_evidence",{}), "lobby":{"chemistry":result.get("lobby",{}).get("chemistry",{}),"party_groups":result.get("lobby",{}).get("party_groups",[])}}
	# The compact worker result omits the teams but must retain match-time evidence.
	if not _detailed and item["lobby"].has(MatchIdentity.KEY):
		output["lobby"][MatchIdentity.KEY]=item["lobby"][MatchIdentity.KEY].duplicate(true)
	output["overtime_rules_version"] = int(result["overtime_rules_version"])
	output["round_balance_model"] = int(result["round_balance_model"])
	output["rating_model_version"] = int(result["rating_model_version"])
	if result.has("cs_meta_version"): output["cs_meta_version"]=int(result["cs_meta_version"])
	output["mvp_index"] = int(result["mvp_index"])
	if not _detailed: output["round_order"]=Snapshot.round_order(result)
	_lock.lock()
	_results[index] = output
	if collect_worker_metrics: _active_workers -= 1
	_lock.unlock()

# Run on the main thread. Tasks are independent; join before applying results
# to the world. The ordered result array makes scheduling irrelevant to seeds.
func _prepare(jobs: Array, detailed: bool) -> bool:
	_engine = load("res://scripts/match_simulator.gd") as Script
	if _engine == null or not _engine.can_instantiate():
		push_error("NPC simulation engine could not compile; batch aborted.")
		return false
	Roles.warm_cache()
	_jobs = jobs
	_job_count = jobs.size()
	_worker_count = worker_budget(OS.get_processor_count(),_job_count,int(ProjectSettings.get_setting("threading/worker_pool/max_threads",-1)),worker_limit)
	_retry_indices = []
	_detailed = detailed
	_results = []
	_results.resize(jobs.size())
	_active_workers = 0
	_peak_workers = 0
	_thread_ids.clear()
	return true

# No fixed six-thread ceiling. The budget counts logical processors, leaves
# at least two (or one on a dual-core host) for rendering/coordinator/save work,
# and increases the reserve on workstation-class CPUs.
static func worker_budget(logical_cpus: int, jobs: int, pool_limit: int = -1, requested_limit: int = 0) -> int:
	if jobs <= 0: return 0
	var cpus := maxi(1,logical_cpus)
	var reserve := maxi(2,ceili(float(cpus)*0.125))
	var budget := maxi(1,cpus-reserve)
	if pool_limit>0: budget=mini(budget,pool_limit)
	if requested_limit>0: budget=mini(budget,requested_limit)
	return mini(budget,jobs)

func _workers() -> int:
	return _worker_count

# Read after run()/run_cooperative() has joined all tasks.
func worker_metrics() -> Dictionary:
	return {"logical_cpus":OS.get_processor_count(),"budget":_workers(),"peak":_peak_workers,"threads":_thread_ids.size(),"jobs":_job_count}

func _launch() -> int:
	# This is required work for a locked career activity, not optional background
	# prefetch. Low-priority pool quotas can otherwise silently cap parallelism.
	# Explicit budget still reserves capacity for UI, I/O and coordination.
	return WorkerThreadPool.add_group_task(Callable(self,"_execute"),_jobs.size(),_workers(),true,"Full NPC match simulation")

func _retry_missing(index: int) -> void:
	_execute(_retry_indices[index])

# Drop only this runner's references; the caller owns the returned results
# and original jobs. Keep scalar diagnostics available after joining.
func _release_batch() -> void:
	_jobs = []
	_results = []
	_retry_indices = []

func _collect(retry: bool = true) -> Array:
	# Same full engine and seed for a missing worker result.
	for i in range(_results.size()):
		if retry and not _results[i] is Dictionary:
			_execute(i)
	for i in range(_results.size()):
		if not _results[i] is Dictionary:
			push_error("NPC match failed after deterministic retry; batch aborted at job %d." % i)
			_release_batch()
			return []
	var completed := _results
	_release_batch()
	return completed

func run(jobs: Array, parallel: bool = true, detailed: bool = false) -> Array:
	if jobs.is_empty() or not _prepare(jobs,detailed):
		return []
	if parallel and _workers()>1 and jobs.size()>1:
		var task := _launch()
		WorkerThreadPool.wait_for_group_task_completion(task)
	else:
		for i in range(jobs.size()):
			_execute(i)
	return _collect()

# Used by an already locked gameplay activity. The caller yields while workers
# calculate the exact same jobs; all settlement remains ordered on main thread.
func run_cooperative(jobs: Array, tree: SceneTree, detailed: bool = false) -> Array:
	if jobs.is_empty() or not _prepare(jobs,detailed):
		return []
	# Even one worker is useful: a low-core CPU must not run a full
	# simulated match on the UI thread between two rendered frames.
	var task := _launch()
	while not WorkerThreadPool.is_group_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_group_task_completion(task)
	# All initial tasks have joined. Dispatch only missing jobs, with the
	# same original index/seed and the existing per-batch worker budget.
	for i in range(_results.size()):
		if not _results[i] is Dictionary: _retry_indices.append(i)
	if not _retry_indices.is_empty():
		var retry_task := WorkerThreadPool.add_group_task(Callable(self,"_retry_missing"),_retry_indices.size(),mini(_workers(),_retry_indices.size()),true,"Retry NPC matches")
		while not WorkerThreadPool.is_group_task_completed(retry_task):
			await tree.process_frame
		WorkerThreadPool.wait_for_group_task_completion(retry_task)
	return _collect(false)

static func _valid_result(result: Dictionary) -> bool:
	for key in ["won","map","our_score","enemy_score","elo_delta","scoreboard","rounds","engine_version","mvp"]:
		if not result.has(key):
			return false
	if not result["scoreboard"] is Array or result["scoreboard"].size()!=10 or not result["rounds"] is Array or result["rounds"].is_empty():
		return false
	if int(result["our_score"])+int(result["enemy_score"])!=result["rounds"].size():
		return false
	for row in result["scoreboard"]:
		if not row is Dictionary:
			return false
		for field in ["id","team","role","kills","deaths","assists","damage","headshots","kas","multi","rating"]:
			if not row.has(field):
				return false
	return true
