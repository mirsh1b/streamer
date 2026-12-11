extends SceneTree

# Source override and overlay are local QA only; CI uses the checked-out stores.
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok
func _initialize() -> void: call_deferred("_run")
func persist(_c: Dictionary) -> bool: return true
func _run() -> void:
	var source_path := ""
	var group_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--link-overlay="):
			if not ProjectSettings.load_resource_pack(arg.trim_prefix("--link-overlay=")): printerr("FAIL: overlay"); quit(1); return
		elif arg.begins_with("--channel-source="): source_path=arg.trim_prefix("--channel-source=")
		elif arg.begins_with("--group-source="): group_path=arg.trim_prefix("--group-source=")
	var Identity: Script=load("res://scripts/identity_link.gd")
	var Channels: Script
	if source_path.is_empty(): Channels=load("res://scripts/link_channel_store.gd")
	else:
		var candidate:=GDScript.new()
		candidate.source_code=FileAccess.get_file_as_string(source_path)
		if candidate.reload()!=OK or not candidate.can_instantiate(): printerr("FAIL: candidate compile"); quit(1); return
		Channels=candidate
	var Groups: Script
	if group_path.is_empty(): Groups=load("res://scripts/link_group_store.gd")
	else:
		var candidate:=GDScript.new()
		candidate.source_code=FileAccess.get_file_as_string(group_path)
		if candidate.reload()!=OK or not candidate.can_instantiate(): printerr("FAIL: group candidate compile"); quit(1); return
		Groups=candidate
	var Rules: Script=load("res://scripts/faceit_rules.gd")
	var Data: Script=load("res://scripts/game_data.gd")
	var Schema: Script=load("res://scripts/save_schema.gd")
	var Accounts: Script=load("res://scripts/faceit_accounts.gd")
	var Trade: Script=load("res://scripts/darknet_trade.gd")
	var c: Dictionary=Data.call("fresh_career")
	c["player_name"]="LinkStageThreeQA"
	c["day"]=21
	c["calendar"]={"minute":480}
	c["pro_career"]={"balance":30000}
	c["skin_market"]={"npc":{}}
	c["faceit_players"]=[]
	for i in range(1200,1210):
		var id := "npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"qa_%d"%i,"elo":650+i%100,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""}})
		c["skin_market"]["npc"][id]={"balance":1000,"reserve":0}
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	var group: String=Rules.COMMUNITIES[0]
	check(not Channels.call("state",c)["registered"] and not Channels.call("state",c).has("link_uid"),"unregistered player has no LINK account")
	check(Channels.call("register",c,"LinkHero") and Channels.call("set_membership",c,group,true),"actual registration and community membership")
	check(Channels.call("post",c,group,"first post"),"actual public post")
	var first: Dictionary=Channels.call("posts",c,group).back().duplicate(true)
	check(first.get("link_uid")=="link:you" and first["name"]=="LinkHero","public message has independent author")
	var key: String=Groups.call("create",c,"Identity group")
	check(not key.is_empty() and Groups.call("send",c,key,"group post"),"actual LINK group")
	var group_first: Dictionary=Groups.call("messages",c,key).back().duplicate(true)
	check(group_first.get("link_uid")=="link:you" and group_first["name"]=="LinkHero","group uses independent author")
	check(Accounts.call("create",c,"FaceitQAAlt"),"actual new FACEIT account")
	check(Channels.call("state",c)["nickname"]=="LinkHero" and Channels.call("state",c)["link_uid"]=="link:you","new FACEIT account cannot rename LINK")
	check(Channels.call("post",c,group,"post from alt") and Groups.call("send",c,key,"group from alt"),"public and group chat work from alternate session")
	check(Channels.call("register",c,"LinkRenamed"),"LINK rename")
	check(Channels.call("posts",c,group)[0]==first and Groups.call("messages",c,key)[0]==group_first,"historical authors unchanged")
	var person: Dictionary=c["faceit_players"][0]
	var npc_id: String=person["id"]
	check(Identity.call("initialize_npc",person),"initialize actual NPC independent identity")
	var npc_author: Dictionary=Identity.call("npc_author",npc_id,person)
	var uid: String=Trade.call("slot_uid",c,npc_id,npc_id)
	if not check(Trade.call("publish",c,npc_id,uid,100,21),"actual NPC account listing"): quit(1); return
	var lot: String=Trade.call("public_lot",c["darknet_market"]["listings"][uid])
	if not check(Trade.call("action",c,"buy",lot,100,persist),"actual NPC to human sale"): quit(1); return
	person=Trade.call("person",c,npc_id)
	check(bool(person.get("faceit_no_account",false)) and Identity.call("npc_author",npc_id,person)==npc_author,"sale of last FACEIT account does not remove LINK")
	var bought: Dictionary=Trade.call("find",c,"you",uid)
	check(not bought.is_empty() and not bought.get("data",{}).has("link_identity"),"LINK profile not transferred with bought account")
	check(Accounts.call("sign_in",c,bought["slot"]) and Channels.call("state",c)["nickname"]=="LinkRenamed","purchased FACEIT session keeps human LINK")
	# Synthetic completed-result event isolates authorship from combat. It is not a new simulated match.
	var result := {"scoreboard":[{"id":npc_id,"name":"DifferentFaceitNick","team":0}],"won":true,"map":"MIRAGE","our_score":13,"enemy_score":8}
	var token := ""
	for i in range(1000):
		var probe := "link-identity-%d"%i
		if posmod((probe+"/link-public").hash(),100)<8 and posmod((probe+"/link-groups").hash(),100)>=8:
			token=probe
			break
	var npc_group: String=Rules.call("community_for",npc_id)
	var count: int=Channels.call("posts",c,npc_group).size()
	Channels.call("observe",c,token,result,{npc_id:person},21,900)
	var rows: Array=Channels.call("posts",c,npc_group)
	if not check(rows.size()==count+1,"actual public chat observer writes one message"): quit(1); return
	check(rows.back().get("link_uid")==npc_author["link_uid"] and rows.back()["name"]==npc_author["name"],"match nickname cannot impersonate LINK author")
	# A separate room fixture verifies the group observer's author path.
	Groups.call("state",c)["groups"][key]["members"].append(npc_id)
	var group_token := ""
	for i in range(1000):
		var probe := "link-group-identity-%d"%i
		if posmod((probe+"/link-groups").hash(),100)<8:
			group_token=probe
			break
	check(Groups.call("observe",c,group_token,result,{npc_id:person},21,1320),"actual group chat observer writes one message")
	var group_last: Dictionary=Groups.call("messages",c,key).back()
	check(group_last.get("link_uid")==npc_author["link_uid"] and group_last["name"]==npc_author["name"],"group match author independent of FACEIT nickname")
	var saved: Dictionary=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	check(Channels.call("state",saved)["link_uid"]=="link:you" and Channels.call("state",saved)["nickname"]=="LinkRenamed","schema reload retains human LINK")
	check(Identity.call("npc_author",npc_id,saved["faceit_players"][0])==npc_author,"schema reload retains NPC LINK")
	check(Channels.call("posts",saved,group)[0]==JSON.parse_string(JSON.stringify(first)),"old message survives schema reload")
	print("IDENTITY LINK GAME: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
