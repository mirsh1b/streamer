extends RefCounted
const U = preload("res://updater.gd")
const PATCH_SCRATCH := 6 * 1048576

# Copy opaque save bytes, not a particular JSON or compression format.
# Only known save files are considered; no recursive walk of player folders.
static func save_files(source: String) -> Dictionary:
	if not DirAccess.dir_exists_absolute(source): return {"files":[]}
	var root := DirAccess.open(source)
	if root==null: return {"error":"Нет доступа к сохранениям"}
	root.include_hidden=true
	var names: Array[String] = []
	var legacy := RegEx.new()
	legacy.compile("^next_round_career\\.json($|\\.(bak|tmp|migration-older-tmp|pre_[A-Za-z0-9_]+\\.bak)(\\.tmp)?$)")
	var slot := RegEx.new()
	slot.compile("^career_[1-9][0-9]*\\.json($|\\.(bak|tmp|migration-older-tmp|pre_[A-Za-z0-9_]+\\.bak)(\\.tmp)?$)")
	for name in root.get_files():
		if legacy.search(name)==null: continue
		if root.is_link(name): return {"error":"Сохранение является ссылкой"}
		names.append(name)
	if root.dir_exists("careers"):
		if root.is_link("careers"): return {"error":"Папка сохранений является ссылкой"}
		var careers := DirAccess.open(source.path_join("careers"))
		if careers==null: return {"error":"Нет доступа к слотам карьеры"}
		careers.include_hidden=true
		for name in careers.get_files():
			if name!=".legacy_imported" and slot.search(name)==null: continue
			if careers.is_link(name): return {"error":"Слот является ссылкой"}
			names.append("careers/"+name)
	names.sort()
	return {"files":names}

static func same_entries(a: Variant, b: Dictionary) -> bool:
	if not a is Dictionary or a.size()!=b.size(): return false
	for name in b:
		var entry: Variant=a.get(name)
		if not entry is Dictionary or int(entry.get("size",-1))!=int(b[name]["size"]) or str(entry.get("sha256",""))!=str(b[name]["sha256"]): return false
	return true

static func snapshot(source: String, destination: String, commit: String, reason: String) -> Dictionary:
	var listing := save_files(source)
	if listing.has("error"): return listing
	var names: Array = listing["files"]
	if names.is_empty(): return {"ok":true,"count":0}
	if DirAccess.make_dir_recursive_absolute(destination)!=OK: return {"error":"Нет доступа к папке резервных копий"}
	var entries := {}
	var total := 0
	for name in names:
		var path := source.path_join(name)
		var f := FileAccess.open(path,FileAccess.READ)
		if f==null: return {"error":"Не удалось прочитать "+name}
		var size := f.get_length()
		f.close()
		var hash := FileAccess.get_sha256(path)
		if not U.hex(hash,64): return {"error":"Не удалось проверить "+name}
		entries[name]={"size":size,"sha256":hash}
		total+=size
	# Deduplicate consecutive identical snapshots, even across frequent patches.
	var previous := U.read(destination.path_join("latest.json"))
	var old_name := str(previous.get("name",""))
	var backup_id := RegEx.new()
	backup_id.compile("^backup-[0-9]+-[0-9]+-[0-9]+$")
	var existing := destination.path_join(old_name)
	var destination_dir := DirAccess.open(destination)
	if backup_id.search(old_name)!=null and destination_dir!=null and not destination_dir.is_link(old_name) and same_entries(previous.get("files",{}),entries) and same_entries(U.read(existing.path_join("manifest.json")).get("files",{}),entries):
		var intact := true
		for name in names:
			if not U.matches(existing.path_join(name),entries[name]) or not U.matches(source.path_join(name),entries[name]): intact=false; break
		if intact and save_files(source).get("files",[])==names: return {"ok":true,"count":names.size(),"bytes":total,"path":existing,"reused":true}
	var drive := DirAccess.open(destination)
	if drive==null or drive.get_space_left()<total+65536: return {"error":"Недостаточно места для резервной копии"}
	var id := "backup-%d-%d-%d"%[int(Time.get_unix_time_from_system()),OS.get_process_id(),Time.get_ticks_usec()]
	var stage := destination.path_join(id+".partial")
	if DirAccess.make_dir_recursive_absolute(stage.path_join("careers"))!=OK: return {"error":"Не удалось создать резервную копию"}
	for name in names:
		var target := stage.path_join(name)
		if DirAccess.copy_absolute(source.path_join(name),target)!=OK or not U.matches(target,entries[name]):
			return {"error":"Не удалось скопировать "+name+"; исходные файлы не изменены"}
	# A concurrent write must never produce a marked-complete mixed snapshot.
	var current := save_files(source)
	if current.get("files",[])!=names: return {"error":"Список сохранений изменился; повтори после выхода из игры"}
	for name in names:
		if not U.matches(source.path_join(name),entries[name]): return {"error":"Сохранения изменились; повтори после выхода из игры"}
	var manifest := {"name":id,"commit":commit,"reason":reason,"created_at":Time.get_datetime_string_from_system(true),"files":entries}
	if not U.write(stage.path_join("manifest.json"),manifest): return {"error":"Не удалось записать описание копии"}
	var final := destination.path_join(id)
	if DirAccess.rename_absolute(stage,final)!=OK: return {"error":"Не удалось завершить резервную копию"}
	# The snapshot itself is complete even if the deduplication index fails.
	U.atomic_write(destination.path_join("latest.json"),manifest)
	return {"ok":true,"count":names.size(),"bytes":total,"path":final}

# Count missing final assets plus staging overhead; a same-length resume is
# already allocated logically. Actual write errors still abort safely.
static func space_plan(m: Dictionary, folder: String) -> Dictionary:
	if not U.valid(m): return {"ok":false,"error":"Некорректный манифест"}
	var need := 0
	for name in U.FILES:
		var entry: Dictionary=m["files"][name]
		var target := U.file_path(folder,m,name)
		if U.matches(target,entry): continue
		var size := int(entry["size"])
		var staged := false
		if name=="NextRound.exe" and m.has("patch_chunks"):
			var f := FileAccess.open(target+".part",FileAccess.READ)
			staged=f!=null and f.get_length()==size
			if f!=null: f.close()
			need+=mini(size,PATCH_SCRATCH)
		if not staged: need+=size
	var drive := DirAccess.open(folder)
	if drive==null: return {"ok":false,"error":"Нет доступа к диску установки"}
	return capacity(need,drive.get_space_left())

static func capacity(need: int, free: int) -> Dictionary:
	return {"ok":free>=need,"required":need,"free":free,"error":"Недостаточно места: нужно %.1f МБ, свободно %.1f МБ"%[float(need)/1048576.0,float(free)/1048576.0]}

# Read-only inventory. Never delete unrecognized directories or saves.
static func storage(root: String) -> Dictionary:
	var dir := DirAccess.open(root)
	var result := {"versions":0,"bytes":0,"free":0}
	if dir==null:
		var parent := DirAccess.open(root.get_base_dir())
		if parent!=null: result["free"]=parent.get_space_left()
		return result
	result["free"]=dir.get_space_left()
	for name in dir.get_directories():
		if not U.hex(name,40) or dir.is_link(name): continue
		result["versions"]+=1
		var version := DirAccess.open(root.path_join(name))
		if version==null: continue
		for file in version.get_files():
			if version.is_link(file): continue
			var f := FileAccess.open(root.path_join(name).path_join(file),FileAccess.READ)
			if f!=null:
				result["bytes"]+=f.get_length()
				f.close()
	return result
