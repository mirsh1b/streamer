extends Node
# Native TLS fallback. Never allow plaintext or turn off certificate checks in production.
var executable := ""
var protocols := "=https"
var pid := -1

func _ready() -> void:
	if OS.get_name()=="Windows":
		executable = OS.get_environment("SystemRoot").path_join("System32/curl.exe")

func available() -> bool:
	return not executable.is_empty() and FileAccess.file_exists(executable)

func _exit_tree() -> void:
	if pid>0 and OS.is_process_running(pid): OS.kill(pid)

static func final_headers(raw: String) -> Dictionary:
	var code := 0
	var headers := PackedStringArray()
	for line in raw.replace("\r", "").split("\n"):
		if line.begins_with("HTTP/"):
			code = int(line.get_slice(" ",1))
			headers.clear()
		elif not line.is_empty(): headers.append(line)
	return {"code":code,"headers":headers}

func fetch(url: String, path: String, limit: int, byte_range: String = "", timeout: int = 900) -> Dictionary:
	var failure := {"ok":false,"code":0,"headers":PackedStringArray(),"exit":-1}
	if not available() or pid>0 or limit<=0: return failure
	if not url.begins_with("https://") and not (protocols=="=http" and url.begins_with("http://127.0.0.1:")): return failure
	var output := ProjectSettings.globalize_path(path)
	var header_path := output+".http-headers"
	DirAccess.remove_absolute(output)
	DirAccess.remove_absolute(header_path)
	# --disable must be first: ignore local curlrc, including insecure settings.
	var args := PackedStringArray(["--disable","--proto",protocols,"--proto-redir",protocols,"--fail","--location","--max-redirs","8","--silent","--show-error","--connect-timeout","12","--max-time",str(timeout),"--speed-limit","1024","--speed-time","30","--max-filesize",str(limit),"--header","Accept-Encoding: identity","--dump-header",header_path,"--output",output])
	if not byte_range.is_empty(): args.append_array(["--range",byte_range])
	args.append_array(["--url",url])
	pid = OS.create_process(executable,args)
	if pid<=0:
		pid=-1
		return failure
	var oversized := false
	while OS.is_process_running(pid):
		var f := FileAccess.open(output,FileAccess.READ)
		if f!=null and f.get_length()>limit:
			f.close()
			oversized=true
			OS.kill(pid)
			break
		if f!=null: f.close()
		await get_tree().create_timer(0.1).timeout
	var exit_code := OS.get_process_exit_code(pid)
	pid=-1
	var result := final_headers(FileAccess.get_file_as_string(header_path)) if FileAccess.file_exists(header_path) else failure.duplicate()
	DirAccess.remove_absolute(header_path)
	var f := FileAccess.open(output,FileAccess.READ)
	var length := f.get_length() if f!=null else -1
	if f!=null: f.close()
	result["exit"]=exit_code
	result["ok"]=not oversized and exit_code==0 and length>=0 and length<=limit
	if not result["ok"]: DirAccess.remove_absolute(output)
	return result
