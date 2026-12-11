extends SceneTree
const M=preload("res://scripts/identity_encounter_memory.gd")
const E=preload("res://scripts/identity_encounters.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
func add(c: Dictionary,event: String,day: int,hero: bool=true,settled: bool=true) -> void:
	var board: Array=[]
	var stamps: Dictionary={}
	for i in range(10):
		var id: String="you" if hero and i==0 else "npc_%d"%(i+1)
		var uid: String="uid_%d"%i
		var nick: String="Player%d"%i
		var row: Dictionary={"id":id,"name":nick,"team":int(i>=5),"role":"ENTRY","elo_before":1000,"elo_after":1025,"elo_delta_actual":25}
		if not settled and i==9: row.erase("elo_delta_actual")
		board.append(row)
		stamps[id]={"account_uid":uid,"operator_id":id,"slot":"main" if id=="you" else id,"nick":nick,"owner_id":"SECRET"}
	c["profile_match_archive"]["maps"][event]={"day":day,"map":"Mirage","our_score":13,"enemy_score":9,"scoreboard":board}
	c["profile_match_archive"]["identity_by_match"][event]=stamps
func _initialize() -> void:
	var c: Dictionary={"profile_match_archive":{"maps":{},"identity_by_match":{}},M.FIELD:{"you":{"npc_2":{"link_name":{"old":{"value":"Nick"}}}}}}
	add(c,"1",2,true,false)
	check(not M.remember_settled(c,"1"),"partial settlement rejected")
	check(not c[M.FIELD]["you"].has(M.BRANCH),"no early knowledge")
	c["profile_match_archive"]["maps"]["1"]["scoreboard"][9]["elo_delta_actual"]=25
	check(M.remember_settled(c,"1"),"complete settlement accepted")
	check(c[M.FIELD].size()==10,"only ten participants")
	check(c[M.FIELD]["you"]["npc_2"]["link_name"]["old"]["value"]=="Nick","stage 6 knowledge preserved")
	check(c[M.FIELD]["you"][M.BRANCH]==["1"] and c[M.FIELD]["npc_2"][M.BRANCH]==["1"],"human NPC parity")
	check(not M.remember_settled(c,"1"),"replay idempotent")
	check(M.history(c,"you",[],2)==[{"profile_match_id":"1"}],"memory independent of account history")
	check(M.history(c,"npc_2",[],2)==M.history(c,"you",[],2),"NPC same reader")
	check(M.history(c,"npc_99",[{"profile_match_id":"1"}],2).is_empty(),"foreign bought history denied")
	check(M.history(c,"you",[],1).is_empty(),"future knowledge denied")
	add(c,"2",3,false)
	check(M.remember_settled(c,"2"),"NPC-only match remembered")
	check(M.history(c,"you",[{"profile_match_id":"2"}],3)==[{"profile_match_id":"1"}],"foreign match not inherited")
	check(M.history(c,"npc_2",[],3).size()==2,"NPC autonomous memory")
	var used: Dictionary={}
	M.retain(c,used)
	check(used.has("1") and used.has("2"),"archive prune references")
	var saved: Dictionary=JSON.parse_string(JSON.stringify(c))
	check(not M.remember_settled(saved,"1"),"JSON replay")
	check(M.history(saved,"npc_2",[],3)==M.history(c,"npc_2",[],3),"JSON read")
	add(c,"3",4)
	c["profile_match_archive"]["maps"]["3"]["scoreboard"][0]["elo_after"]=999
	check(not M.remember_settled(c,"3"),"inconsistent Elo proof rejected")
	add(c,"4",4)
	c["profile_match_archive"]["identity_by_match"]["4"]["npc_2"]["operator_id"]="npc_999"
	check(not M.remember_settled(c,"4"),"mismatched operator rejected")
	add(c,"5",4)
	c["_world_generation_active"]=true
	check(not M.remember_settled(c,"5"),"prehistory generation ignored")
	c.erase("_world_generation_active")
	add(c,"6",4)
	c[M.FIELD]["npc_2"][M.BRANCH]="damaged"
	check(M.remember_settled(c,"6"),"valid observers still recorded")
	check(c[M.FIELD]["npc_2"][M.BRANCH]=="damaged","malformed branch retained")
	check(M.history(c,"npc_2",[{"profile_match_id":"1"}],4).size()==1,"legacy fallback available")
	for i in range(7,30):
		add(c,str(i),i)
		M.remember_settled(c,str(i))
	check(c[M.FIELD]["you"][M.BRANCH].size()==20 and c[M.FIELD]["you"][M.BRANCH][0]=="10","existing 20-match window")
	check(not M.remember_settled(c,"1"),"old replay cannot displace new memory")
	var before:=c.duplicate(true)
	M.history(c,"you",[],29)
	M.retain(c,{})
	check(c==before,"read-only projections")
	print("Identity encounter memory: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
