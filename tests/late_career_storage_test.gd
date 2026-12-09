extends SceneTree
const Chronicle = preload("res://scripts/npc_career_history.gd")
func _initialize() -> void:
	var players: Array = []
	const NPC_COUNT := 1030
	const WEEKS := 522
	for i in range(NPC_COUNT):
		var p := {"id":"qa_%d"%i,"elo":800+i,"skill":35.0,"career_life":{"club":"QA"}}
		for week in range(WEEKS):
			p["elo"]=800+i+week
			p["skill"]=35.0+week/20.0
			Chronicle.sample(p,1+week*7)
		players.append(p)
	var json := JSON.stringify(players)
	var restored: Array = JSON.parse_string(json)
	var total := 0
	for i in range(NPC_COUNT):
		Chronicle.pack_existing(restored[i])
		var samples: PackedInt32Array = restored[i]["career_chronicle"]["samples"]
		assert(samples==players[i]["career_chronicle"]["samples"])
		assert(samples.size()==WEEKS*3 and samples[0]==1 and samples[-3]==1+(WEEKS-1)*7)
		total+=samples.size()/3
	assert(total==NPC_COUNT*WEEKS)
	print("PASS ten-year storage: ",total," exact weekly NPC samples, ",json.to_utf8_buffer().size()," bytes")
	quit()
