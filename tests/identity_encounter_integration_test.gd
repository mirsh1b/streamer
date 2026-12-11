extends SceneTree
const Archive=preload("res://scripts/profile_match_archive.gd")
const Memory=preload("res://scripts/identity_encounter_memory.gd")
const Evidence=preload("res://scripts/identity_boost_evidence.gd")
const Suspicion=preload("res://scripts/identity_account_suspicion.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
func game(c: Dictionary,day: int,role: String="ENTRY",rating: float=1.0,version: int=2,hs: int=3,map_name: String="Mirage",remember: bool=true) -> String:
	var board: Array=[]
	var stamps: Dictionary={}
	for i in range(10):
		var id: String="you" if i==0 else "npc_%d"%i
		var nick: String="Player%d"%i
		board.append({"id":id,"name":nick,"team":int(i>=5),"role":role if i==1 else "ENTRY","kills":10,"deaths":10,"assists":2,"headshots":hs if i==1 else 3,"rating":rating if i==1 else 1.0,"rating_model_version":version})
		stamps[id]={"account_uid":"uid_%d"%i,"operator_id":id,"owner_id":"SECRET","slot":"main" if id=="you" else id,"nick":nick}
	var event:=Archive.record(c,{"scoreboard":board,"map":map_name,"our_score":13,"enemy_score":9,"lobby":{"_identity_at_start":stamps}},day)
	if not remember: c["_world_generation_active"]=true
	for row in board: Archive.record_elo(c,event,{"id":row["id"],"elo_before":1000,"elo_after":1025,"elo_delta_actual":25})
	c.erase("_world_generation_active")
	return event
func _initialize() -> void:
	var c: Dictionary={}
	for i in range(3): game(c,1)
	game(c,2,"AWP",1.8,2,8)
	check(Suspicion.summary(c,"you","uid_1",2)["support"]==0,"same-day streak not a baseline")
	check(Memory.has_encounter(c,"you","uid_1",[],2),"account-independent familiarity")
	check(not Memory.has_encounter(c,"npc_outsider","uid_1",[],2),"stranger has no familiarity")
	var d: Dictionary={}
	for day in range(1,4): game(d,day)
	var fourth:=game(d,4,"AWP",1.9,2,8)
	var actual:=Suspicion.summary(d,"you","uid_1",4)
	check(actual["support"]==2 and actual["state"]=="UNKNOWN","two channels in one match cannot confirm")
	check(actual==Suspicion.summary(d,"npc_2","uid_1",4),"same autonomous human/NPC evidence")
	check(Suspicion.summary(d,"npc_6","uid_1",4)["support"]==0,"opposing player not direct teammate baseline")
	var history: Array=Memory.history(d,"you",[],4)
	var reconstructed:=Evidence.observations(d,"you","uid_1",history,4)
	check(reconstructed.size()>0,"legacy derivation would otherwise overlap")
	check(Evidence.report(d,"you","uid_1",history,4)==actual,"no double count from two producers")
	check(Evidence.report(d,"you","uid_1",[],4)==actual,"switch account retains actual evidence")
	check(not Evidence.discuss(d,"npc_2","you","uid_1",[],"ask:1",4,true),"weak evidence cannot spread rumor")
	var saved: Dictionary=JSON.parse_string(JSON.stringify(d))
	check(Evidence.report(saved,"you","uid_1",[],4)==actual,"JSON round trip")
	var mixed: Dictionary={}
	for day in range(1,4): game(mixed,day,"ENTRY",1.0,1,3,"Nuke")
	game(mixed,4,"AWP",2.0,2,8,"Mirage")
	check(Suspicion.summary(mixed,"you","uid_1",4)["support"]==0,"different map and rating model not comparable")
	var bad: Dictionary={}
	for day in range(1,4): game(bad,day)
	game(bad,4,"AWP",1.0,2,15)
	check(Suspicion.summary(bad,"you","uid_1",4)["support"]==0,"invalid headshot counts rejected")
	var legacy: Dictionary={}
	var rows: Array=[]
	for day in range(1,5): rows.append({"profile_match_id":game(legacy,day,"ENTRY" if day<4 else "AWP",1.0 if day<4 else 1.9,2,3,"Mirage",false)})
	check(Evidence.report(legacy,"you","uid_1",rows,4)["support"]==2,"old authorized history still usable")
	check(Evidence.report(legacy,"npc_outsider","uid_1",rows,4)["support"]==0,"foreign history not inherited")
	Suspicion.observe(legacy,"you","uid_1","ranked:4",4,"STYLE",false)
	var view:=Evidence.report(legacy,"you","uid_1",rows,4)
	check(view["support"]==0 and view["counter"]==1,"event-time observation supersedes reconstruction")
	Suspicion.observe(legacy,"you","uid_1","match:4",4,"STYLE",false)
	check(Evidence.report(legacy,"you","uid_1",rows,4)["counter"]==1,"namespace duplicates collapse")
	Suspicion.observe(legacy,"you","uid_1","match:4",4,"STYLE",true)
	check(Evidence.report(legacy,"you","uid_1",rows,4)["ambiguous"]==1,"conflicting saved versions excluded")
	var before:=legacy.duplicate(true)
	Evidence.report(legacy,"you","uid_1",rows,4)
	check(before==legacy,"report does not mutate evidence")
	# Familiarity survives eviction of the old full-match references.
	var long_memory: Dictionary={}
	for day in range(1,4): game(long_memory,day)
	for day in range(4,27):
		var unrelated:=game(long_memory,day,"ENTRY",1.0,2,3,"Mirage",false)
		# Distinct people and accounts, same physical observer.
		var archive: Dictionary=long_memory["profile_match_archive"]
		var card: Dictionary=archive["maps"][unrelated]
		var stamps: Dictionary=archive["identity_by_match"][unrelated]
		for row in card["scoreboard"]:
			if row["id"]=="you": continue
			var old_id: String=row["id"]
			var fresh_id: String="npc_%d"%(100+day*10+int(old_id.trim_prefix("npc_")))
			var stamp: Dictionary=stamps[old_id]
			stamps.erase(old_id)
			row["id"]=fresh_id
			stamp["operator_id"]=fresh_id
			stamp["slot"]=fresh_id
			stamp["account_uid"]="unrelated_"+fresh_id
			stamps[fresh_id]=stamp
		Memory.remember_settled(long_memory,unrelated)
	check(not "1" in Memory.references(long_memory,"you"),"old match reference evicted")
	long_memory=JSON.parse_string(JSON.stringify(long_memory))
	game(long_memory,27,"AWP",1.9,2,8)
	check(Suspicion.summary(long_memory,"you","uid_1",27)["support"]==2,"familiar teammate survives unrelated games and reload")
	check(Suspicion.summary(long_memory,"npc_6","uid_1",27)["support"]==0,"long memory never uses enemy observations")
	# The visible history must not count more observations than the summary.
	var timeline_case: Dictionary={}
	Suspicion.observe(timeline_case,"you","uid_1","ranked:1",2,"STYLE",true)
	Suspicion.observe(timeline_case,"you","uid_1","match:1",2,"STYLE",true)
	Suspicion.observe(timeline_case,"you","uid_1","ranked:2",2,"STYLE",true)
	Suspicion.observe(timeline_case,"you","uid_1","ranked:3",2,"STYLE",false)
	var dated:=Suspicion.timeline(timeline_case,"you","uid_1",2)
	check(dated.size()==1 and dated[0]["kind"]=="DISPUTED","same day disagreement is one disputed observation")
	check(Suspicion.summary(timeline_case,"you","uid_1",2)["support"]==0,"disputed day does not support suspicion")
	check(Evidence.report(legacy,"npc_6","uid_1",rows,4)["support"]==0,"legacy opponent cannot become teammate evidence")
	var dossier:=Evidence.dossier(legacy,"you","uid_1",rows,4)
	check(dossier["summary"]==Evidence.report(legacy,"you","uid_1",rows,4),"profile and conversation use the same report")
	check(dossier["timeline"].any(func(row): return row["kind"]=="DISPUTED"),"merged profile retains disputed observations")
	var duplicate_case: Dictionary={}
	check(Suspicion.observe(duplicate_case,"you","uid_1","ranked:1",2,"STYLE",true),"first observation accepted")
	check(not Suspicion.observe(duplicate_case,"you","uid_1","faceit-match:1",2,"STYLE",true),"namespace alias rejected at write")
	check(Suspicion._rows(duplicate_case,"you","uid_1").size()==1,"duplicate does not consume history")
	check(Suspicion.observe(duplicate_case,"you","uid_1","match:1",2,"STYLE",false),"conflicting observation retained")
	check(Suspicion.summary(duplicate_case,"you","uid_1",2)["ambiguous"]==1,"conflict still visible")
	print("Identity encounter integration: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
