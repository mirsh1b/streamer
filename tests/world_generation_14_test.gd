extends SceneTree
const Task=preload("res://scripts/world_generation_task.gd")
const World=preload("res://scripts/faceit_world.gd")
const Archive=preload("res://scripts/profile_match_archive.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")

func _initialize(): call_deferred("_run")

func _run():
	var saves:=root.get_node("SaveManager")
	var folder: String="user://world14_qa_%d"%Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("none.json"))
	var c: Dictionary=saves.call("prepare_new_slot",1,"World14QA","ENTRY")
	assert(not c.is_empty())
	var task:=Task.new()
	assert(Task.DAY_OPTIONS == [1,7,14,30,90,360])
	assert(task.start(World,c,8)==ERR_INVALID_PARAMETER)
	var days := Task.TEST_DAYS
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): days = int(args[0])
	assert(Task.DAY_OPTIONS.has(days))
	assert(task.start(World,c,days)==OK)
	while task.running():
		assert(not saves.call("slot_info",1)["occupied"])
		await create_timer(0.5).timeout
	c=task.join()
	assert(not c.is_empty())
	assert(int(c["day"])==days+1 and int(c["matches"])==0 and int(c["elo"])==650)
	assert(c["calendar"]["energy"]==100 and c["calendar"]["awake_minutes"]==0)
	assert(int(c["world_prehistory"]["days"])==days)
	assert(int(c["world_prehistory"]["match_count"])==c["world_prehistory"]["maps"].size())
	assert(not c.has("_world_generation_active"))
	assert(saves.call("commit_new_slot",1,c))
	var restored: Dictionary=saves.call("load_career")
	assert(not restored.is_empty())
	var hash_before:=hash(restored["world_prehistory"])
	World.ensure_world(restored)
	assert(hash(restored["world_prehistory"])==hash_before and int(restored["day"])==days+1)
	var n:=0
	var moved:=0
	for p in restored["faceit_players"]+Accounts.state(restored)["npc"].values():
		for entry in p["history"]:
			if bool(entry.get("generated_history",false)):
				assert(not Archive.resolve(restored,str(p["id"]),entry).is_empty(),"Archive link failed: "+str(p["id"])+"/"+str(entry.get("profile_match_id","")))
				n+=1
				if str(entry.get("id",p["id"]))!=str(p["id"]): moved+=1
	assert(n>0)
	assert(Task.generate_new(World,restored).is_empty())
	print("PASS: ",days," live days, untouched player, isolated slot, restored archive links=",n," moved accounts=",moved," maps=",restored["world_prehistory"]["match_count"])
	saves.call("leave_slot")
	assert(saves.call("delete_slot",1))
	root.get_node("Soundtrack").call("shutdown")
	quit()
