extends SceneTree
const Evidence = preload("res://scripts/identity_pro_evidence.gd")
var checks := 0
var failures := 0

func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)

func _initialize() -> void:
	var board: Array=[]
	var ours: Array=[]
	var theirs: Array=[]
	for i in range(10):
		var id := "you" if i==0 else "npc_%d"%i
		var person := {"id":id,"name":"same nickname","elo":3000}
		if i<5: ours.append(person)
		else: theirs.append(person)
		board.append({"id":id,"team":0 if i<5 else 1,"rating":1.25})
	var original := JSON.stringify(board)
	check(Evidence.board_valid(board),"complete board")
	check(Evidence.lineup_valid(board,ours,theirs),"same nickname, distinct people")
	check(JSON.stringify(board)==original,"validation read only")
	var restored: Array=JSON.parse_string(original)
	check(Evidence.lineup_valid(restored,ours,theirs),"JSON numeric round trip")
	var copy := board.duplicate(true)
	copy[0]["id"]="npc_alt_1_2"
	check(not Evidence.board_valid(copy),"NPC alias not a person")
	copy[0]["id"]="alt_1"
	check(not Evidence.board_valid(copy),"human alias not a person")
	copy[0]["id"]="faceit_you_main"
	check(not Evidence.board_valid(copy),"UID not a person")
	copy[0]["id"]="you:main"
	check(not Evidence.board_valid(copy),"slot not a person")
	copy[0]["id"]="npc_1"
	check(not Evidence.board_valid(copy),"duplicate")
	copy[0]["id"]="npc_999"
	check(not Evidence.lineup_valid(copy,ours,theirs),"not selected")
	copy=board.duplicate(true)
	copy[0]["team"]=1
	copy[5]["team"]=0
	check(not Evidence.lineup_valid(copy,ours,theirs),"swapped sides")
	copy=board.duplicate(true)
	copy[0]["team"]=0.5
	check(not Evidence.board_valid(copy),"fractional side")
	copy=board.duplicate(true)
	copy[0]["rating"]=NAN
	check(not Evidence.board_valid(copy),"nonfinite rating")
	copy[0]["rating"]=-1.0
	check(not Evidence.board_valid(copy),"negative rating")
	copy[0]["rating"]="1.25"
	check(not Evidence.board_valid(copy),"string rating")
	check(not Evidence.board_valid(board.slice(0,9)),"partial board")
	check(not Evidence.lineup_valid(board,ours.slice(0,4),theirs),"partial lineup")
	copy=board.duplicate(true)
	copy[0]["id"]="npc_100"
	var replacement := ours.duplicate(true)
	replacement[0]={"id":"npc_100","name":"same nickname","faceit_no_account":true}
	check(Evidence.lineup_valid(copy,replacement,theirs),"NPC with no FACEIT account")
	check(Evidence.person_id("you"),"human stable key")
	check(not Evidence.person_id(123),"invalid key type")
	print("IDENTITY PRO EVIDENCE: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
