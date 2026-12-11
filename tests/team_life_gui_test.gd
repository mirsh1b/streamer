extends SceneTree
const Game=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const A=preload("res://scripts/faceit_accounts.gd")
const R=preload("res://scripts/amateur_roster.gd")
const TL=preload("res://scripts/team_life.gd")
const TP=preload("res://scripts/team_promotion.gd")
const C=preload("res://scripts/amateur_circuit.gd")
const Market=preload("res://scripts/club_market.gd")
const Roles=preload("res://scripts/role_system.gd")
const Attr=preload("res://scripts/player_attributes.gd")
const Form=preload("res://scripts/player_form.gd")
const Calendar=preload("res://scripts/career_calendar.gd")
const Pro=preload("res://scripts/pro_career.gd")
var game: Control
func _initialize() -> void: call_deferred("run")
func settle() -> void:
	for i in range(5): await process_frame
	await create_timer(0.1).timeout
func snap(name: String, target: String="") -> void:
	await settle()
	var scroll:=game.get("page_scroll") as ScrollContainer
	if not target.is_empty():
		var control:=game.find_child(target,true,false) as Control
		assert(is_instance_valid(control),target)
		scroll.ensure_control_visible(control)
		await settle()
	assert(not scroll.get_h_scroll_bar().visible,"Horizontal overflow: "+name)
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("/mnt/data/team_life_"+name+".png")==OK)
func click(name: String) -> void:
	var b:=game.find_child(name,true,false) as Button
	assert(is_instance_valid(b) and not b.disabled,name)
	(game.get("page_scroll") as ScrollContainer).ensure_control_visible(b)
	await settle()
	# Actual GUI mouse events, rather than calling gameplay methods.
	var at:=b.get_global_rect().get_center()
	var down:=InputEventMouseButton.new()
	down.button_index=MOUSE_BUTTON_LEFT
	down.pressed=true
	down.position=at
	down.global_position=at
	root.push_input(down,true)
	await process_frame
	var up:=down.duplicate() as InputEventMouseButton
	up.pressed=false
	root.push_input(up,true)
	await settle()
func run() -> void:
	print("GUI: start actual main scene")
	var saves:=root.get_node("SaveManager")
	var path:="user://team_life_gui_%d.json"%Time.get_ticks_usec()
	saves.set("save_path",path)
	var initial:=Game.fresh_career()
	initial["day"]=80
	initial["player_name"]="TeamLifeQA"
	initial["role_choice_confirmed"]=true
	initial["matches"]=100
	initial["elo"]=1800
	initial["skill"]=65.0
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(initial)); f.close()
	game=(load("res://scenes/main.tscn") as PackedScene).instantiate() as Control
	game.set("preferences_path",path+".cfg")
	root.add_child(game)
	assert(game.get("startup_complete"))
	game.call("_set_ui_preferences","ru",1.0,false,false)
	game.set("clock_running",false)
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i.ZERO
	root.size=Vector2i(1600,900)
	var c: Dictionary=game.get("career")
	var market:=Market.state(c)
	var ids: Array=[]
	var enemies: Array=[]
	for p in c["faceit_players"]:
		if not R.membership_reason(c,str(p["id"])).is_empty() or int(p["elo"])<1550 or int(p["elo"])>2050: continue
		if ids.size()<4: ids.append(str(p["id"]))
		elif enemies.size()<5: enemies.append(str(p["id"]))
		else: break
	assert(ids.size()==4 and enemies.size()==5)
	for id in ids: A.owner(c,id)["career_life"]["mix"]="qa_gui"
	c["living_world"]["mixes"]["qa_gui"]={"name":"NORTHLINE","roster":ids.duplicate(),"created":40,"maps":12,"wins":8,"titles":1,"vacant_since":80}
	var avg:=0.0
	for id in ids: avg+=float(A.owner(c,id)["elo"])/4.0
	c["elo"]=roundi(avg)
	while posmod(("qa_gui/application/"+str(c["day"])).hash(),10000)>=3500: c["day"]+=1
	game.set_meta("cyber_career_tab","AMATEUR")
	game.call("_show_page","CAREER")
	await snap("application","AmateurApply_qa_gui")
	await click("AmateurApply_qa_gui")
	assert(R.active(c),"Application must actually accept via UI")
	print("GUI: joined ",c["pro_career"]["amateur"]["name"]," via real mouse input")
	await snap("ui_after","TeamLifePanel")
	# Set a short, controlled scheduling fixture. Actual calendar handles time and match engines.
	var human_roles: Dictionary={}
	var human_ids: Array=["you"]+ids
	for i in range(5): human_roles[human_ids[i]]=Roles.ROLES[i]
	var human: Dictionary={"key":"qa_gui","tier":"AMATEUR","ids":human_ids,"roles":human_roles}
	for id in ids: Form.ensure(A.owner(c,id))["fatigue"]=0.0
	Form.ensure(c)["fatigue"]=0.0
	var training_day:=int(c["day"])
	while training_day<int(c["day"])+365 and (Calendar.Dates.weekday(training_day)!=1 or not ids.all(func(id):return TL.available(c,A.owner(c,id),training_day))): training_day+=1
	assert(training_day<int(c["day"])+365)
	c["day"]=training_day
	var reserve: Dictionary={}
	for id in ids: reserve[id]=true
	TL.state(c)["plan"]={"day":training_day,"sessions":[{"kind":"TRAIN","teams":[human]}],"reserved":reserve,"settled":false}
	# Fixtures jump to a chosen date; do not replay unrelated prior tournaments.
	Calendar.Cups.state(c)["last_day"]=int(c["day"])-1
	Calendar.Cups.state(c)["next_start"]=int(c["day"])+1
	Calendar.state(c)["minute"]=1079
	Calendar.state(c)["energy"]=100
	game.call("_show_page","CAREER")
	await snap("before_training","TeamLifePanel")
	var before:=Time.get_ticks_msec()
	await Calendar.advance(c,1,false,[],self)
	assert(TL.summary(c,"qa_gui")["training"]==1)
	assert(Calendar.state(c)["minute"]==1170 and Calendar.state(c)["energy"]==72)
	print("GUI: calendar training ",Time.get_ticks_msec()-before,"ms, clock=19:30, energy=72")
	game.call("_show_page","CAREER")
	await snap("after_training","TeamLifePanel")
	for id in ids: Form.ensure(A.owner(c,id))["fatigue"]=0.0
	Form.ensure(c)["fatigue"]=0.0
	# Select an available opponent from the eligible player pool on a Thursday.
	var scrim_day:=training_day+2
	var pool: Array=[]
	for candidate in c["faceit_players"]:
		var candidate_id:=str(candidate["id"])
		if candidate_id in ids or not R.membership_reason(c,candidate_id).is_empty(): continue
		if int(candidate["elo"])<1300 or int(candidate["elo"])>2400: continue
		pool.append(candidate_id)
		if pool.size()>=120: break
	while scrim_day<training_day+365:
		if Calendar.Dates.weekday(scrim_day)==3 and ids.all(func(id):return TL.available(c,A.owner(c,id),scrim_day)):
			enemies=[]
			for id in pool:
				var person:=A.owner(c,id)
				person["career_life"]["mix"]="qa_enemy"
				if TL.available(c,person,scrim_day): enemies.append(id)
				person["career_life"]["mix"]=""
				if enemies.size()==5: break
			if enemies.size()==5: break
		scrim_day+=1
	assert(scrim_day<training_day+365 and enemies.size()==5,"Find common free day")
	for id in enemies: A.owner(c,id)["career_life"]["mix"]="qa_enemy"
	c["living_world"]["mixes"]["qa_enemy"]={"name":"VECTOR","roster":enemies.duplicate(),"created":40,"maps":10,"wins":5,"titles":0}
	c["day"]=scrim_day
	var enemy_roles: Dictionary={}
	for i in range(5): enemy_roles[enemies[i]]=Roles.ROLES[i]
	var enemy: Dictionary={"key":"qa_enemy","tier":"AMATEUR","ids":enemies,"roles":enemy_roles}
	reserve={}
	for id in ids+enemies: reserve[id]=true
	TL.state(c)["plan"]={"day":scrim_day,"sessions":[{"kind":"SCRIM","teams":[human,enemy]}],"reserved":reserve,"settled":false}
	# Fixtures jump to a chosen date; do not replay unrelated prior tournaments.
	Calendar.Cups.state(c)["last_day"]=int(c["day"])-1
	Calendar.Cups.state(c)["next_start"]=int(c["day"])+1
	Calendar.state(c)["minute"]=1079
	Calendar.state(c)["energy"]=100
	Calendar.state(c)["matches"]=0
	Calendar.state(c)["matches_since_break"]=0
	var elo:=int(c["elo"])
	var matches:=int(c["matches"])
	before=Time.get_ticks_msec()
	await Calendar.advance(c,1,false,[],self)
	assert(TL.summary(c,"qa_gui")["scrims"]==1)
	assert(int(c["elo"])==elo and int(c["matches"])==matches)
	assert(Calendar.state(c)["minute"]==1140 and Calendar.state(c)["energy"]==80)
	print("GUI: actual scrim ",TL.summary(c,"qa_gui")["history"][0]["detail"]," ",Time.get_ticks_msec()-before,"ms")
	game.call("_show_page","CAREER")
	await snap("after_scrim","TeamLifePanel")
	root.size=Vector2i(1280,720)
	await snap("small","TeamLifePanel")
	root.size=Vector2i(1600,900)
	await human_contract(c,human_ids,ids)
	game.call("_open_club_page",str(Pro.state(c)["contract"]["tag"]))
	await snap("pro_club","TeamLifePanel")
	print("PASS real main scene, mouse application, calendar training and actual scrim, 1600x900 and 1280x720")
	game.queue_free(); await process_frame; quit()

func human_contract(c: Dictionary,human_ids: Array,ids: Array) -> void:
	# Separate controlled contract fixture, not career results from the scrim.
	var day:=int(c["day"])
	c["elo"]=2500
	c["skill"]=75.0
	for role in Roles.ROLES: c["role_skills"][role]=85.0
	var ps:=Pro.state(c)
	ps["professionalism"]=90.0
	ps["reputation"]=80.0
	ps["tournament_maps"]=8
	ps["trial"]={}
	ps["contract"]={}
	for id in ids:
		var p:=A.owner(c,id)
		p["elo"]=2200
		p["skill"]=75.0
		for role in Roles.ROLES: p["role_skills"][role]=80.0
		Form.ensure(p)["fatigue"]=0.0
	var board: Array=[]
	for id in human_ids: board.append({"id":id,"team":0})
	var maps: Array=[]
	for i in range(4): maps.append({"winner":[0,0,1,0][i],"map":Attr.MAPS[i],"scoreboard":board.duplicate(true)})
	var event: Dictionary={"start":day-28,"teams":[{"key":"player","roster":human_ids}],"champion":0,"results":[{"a":0,"b":1,"kind":"PLAYED","round":0,"maps":maps.slice(0,1)},{"a":0,"b":1,"kind":"PLAYED","round":1,"best_of":3,"maps":maps.slice(1)}]}
	var second:=event.duplicate(true); second["start"]=day-14
	C.state(c)["archive"]=[event,second]
	C.state(c)["event"]={}
	var group:=TP.group(c,"player",day)
	assert(not group.is_empty(),"Human group eligibility: "+str(Pro.assessment(c,0)))
	var tag:=str(Game.scene_rosters()[0]["teams"][0]["tag"])
	var club:=Market.club(c,tag)
	club["cash"]=100000
	for role in group["roles"]:
		for d in club["roster"]:
			if d["role"]==role:
				d["end"]=day+1
				A.owner(c,str(d["id"]))["role_skills"][role]=40.0
				break
	var offer:=TP.club_plan(c,group,tag,day+1)
	assert(not offer.is_empty(),"Human contract plan")
	TP.state(c)["offer"]=offer
	assert(TP.accept(c,true))
	c["day"]=day+1
	var before: Array=club["roster"].duplicate(true)
	club["cash"]=0
	assert(not TP.commit_group(c,offer,day+1) and club["roster"]==before and ps["contract"].is_empty())
	club["cash"]=100000
	assert(TP.commit_group(c,offer,day+1),"Actual signing")
	assert(ps["contract"]["tag"]==tag and ps["amateur"]["archived"] and ps["amateur"]["promoted_to"]==tag)
	for id in ids: assert(A.owner(c,id)["career_life"]["club"]==tag)
	assert(not TP.commit_group(c,offer,day+1))
	var starters: Array=Market.lineup(c,tag,true).map(func(p):return str(p["id"]))
	assert(TP.same(starters,human_ids),"Signed five must be selected for initial lineup: "+str(starters))
	C.state(c)["archive"]=[] # Synthetic qualification fixture must not be rendered as real bracket.
	print("PASS human + four NPC contracts, rollback on lost funding and duplicate guard: ",tag)
