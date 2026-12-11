extends SceneTree

# Actual background-day path: conflict injected only in the temporary fixture
# while the cooperative engine workers are running. No production test hooks.
var checks := 0
var failures := 0
var changed := false
var old_roster: Array=[]
const KEY := "_identity_at_start"

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok

func _initialize() -> void:
	call_deferred("_run")

func fixture() -> Dictionary:
	var Data: Script=load("res://scripts/game_data.gd")
	var Schema: Script=load("res://scripts/save_schema.gd")
	var Accounts: Script=load("res://scripts/faceit_accounts.gd")
	var c: Dictionary=Data.call("fresh_career")
	c["player_name"]="BackgroundQA"
	c["day"]=21
	c["pro_career"]={"balance":30000}
	c["skin_market"]={"npc":{}}
	c["faceit_players"]=[]
	for i in range(1200,1300):
		var id := "npc_%04d"%i
		var elo := 650+i%100
		c["faceit_players"].append({"id":id,"name":"qa_%d"%i,"elo":elo,"matches":0,"peak_elo":elo,"history":[],"skill":35.0,"faceit_account_uid":"fixture_"+id,"faceit_no_account":false,"npc_category":"STREAMER","development":{"age":23},"condition":{"fatigue":0.0,"strain":0.0},"life_preferences":{"FACEIT":2.5},"life_rhythm_v2":{"day":21,"focus":"FACEIT","factors":{"FACEIT":1.8},"event":{}},"career_life":{"club":"","peak_elo":elo}})
		c["skin_market"]["npc"][id]={"balance":1000,"reserve":0}
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	return c

func replace_uids(c: Dictionary) -> void:
	for p in c["faceit_players"]:
		p["faceit_account_uid"]="replacement_"+str(p["id"])
	changed=true

func replace_records(c: Dictionary) -> void:
	old_roster=c["faceit_players"]
	c["faceit_players"]=old_roster.duplicate(true)

func _run() -> void:
	var World: Script=load("res://scripts/faceit_world.gd")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world-source="):
			World=load(arg.trim_prefix("--world-source="))
	var Schema: Script=load("res://scripts/save_schema.gd")
	var c := fixture()
	World.call("_background_day",c,[],21)
	var maps := int(c["background_simulation"]["last_maps"])
	var rounds := int(c["background_simulation"]["last_rounds"])
	var played := 0
	for p in c["faceit_players"]: played+=int(p["matches"])
	check(maps>0 and rounds>0,"normal day settles actual maps")
	check(played==maps*10,"all ten participants receive match history")
	check(c.get("recovery_background_results",[]).is_empty(),"normal day has no recovery entries")
	print("BASELINE MAPS: ",maps," ROUNDS: ",rounds)
	var normal := c.duplicate(true)
	check(c.get("profile_match_archive",{}).get("background_settlement_receipts",{}).size()==maps,"one private receipt per settled map")
	c=fixture()
	var before: Dictionary={}
	for p in c["faceit_players"]: before[p["id"]]=[p["elo"],p["matches"],p["history"].duplicate(true)]
	call_deferred("replace_uids",c)
	await World.call("_background_day",c,[],21,self)
	check(changed,"injected account changes during cooperative batch")
	var recovery: Array=c.get("recovery_background_results",[])
	check(c.get("profile_match_archive",{}).get("background_settlement_receipts",{}).is_empty(),"quarantined maps have no completion receipt")
	check(recovery.size()==maps,"all conflicting compact results retained")
	var totals: Dictionary=c["background_simulation"]
	check(int(totals["last_maps"])==0 and int(totals["last_rounds"])==0,"only settled maps and rounds count")
	var unchanged := true
	for p in c["faceit_players"]:
		if before[p["id"]]!=[p["elo"],p["matches"],p["history"]]: unchanged=false
	check(unchanged,"no incorrect Elo, match counts or history")
	check(c.get("profile_match_archive",{}).get("maps",{}).is_empty(),"no public archive for unapplied match")
	var intact := not recovery.is_empty()
	for r in recovery:
		if r.get("recovery_reason")!="STALE_SESSION" or r.get("scoreboard",[]).size()!=10 or r.get("recovery_job",{}).get("lobby",{}).get(KEY,{})!=r.get("lobby",{}).get(KEY,{}): intact=false
	check(intact,"original compact results and combat inputs preserved")
	var restored: Dictionary=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	check(restored.get("recovery_background_results",[]).size()==maps,"conflicts survive reload")
	# A same-boundary deep copy is not an account transfer. All original
	# matches should settle exactly once into the new authoritative records.
	c=fixture()
	call_deferred("replace_records",c)
	await World.call("_background_day",c,[],21,self)
	var new_maps := int(c["background_simulation"]["last_maps"])
	played=0
	for p in c["faceit_players"]: played+=int(p["matches"])
	var old_played := 0
	for p in old_roster: old_played+=int(p["matches"])
	check(new_maps==maps and played==maps*10,"equivalent replaced records settle all matches exactly once")
	check(old_played==0,"detached roster receives no match settlement")
	check(c.get("recovery_background_results",[]).is_empty(),"no recovery entry for equivalent record copy")
	check(c["faceit_players"]==normal["faceit_players"],"rebound participants have identical progression and history")
	check(c["profile_match_archive"]==normal["profile_match_archive"],"rebound archive identical to normal day")
	var prior := c.duplicate(true)
	World.call("_background_day",c,[],21)
	check(c==prior,"completed day cannot settle again in memory")
	var loaded: Dictionary=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	check(loaded.get("profile_match_archive",{}).get("background_settlement_receipts",{}).size()==maps,"receipts survive schema normalization")
	prior=loaded.duplicate(true)
	World.call("_background_day",loaded,[],21)
	check(loaded==prior,"completed day cannot settle again after normalization")
	World.call("_background_day",loaded,[],22)
	check(int(loaded["background_simulation"]["identity_completed_day"])==22,"next day still runs normally")
	print("IDENTITY BACKGROUND DAY: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
