extends Node
const U = preload("res://updater.gd")
const NativeHTTP = preload("res://native_http.gd")
const LIVE_SECONDS := 5.0
const MIN_REFRESH_MS := 4000
signal approved_changed(manifest: Dictionary)
signal approved_checked
signal main_changed(manifest: Dictionary)
signal main_checked
var main_manifest: Dictionary = {}
var main_polling := false
var main_last_poll_ms := -100000
var main_next_poll_ms := 0
var main_failures := 0
var live_enabled := false
var approved_commit := ""
var approved_manifest: Dictionary = {}
var cached_approved: Dictionary = {}
var polling := false
var last_poll_ms := -100000
var next_poll_ms := 0
var failures := 0

func start_live() -> void:
	if live_enabled: return
	live_enabled=true
	var timer:=Timer.new()
	timer.wait_time=LIVE_SECONDS
	timer.timeout.connect(_poll_live)
	add_child(timer)
	timer.start()
	_poll_live.call_deferred()

func _poll_live() -> void:
	if not live_enabled or not is_inside_tree(): return
	# Both channels have independent in-flight guards and retry deadlines.
	# Do not let a slow response for one delay the other.
	var now:=Time.get_ticks_msec()
	if not main_polling and now>=main_next_poll_ms:
		refresh_main()
	if not polling and now>=next_poll_ms:
		refresh_approved()

func main_snapshot() -> Dictionary:
	return main_manifest.duplicate(true)

func refresh_main(force: bool=false) -> Dictionary:
	if main_polling:
		await main_checked
		return main_snapshot()
	var now:=Time.get_ticks_msec()
	if not force and (now-main_last_poll_ms<MIN_REFRESH_MS or now<main_next_poll_ms): return main_snapshot()
	main_polling=true
	main_last_poll_ms=now
	var candidate: Dictionary=await _json(U.BASE+"latest/download/manifest.json",1048576)
	if not U.valid(candidate):
		candidate={}
		main_failures+=1
		main_next_poll_ms=Time.get_ticks_msec()+mini(60000,5000*int(pow(2,mini(main_failures,4))))
	else:
		main_failures=0
		main_next_poll_ms=0
	if main_manifest!=candidate:
		main_manifest=candidate.duplicate(true)
		main_changed.emit(main_snapshot())
	main_polling=false
	main_checked.emit()
	return main_snapshot()

func snapshot() -> Dictionary:
	return approved_manifest.duplicate(true)

func _publish(manifest: Dictionary) -> void:
	if approved_manifest==manifest: return
	approved_manifest=manifest.duplicate(true)
	approved_changed.emit(snapshot())

func refresh_approved(force: bool=false) -> Dictionary:
	if polling:
		await approved_checked
		return snapshot()
	var now:=Time.get_ticks_msec()
	if not force and (now-last_poll_ms<MIN_REFRESH_MS or now<next_poll_ms): return snapshot()
	polling=true
	last_poll_ms=now
	# A unique query plus no-cache avoids a stale raw.githubusercontent CDN
	# response when main's small channel pointer changes. Origin propagation
	# and connectivity still determine delivery time.
	var pointer_url:=U.ARTEM_POINTER+"?ftl_live=%d-%d"%[int(Time.get_unix_time_from_system()*1000.0),Time.get_ticks_usec()]
	var pointer: Dictionary=await _json(pointer_url,8192)
	var expected:=str(pointer.get("commit",""))
	var result: Dictionary={}
	if U.hex(expected,40):
		if expected!=approved_commit:
			approved_commit=expected
			# Notify immediately even if the new immutable manifest is not
			# available yet. No fallback to a previous or MAIN release.
			if approved_manifest.is_empty(): approved_changed.emit({})
			else: _publish({})
		if U.valid(cached_approved) and cached_approved.get("commit")==expected:
			result=cached_approved
		else:
			var candidate: Dictionary=await _json(U.BASE+"download/nr-game-"+expected+"/manifest.json",1048576)
			if U.valid(candidate) and candidate.get("commit")==expected:
				cached_approved=candidate.duplicate(true)
				result=cached_approved
	if result.is_empty():
		failures+=1
		next_poll_ms=Time.get_ticks_msec()+mini(60000,5000*int(pow(2,mini(failures,4))))
	else:
		failures=0
		next_poll_ms=0
	_publish(result)
	polling=false
	approved_checked.emit()
	return snapshot()

# Read-only channel metadata. This service owns its HTTP requests and never
# touches the game's updater, authentication or active account.
func _json(url: String, limit: int) -> Dictionary:
	var request := HTTPRequest.new()
	request.use_threads=true
	request.timeout=12.0
	request.body_size_limit=limit
	add_child(request)
	var body:=PackedByteArray()
	var code:=0
	if request.request(url,PackedStringArray(["Accept: application/json","Cache-Control: no-cache","Pragma: no-cache"]))==OK:
		var response: Array=await request.request_completed
		code=int(response[1])
		if int(response[0])==HTTPRequest.RESULT_SUCCESS and code==200:
			body=response[3]
	request.queue_free()
	if body.is_empty() and code==0 and OS.get_name()=="Windows":
		# Independent TLS fallback; never share the game's downloader.
		var transport:=NativeHTTP.new()
		add_child(transport)
		var path:="user://channel-meta-%d-%d.part"%[OS.get_process_id(),Time.get_ticks_usec()]
		if transport.available():
			var fallback: Dictionary=await transport.fetch(url,path,limit,"",12,12000)
			if fallback.get("ok",false) and int(fallback.get("code",0))==200:
				body=FileAccess.get_file_as_bytes(path)
		DirAccess.remove_absolute(path)
		transport.queue_free()
	if body.is_empty(): return {}
	var parsed: Variant=JSON.parse_string(body.get_string_from_utf8())
	return parsed if parsed is Dictionary else {}

func fetch(account: String) -> Dictionary:
	if account=="demon2":
		return await refresh_main()
	if account=="artem666":
		return await refresh_approved()
	return {}
