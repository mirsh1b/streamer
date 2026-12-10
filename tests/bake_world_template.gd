extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Prehistory = preload("res://scripts/world_prehistory.gd")
func _initialize() -> void:
	if FileAccess.file_exists(Prehistory.BUNDLED_TEMPLATE):
		assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(Prehistory.BUNDLED_TEMPLATE))==OK)
	var start := Time.get_ticks_msec()
	var c := Data.fresh_career()
	World.ensure_world(c)
	assert(Prehistory.complete(c["world_prehistory"],c["faceit_players"],Accounts.state(c)["npc"]))
	assert(Prehistory.write_bundled_template(),"World template write/verification failed")
	var cold := Time.get_ticks_msec()-start
	start=Time.get_ticks_msec()
	var copy := Data.fresh_career()
	World.ensure_world(copy)
	assert(copy["world_prehistory"]==c["world_prehistory"])
	assert(World.roster_complete(c["faceit_players"],c),"Cold roster incomplete")
	assert(World.roster_complete(copy["faceit_players"],copy),"Cached roster incomplete or incorrectly ordered")
	for i in range(World.POPULATION):
		assert(copy["faceit_players"][i]==c["faceit_players"][i],"Cached NPC mismatch at slot %d (%s)"%[i,str(c["faceit_players"][i]["id"])])
	assert(Accounts.state(copy)["npc"]==Accounts.state(c)["npc"])
	c["faceit_players"][0]["elo"]=9999
	assert(int(copy["faceit_players"][0]["elo"])!=9999)
	print("PASS: bundled real world template; generation+write ",cold,"ms; fresh career from template ",Time.get_ticks_msec()-start,"ms")
	quit()
