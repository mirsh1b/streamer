extends RefCounted

# Only clean files owned by a completed self-update job. No glob deletion in
# the install directory: user-renamed executables and saves are never touched.
static func hex(value: String, length: int) -> bool:
	if value.length()!=length: return false
	for c in value:
		if not c in "0123456789abcdef": return false
	return true

static func normalized(path: String) -> String:
	var p:=path.replace("\\","/").simplify_path()
	return p.to_lower() if OS.get_name()=="Windows" else p

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var value: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}

static func regular(path: String) -> bool:
	var dir:=DirAccess.open(path.get_base_dir())
	return dir!=null and not dir.is_link(path.get_file()) and FileAccess.file_exists(path)

static func remove_owned(path: String, digest: String="") -> int:
	if not regular(path) or normalized(path)==normalized(OS.get_executable_path()): return 0
	if not digest.is_empty() and FileAccess.get_sha256(path)!=digest: return 0
	return 1 if DirAccess.remove_absolute(path)==OK else 0

static func job(target: String, token: String, jobs: String, build_number: int) -> int:
	if not hex(token,32) or not target.is_absolute_path() or target.get_extension().to_lower()!="exe" or not regular(target): return 0
	var prefix:=jobs.path_join(token)
	var previous:=target+"."+token+".previous.exe"
	var staged:=target+"."+token+".part"
	var helper:=prefix+".exe"
	if not FileAccess.file_exists(previous) and not FileAccess.file_exists(staged) and not FileAccess.file_exists(staged+".gz") and not FileAccess.file_exists(helper): return 0
	var j:=read(prefix+".json")
	var result:=read(prefix+".result.json")
	if normalized(str(j.get("target","")))!=normalized(target) or not result.get("ok") is bool: return 0
	var old_sha:=str(j.get("old_sha",""))
	if not hex(old_sha,64): return 0
	var m: Variant=j.get("manifest")
	if not m is Dictionary: return 0
	var digest:=str(m.get("sha256",""))
	var number: Variant=m.get("number")
	if not (number is int or number is float) or not is_finite(float(number)) or float(number)!=floor(float(number)) or float(number)<1 or float(number)>2147483647 or not hex(digest,64): return 0
	var count:=0
	if result["ok"]:
		# Old successful jobs used to retain backups indefinitely. The running
		# launcher must be at least as new as the acknowledged replacement.
		var ack:=read(prefix+".ready")
		if int(number)>build_number or int(ack.get("pid",0))<=0 or str(ack.get("sha256",""))!=digest: return 0
		# The backup must contain exactly the old executable recorded by the job.
		count+=remove_owned(previous,old_sha)
	else:
		# An unsuccessful job can leave its only recovery copy behind. Never
		# delete that backup; remove scratch files only after proven rollback.
		if FileAccess.file_exists(previous) or FileAccess.get_sha256(target)!=old_sha: return 0
	count+=remove_owned(staged)
	count+=remove_owned(staged+".gz")
	count+=remove_owned(helper,old_sha)
	return count

static func prune(target: String, build_number: int, jobs: String="user://launcher_updates") -> int:
	var dir:=DirAccess.open(jobs)
	if dir==null: return 0
	var count:=0
	for name in dir.get_files():
		if not name.ends_with(".result.json") or dir.is_link(name): continue
		var token:=name.trim_suffix(".result.json")
		count+=job(target,token,jobs,build_number)
	return count
