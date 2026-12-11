extends SceneTree
const Activity = preload("res://scripts/npc_activity.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Parties = preload("res://scripts/npc_parties.gd")
const CareerMemories = preload("res://scripts/career_memories.gd")

func _initialize() -> void:
	var p := {"id":"npc_0101"}
	var sum := 0
	var phases := {}
	for day in range(1,169):
		var focus := Activity.training_focus(p,day)
		assert(focus in [-1,0,1])
		sum+=focus
		phases[focus]=int(phases.get(focus,0))+1
	assert(sum==0 and phases[-1]==56 and phases[0]==56 and phases[1]==56)
	var a := {"id":"a","career_life":{"relations":{"b":9,"retired":5,"a":8},"social_bonds":{"b":{"trust":120,"tension":null,"games":5,"wins":99,"status":"FRIEND"},"retired":{},"a":{}}}}
	var b := {"id":"b","career_life":{"relations":{"a":9},"social_bonds":{"a":{"trust":120,"tension":null,"games":5,"wins":99,"status":"FRIEND"}}}}
	var c := Schema.normalize({"player_name":"LifeProbe","elo":1500,"faceit_players":[a,b]})
	var players: Array=c["faceit_players"]
	var life: Dictionary=players[0]["career_life"]
	assert(life["relations"].size()==2 and life["social_bonds"].size()==2)
	assert(life["relations"].has("retired") and life["social_bonds"].has("retired"),"Retired contacts must survive normalization.")
	assert(life["social_bonds"]["b"]["wins"]==5 and life["social_bonds"]["b"]["tension"]==0)
	assert(Parties.friends(players[0],players[1]))
	assert(Parties.bond(players[0],players[1])["trust"]==100)
	players[1]["career_life"]["social_bonds"]["a"]["trust"]=20
	players[1]["career_life"]["social_bonds"]["a"]["status"]="FORMER"
	players[1]["career_life"]["social_bonds"]["a"]["last_day"]=7
	Schema.reconcile_npc_bonds({"a":players[0],"b":players[1]})
	assert(not Parties.friends(players[0],players[1]) and not Parties.friends(players[1],players[0]))
	assert(Parties.bond(players[0],players[1])["trust"]==20)
	Schema.prune_npc_contacts({"a":players[0]})
	assert(life["social_bonds"].has("b") and life["social_bonds"].has("retired"))
	assert(life["relations"].has("b") and life["relations"].has("retired"))
	var rival_save: Dictionary={}
	for day in range(1,21):
		var result: Dictionary={"scoreboard":[{"id":"you"},{"id":"rival"}],"lobby":{"theirs":[{"id":"rival","name":"Rival"}]},"won":true,"map":"de_dust2","our_score":16,"enemy_score":10,"rounds":[]}
		CareerMemories.rivals(rival_save,result,day,{})
	assert(rival_save["rivals"]["rival"]["recent"].size()==20,"Rival memory must retain the complete match timeline.")
	print("PASS: balanced NPC career focus, full retired-contact preservation and unlimited rival match memory")
	quit()
