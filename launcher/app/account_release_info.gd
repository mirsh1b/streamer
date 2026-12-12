extends Node
const U = preload("res://updater.gd")

# Read-only channel metadata. This service owns its HTTP requests and never
# touches the game's updater, authentication or active account.
func _json(url: String, limit: int) -> Dictionary:
	var request := HTTPRequest.new()
	request.use_threads=true
	request.timeout=12.0
	request.body_size_limit=limit
	add_child(request)
	if request.request(url,PackedStringArray(["Accept: application/json","Cache-Control: no-cache"]))!=OK:
		request.queue_free()
		return {}
	var response: Array=await request.request_completed
	request.queue_free()
	if int(response[0])!=HTTPRequest.RESULT_SUCCESS or int(response[1])!=200: return {}
	var parsed: Variant=JSON.parse_string(response[3].get_string_from_utf8())
	return parsed if parsed is Dictionary else {}

func fetch(account: String) -> Dictionary:
	if account=="demon2":
		var latest: Dictionary=await _json(U.BASE+"latest/download/manifest.json",1048576)
		return latest if U.valid(latest) else {}
	if account=="artem666":
		var pointer: Dictionary=await _json(U.ARTEM_POINTER,8192)
		var expected := str(pointer.get("commit",""))
		if not U.hex(expected,40): return {}
		var approved: Dictionary=await _json(U.BASE+"download/nr-game-"+expected+"/manifest.json",1048576)
		return approved if U.valid(approved) and approved.get("commit")==expected else {}
	return {}
