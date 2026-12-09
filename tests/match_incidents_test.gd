extends SceneTree
const Incidents = preload("res://scripts/match_incidents.gd")

func _initialize() -> void:
	var target := {"id":"you","kills":2,"deaths":20}
	var speaker := {"id":"npc_9001","kills":24,"deaths":9}
	for language in ["ru","en"]:
		var accusations := {}
		for variant in range(Incidents.ACCUSATION_COUNT):
			var line := Incidents.accusation(variant,target,speaker,language)
			assert(line.contains("2/20") and line.contains("24/9"))
			accusations[line]=true
		assert(accusations.size()==16384)
		var answers := {}
		for action in Incidents.ACTIONS:
			for variant in range(4096):
				answers[Incidents.answer(action,variant,language)]=true
		assert(answers.size()==20480)
	var board := []
	for i in range(10):
		board.append({"id":"npc_%d"%[9000+i],"team":i/5,"kills":20-i%5*4,"deaths":8+i%5*3,"damage":2000-i*10})
	# Guarantee two eligible fictional temperaments instead of relying on
	# whichever stable hash happened to be assigned to these fixture IDs.
	var impatient := []
	for i in range(9000,9200):
		var id := "npc_%d"%i
		if Incidents.toxicity(id)>=0.65: impatient.append(id)
		if impatient.size()==2: break
	assert(impatient.size()==2)
	board[0]["id"]=impatient[0]
	board[5]["id"]=impatient[1]
	for i in range(10):
		board[i]["team"]=floori(float(i)/5.0)
		if i not in [0,5]: board[i]["id"]="qa_incident_%d"%i
	board[4]["kills"]=2
	board[4]["deaths"]=20
	board[9]["kills"]=2
	board[9]["deaths"]=20
	var candidates := 0
	var selected := {}
	for seed_value in range(1000):
		var e := Incidents.candidate(board,[8,10],18,seed_value,[])
		if e.is_empty(): continue
		candidates+=1
		selected=e
		assert(e==Incidents.candidate(board,[8,10],18,seed_value,[]))
		assert(Incidents.choices(e,seed_value).size()==3)
		assert(Incidents.candidate(board,[8,10],19,seed_value,[e]).is_empty())
		assert(board[e["speaker_index"]]["team"]==board[e["target_index"]]["team"])
	assert(candidates>0 and candidates<500)
	assert(Incidents.candidate(board,[0,0],2,123,[]).is_empty())
	assert(Incidents.effect("GRIEF")["cohesion"]<0 and Incidents.effect("FOCUS")["form"]>0)
	print("PASS: 16,384 accusations and 20,480 responses per language, deterministic candidate and cooldown; sample incidents ",candidates)
	quit()
