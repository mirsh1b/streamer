extends SceneTree
const Respect = preload("res://scripts/player_respect.gd")
const Names = preload("res://scripts/npc_nicknames.gd")
func _initialize() -> void:
	var c := {"day":1,"elo":650,"matches":0,"faceit_players":[]}
	assert(Respect.score(c)==0.0)
	var grinder := {"id":"npc_0999","elo":3500,"matches":2000}
	var top50 := Respect.score(c,grinder,50)
	var top10 := Respect.score(c,grinder,10)
	assert(top50<20.0 and top10>top50+10.0)
	var legend := {"id":"npc_%04d" % Names.NAMES.find("s1mple"),"name":"s1mple","elo":1800,"matches":20}
	assert(Respect.score(c,legend,500)>=94.0)
	var fake := {"id":"npc_20000","name":"s1mple","elo":1800,"matches":20}
	assert(Respect.score(c,fake,500)<20.0)
	c["annual_awards"]={"honors":{"you":{"titles":5,"t1_titles":3,"mvps":4,"t1_mvps":3,"top20":3,"top5":2,"number_one":1}}}
	var champion := Respect.score(c)
	assert(champion>=65.0)
	c["faceit_accounts"]={"active":"alt","own":{"main":{"data":{"elo":650,"matches":0}}},"npc":{}}
	assert(Respect.score(c)>=champion and Respect.score(c,{},0,true)<20.0)
	assert(Respect.party_bonus(90)>Respect.party_bonus(10))
	assert(Respect.selection_bonus(90)>Respect.selection_bonus(10))
	c["faceit_players"]=[grinder]
	Respect.refresh_ladder(c)
	var prior: Dictionary = c["respect_ladder"].duplicate(true)
	Respect.refresh_ladder(c)
	assert(prior==c["respect_ladder"])
	assert(int(prior[grinder["id"]]["best_rank"])==1)
	print("PASS respect: rookie, ladder thresholds, legacy, achievements, alt privacy and idempotent ranks")
	quit()
