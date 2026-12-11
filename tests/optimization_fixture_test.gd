extends SceneTree
const Stats=preload("res://scripts/career_stats.gd")
const Save=preload("res://scripts/save_manager.gd")
const Codec=preload("res://scripts/career_save_codec.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Synthetic records exercise exact data aggregation, not the match engine.
	var profiles: Array=[]
	for i in range(1300):
		var history: Array=[]
		for j in range(20):
			history.append({"kills":10+(i+j)%18,"deaths":8+(i+j)%17,"rounds":24,"headshots":(i+j)%8,"damage":1600.0+j*20,"rating":1.0+float(j%6)/10,"won":j%2==0,"day":j-10,"rating_model_version":2})
		profiles.append({"id":"npc_%04d"%i,"elo":650+i,"matches":20,"history":history})
	var all_times: Array[int]=[]
	var visible_times: Array[int]=[]
	for _attempt in range(5):
		var full: Array=[]
		var t:=Time.get_ticks_usec()
		for p in profiles:
			var row: Dictionary={"id":p["id"]}
			Stats._fill_ranking_recent(row,p)
			full.append(row)
		all_times.append(Time.get_ticks_usec()-t)
		t=Time.get_ticks_usec()
		var rows: Array=[]
		for p in profiles: rows.append({"id":p["id"],"_ranking_source":p})
		for i in range(10): Stats.complete_ranking_row(rows[200+i])
		visible_times.append(Time.get_ticks_usec()-t)
		for i in range(10): assert(rows[200+i]==full[200+i])
		assert(rows[0].has("_ranking_source") and not rows[0].has("kd"))
	all_times.sort()
	visible_times.sort()
	print("RANKING STATS: full=",all_times[2],"us visible=",visible_times[2],"us; exact 10 visible rows from 1300 accounts")
	var save := Save.new()
	root.add_child(save)
	save.slot_directory="user://opt_fixture_%d"%Time.get_ticks_usec()
	var fresh: Dictionary={"player_name":"Optimization fixture","elo":650,"day":2,"matches":0,"world_prehistory":{"days":1,"maps":profiles}}
	var expected:=JSON.stringify(fresh)
	var start:=Time.get_ticks_usec()
	assert(save.commit_new_slot(1,fresh))
	var sync_us:=Time.get_ticks_usec()-start
	start=Time.get_ticks_usec()
	var frame:=Engine.get_process_frames()
	assert(await save.commit_new_slot_cooperative(2,fresh))
	var async_us:=Time.get_ticks_usec()-start
	var frames:=Engine.get_process_frames()-frame
	assert(save.active_slot==2 and save.save_path==save.slot_path(2))
	assert(Codec.read_text(save.slot_path(1))==expected and Codec.read_text(save.slot_path(2))==expected)
	assert(not await save.commit_new_slot_cooperative(2,{"player_name":"Overwrite attempt","elo":999,"world_prehistory":{"days":1}}))
	assert(Codec.read_text(save.slot_path(2))==expected)
	print("SAVE: ",expected.length()," bytes, sync=",sync_us,"us cooperative=",async_us,"us frames=",frames,"; exact archive and occupied slot preserved")
	save.leave_slot()
	var folder:=DirAccess.open(save.slot_directory)
	for filename in folder.get_files(): folder.remove(filename)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.slot_directory))
	save.free()
	print("PASS: exact visible ranking rows and verified cooperative save")
	quit()
