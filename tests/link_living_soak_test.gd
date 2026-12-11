extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")

const Data=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const G=preload("res://scripts/link_group_store.gd")
const L=preload("res://scripts/link_living_groups.gd")
const C=preload("res://scripts/link_channel_store.gd")
const P=preload("res://scripts/link_chat_pacing.gd")

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	C.register(c,"SoakProbe")
	var start := Time.get_ticks_msec()
	var initial_matches := int(c["matches"])
	var initial_elo := int(c["elo"])
	var initial_maps := int(c.get("background_simulation",{}).get("maps",0))
	var day_start := int(c["day"])
	var max_groups := 0
	var max_history := 0
	for day in range(day_start+1,day_start+31):
		c["day"]=day
		World.advance_world(c)
		var state := G.state(c)
		var groups := 0
		var sessions := 0
		var plans := 0
		var posts := 0
		for key in state["groups"]:
			var row: Dictionary=state["groups"][key]
			if not L.npc_group(row): continue
			groups+=1
			assert(row["members"].size() in [2,3])
			assert(not G.allowed(c,key),"NPC-only chat must remain private")
			assert(not bool(row.get("player_member",false)))
			sessions+=int(row.get("played_sessions",0))
			if not row.get("plan",{}).is_empty(): plans+=1
			var history: Array=state["history"].get(key,[])
			posts+=history.size()
			max_history=maxi(max_history,history.size())
			assert(history.size()<=G.MAX_POSTS)
			var seen := {}
			for msg in history:
				assert(msg["id"] in row["members"])
				assert(not seen.has(msg["match_id"]))
				seen[msg["match_id"]]=true
		assert(groups<=L.MAX_NPC_GROUPS)
		var pace: Dictionary=c.get("link_chat_pacing",{})
		assert(int(pace.get("counts",{}).get("public",0))<=P.PUBLIC_DAILY)
		assert(int(pace.get("counts",{}).get("private",0))<=P.PRIVATE_DAILY)
		assert(int(c["matches"])==initial_matches and int(c["elo"])==initial_elo)
		max_groups=maxi(max_groups,groups)
		print("DAY ",day-day_start," | matches ",int(c.get("background_simulation",{}).get("maps",0))-initial_maps," | groups ",groups," | plans ",plans," | fulfilled ",sessions," | private posts ",posts," | elapsed ms ",Time.get_ticks_msec()-start)
		Report.day(day-day_start,30,{"matches":int(c.get("background_simulation",{}).get("maps",0))-initial_maps,"groups":groups,"plans":plans,"fulfilled":sessions,"private_posts":posts,"elapsed_ms":Time.get_ticks_msec()-start})
	assert(max_groups>0,"Expected NPC-only groups to arise from real long-term matches")
	print("PASS LINK 30-day soak: ",max_groups," groups, max history ",max_history," and unchanged human Elo/matches")
	quit()
