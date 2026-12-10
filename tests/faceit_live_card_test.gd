extends SceneTree
const Card=preload("res://scripts/faceit_live_card.gd")
const Data=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const Live=preload("res://scripts/live_faceit.gd")
const Art=preload("res://scripts/visual_assets.gd")

func _initialize(): call_deferred("_run")

func _run():
	var fixtures: Array=[]
	for i in range(7): fixtures.append({"id":str(i),"rounds":1,"finished":false})
	var rev := Card.visible_revision(fixtures,0,fixtures[0],[])
	fixtures[6]["rounds"]=2
	assert(Card.visible_revision(fixtures,0,fixtures[0],[])==rev)
	fixtures[0]["rounds"]=2
	assert(Card.visible_revision(fixtures,0,fixtures[0],[])!=rev)
	var c := Data.fresh_career()
	World.ensure_world(c)
	c["calendar"]={"minute":1140}
	var live:=Live.new()
	live.ensure(c,1,19,[],1140)
	live.advance(c,1140,9)
	var games:=live.all_games(c)
	assert(not games.is_empty())
	var count:=int(c["matches"])
	var elo:=int(c["elo"])
	var state_before:=JSON.stringify(live.state(c))
	var cards:Array[Button]=[]
	for g in games.slice(0,4):
		var button:=Button.new()
		root.add_child(button)
		button.size=Vector2(244,80)
		var result:=live.match_result(g)
		Card.style(button,g,result,Art.map_art(str(g["lobby"]["map"])),cards.is_empty(),true)
		cards.append(button)
		assert(button.find_child("LiveCardScore",true,false).text=="%d : %d"%[result["our_score"],result["enemy_score"]])
	assert(JSON.stringify(live.state(c))==state_before)
	var node:=cards[0].find_child("LiveCardScore",true,false)
	live.advance(c,1149,3)
	for i in range(cards.size()):
		var result:=live.match_result(games[i])
		Card.refresh_score(cards[i],games[i],result,true)
		assert(cards[i].find_child("LiveCardScore",true,false).text=="%d : %d"%[result["our_score"],result["enemy_score"]])
	assert(cards[0].find_child("LiveCardScore",true,false)==node)
	assert(int(c["matches"])==count and int(c["elo"])==elo)
	for i in range(5): await process_frame
	for button in cards:
		var score_label := button.find_child("LiveCardScore",true,false) as Label
		var score_rect:=score_label.get_global_rect()
		assert(score_rect.size.x>=30 and button.get_global_rect().encloses(score_rect))
		assert(button.find_child("LiveCardStatus",true,false).size.x>=20)
		assert(score_label.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	print("PASS: actual simulated matches, live scores, retained controls, narrow layout, off-page refresh and no player mutation")
	root.get_node("Soundtrack").call("shutdown")
	quit()
