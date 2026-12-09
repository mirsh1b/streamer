extends RefCounted

const Roles = preload("res://scripts/role_system.gd")
const MAX_WORKERS := 6
var _jobs: Array = []
var _results: Array = []
var _engine: Script
var _detailed := false
var _lock := Mutex.new()

# Only copy combat inputs. The persistent career, history, social graph and
# save manager are never shared with workers.
static func _snapshot(p: Dictionary) -> Dictionary:
	var out := {}
	for key in ["id", "name", "elo", "skill", "development", "condition", "preferred_role", "role_skills", "role_matches", "role", "role_skill", "ct_position", "account_buyer", "potential_account_buyer", "potential_smurf"]:
		if p.has(key):
			var value = p[key]
			out[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	return out

static func _average(team: Array) -> float:
	var total := 0.0
	for p in team:
		total += float(p["elo"])
	return total / maxf(1.0, team.size())

static func job(ours: Array, theirs: Array, map_name: String, seed_value: int) -> Dictionary:
	var a: Array = []
	var b: Array = []
	for p in ours:
		a.append(_snapshot(p))
	for p in theirs:
		b.append(_snapshot(p))
	return {"seed": seed_value, "map": map_name, "lobby": {"ours": a, "theirs": b, "our_avg": _average(a), "enemy_avg": _average(b)}}

# Every job runs the same engine as the interactive match room. Full round
# events exist during simulation; only completed scoreboards are retained in
# the daily batch, unless a caller explicitly requests the full ledger.
func _execute(index: int) -> void:
	var item: Dictionary = _jobs[index]
	var sim = _engine.new()
	var result: Dictionary = sim.simulate_match({}, str(item["map"]), int(item["seed"]), item["lobby"])
	if not _valid_result(result):
		return
	var output: Dictionary = result if _detailed else {"won": result["won"], "map": result["map"], "our_score": result["our_score"], "enemy_score": result["enemy_score"], "elo_delta": result["elo_delta"], "scoreboard": result["scoreboard"], "round_count": result["rounds"].size(), "engine_version": result["engine_version"], "seed": item["seed"], "mvp": result["mvp"]}
	_lock.lock()
	_results[index] = output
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
	_detailed = detailed
	_results = []
	_results.resize(jobs.size())
	return true

func _workers() -> int:
	# Leave spare CPU capacity for UI and the save worker.
	return mini(MAX_WORKERS,maxi(1,OS.get_processor_count()-2))

func _launch() -> int:
	return WorkerThreadPool.add_group_task(Callable(self,"_execute"),_jobs.size(),mini(_workers(),_jobs.size()),false,"Full NPC match simulation")

func _collect() -> Array:
	# Same full engine and seed for a missing worker result.
	for i in range(_results.size()):
		if not _results[i] is Dictionary:
			_execute(i)
	for i in range(_results.size()):
		if not _results[i] is Dictionary:
			push_error("NPC match failed after deterministic retry; batch aborted at job %d." % i)
			return []
	return _results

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
	return _collect()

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
