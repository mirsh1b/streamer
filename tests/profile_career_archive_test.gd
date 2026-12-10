extends SceneTree
const Archive=preload("res://scripts/npc_career_history_ui.gd")
const Calendar=preload("res://scripts/career_calendar.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c: Dictionary={"faceit_accounts":{"active":"main"},"faceit_season_awards":{"archive":{}}}
	var archive: Dictionary=c["faceit_season_awards"]["archive"]
	for i in range(8):
		archive[str(i+1)]={"number":i+1,"start_day":1+i*90,"end_day":90+i*90,"tracked_from":1+i*90,"partial":i==0,"top":[{"id":"npc_1","rank":i+1,"elo":2600-i*30,"gain":140-i*20,"played":75+i}],"own":{"you:main":{"rank":100+i,"elo":1800,"gain":10,"played":20},"you:alt":{"rank":200+i,"elo":1500,"gain":-10,"played":30}}}
	var before:=c.duplicate(true)
	var ranked:=Archive.archived_seasons(c,"npc_1")
	assert(ranked.size()==8 and int(ranked[0]["rank"])==2 and bool(ranked[-1]["partial"]))
	assert(int(ranked[-1]["rank"])==1 and Archive.archived_seasons(c,"unknown").is_empty())
	var own:=Archive.archived_seasons(c,"you")
	assert(own.size()==8 and int(own[0]["rank"])==101 and int(own[0]["elo"])==1800)
	assert(c==before,"Profile read must not mutate career")
	c["faceit_accounts"]["active"]="alt"
	own=Archive.archived_seasons(c,"you")
	assert(own.size()==8 and int(own[0]["rank"])==201 and int(own[0]["elo"])==1500)
	assert(Archive.archived_seasons({},"you").is_empty())
	assert(Archive.archive_date(1)==Calendar.date_text(1))
	assert(Archive.archive_date(0)!=Archive.archive_date(1))
	assert(Archive.archive_date(-1)!=Archive.archive_date(0))
	print("PASS: complete and partial seasons, retained rank only, account isolation, read-only archive and prehistory dates")
	quit()
