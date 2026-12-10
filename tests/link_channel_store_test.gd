extends SceneTree

const Store=preload("res://scripts/link_channel_store.gd")
const Rules=preload("res://scripts/faceit_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c := {"player_name":"LinkProbe","day":1,"elo":650,"calendar":{"minute":480},"faceit_players":[]}
	var group: String=Rules.COMMUNITIES[0]
	assert(not Store.post(c,group,"hello"))
	assert(not Store.set_membership(c,group,true))
	assert(not Store.register(c,"x"))
	assert(Store.register(c,"LinkProbe"))
	assert(Store.set_membership(c,group,true))
	assert(str(Rules.social(c)["community"]).is_empty())
	assert(not Store.post(c,group,"   "))
	assert(not Store.post(c,group,"x".repeat(301)))
	assert(Store.post(c,group,"hello"))
	assert(not Store.post(c,group,"hello"))
	assert(Store.posts(c,group)[0]["name"]=="LinkProbe")
	assert(Store.register(c,"NewLinkName"))
	assert(Store.posts(c,group)[0]["name"]=="LinkProbe")
	var id := "npc_0999"
	group=Rules.community_for(id)
	var people := {id:{"npc_category":"FACEIT","name":"SyntheticProbe"}}
	var result := {"scoreboard":[{"id":id,"name":"SyntheticProbe","team":0}],"won":true,"map":"MIRAGE","our_score":13,"enemy_score":8}
	var chosen := ""
	for i in range(1000):
		var candidate := "test-%d"%i
		if posmod((candidate+"/link-public").hash(),100)<8:
			chosen=candidate
			break
	assert(not chosen.is_empty())
	var before := Store.posts(c,group).size()
	Store.observe(c,chosen,result,people,1,600)
	assert(Store.posts(c,group).size()==before+1)
	assert(Store.message(Store.posts(c,group).back(),"ru").contains("13:8"))
	Store.observe(c,chosen,result,people,1,660)
	assert(Store.posts(c,group).size()==before+1)
	people[id]["public_handle"]="real_reference"
	Store.observe(c,chosen+"2",result,people,1,720)
	assert(Store.posts(c,group).size()==before+1)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(Store.state(restored)["nickname"]=="NewLinkName")
	assert(Store.posts(restored,group).size()==before+1)
	for i in range(120): Store.append(restored,group,{"id":"you","text":str(i)})
	assert(Store.posts(restored,group).size()==Store.MAX_POSTS)
	print("PASS: LINK public posts, membership, length, dedupe, real match result, persistence and cap")
	quit()
