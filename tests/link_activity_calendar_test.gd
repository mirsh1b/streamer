extends SceneTree

class DummyUI:
	var ui_language := "ru"

const Activity = preload("res://scripts/npc_activity.gd")
const LinkSections = preload("res://scripts/link_sections.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c: Dictionary = {
		"day":100,
		"npc_activity":{},
		"club_market":{"clubs":{"VRS044":{"tier":2}}},
		"team_life":{"teams":{"VRS044":{"history":[
			{"day":99,"kind":"SCRIM","report":{"board":[{"id":"you"}]}},
			{"day":98,"kind":"SCRIM","report":{"board":[{"id":"another_player"}]}}
		]}}}
	}
	var profile: Dictionary = {"id":"you","history":[]}
	Activity.record_calendar(c,100,"pro_individual_sessions")
	Activity.record_calendar(c,100,"pro_individual_minutes",30)
	Activity.record_calendar(c,100,"pro_team_sessions")
	Activity.record_calendar(c,100,"pro_team_minutes",75)
	Activity.record_calendar(c,100,"pro_demo")
	Activity.record_calendar(c,100,"pro_scrims",2)
	Activity.record_calendar(c,100,"pro_scrims")
	Activity.record_calendar(c,100,"unknown_activity")
	Activity.record_calendar(c,100,"pro_scrims",0)

	print("STAGE: записанные занятия и интенсивность календаря")
	var days: Dictionary = LinkSections._calendar_data(c,"you",profile,11,100)
	assert(days.has(100),"Completed professional work must appear on the exact day")
	var today: Dictionary = days[100]
	assert(int(today.get("pro_individual_minutes",0))==30)
	assert(int(today.get("pro_team_minutes",0))==75)
	assert(int(today.get("pro_demo",0))==1)
	assert(int(today.get("pro_scrims",0))==3)
	assert(not today.has("unknown_activity"))
	assert(LinkSections._calendar_level(today,0)==1,"Professional work counts as an active platform")
	assert(LinkSections._calendar_level(today,4)==4,"Professional activity intensity is capped at four")
	assert(int(days.get(99,{}).get("pro_scrims",0))==1,"Legacy scrims are backfilled from the actual participant board")
	assert(not days.has(98),"A scrim without this player's board entry is not attributed")

	print("STAGE: восстановление старых праков по реальным табло")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	var restored_days: Dictionary = LinkSections._calendar_data(restored,"you",profile,11,100)
	assert(int(restored_days[100]["pro_team_minutes"])==75,"Calendar survives JSON save/load")
	print("STAGE: сохранение и 90-дневное хранение")
	Activity.record_calendar(restored,190,"pro_scrims")
	assert(not restored["npc_activity"]["calendar"].has("100"),"Only the rolling 90-day window is retained")
	assert(restored["npc_activity"]["calendar"].has("190"))

	var npc: Dictionary = {"id":"npc_calendar_probe","history":[],"npc_activity":{}}
	Activity.record_calendar(npc,100,"pro_team_sessions")
	var npc_career: Dictionary = {"day":100,"faceit_players":[npc]}
	var npc_view: Dictionary = {"id":"npc_calendar_probe","history":[]}
	var npc_days: Dictionary = LinkSections._calendar_data(npc_career,"npc_calendar_probe",npc_view,11,100)
	assert(int(npc_days.get(100,{}).get("pro_team_sessions",0))==1,"NPC calendar reads the physical owner's ledger, not the public profile copy")

	var empty: Dictionary = {"day":190}
	var no_records: Dictionary = LinkSections._calendar_data(empty,"you",profile,101,190)
	assert(no_records.is_empty(),"Plans without completed activity must not create calendar entries")

	var details:=LinkSections._calendar_detail(DummyUI.new(),100,{"faceit":2,"aim":1,"cups":2,"pro":5,"pro_scrims":2})
	assert(details.contains("FACEIT: 2 матча."),"FACEIT count must use correct Russian plural")
	assert(details.contains("AIM: 1 дуэль"),"One duel must use singular form")
	assert(details.contains("AIM: 2 кубка"),"Two cups must use the few form")
	assert(details.contains("HLTV: 5 карт"),"Five official maps must use the many form")
	assert(details.contains("Прак: 2 карты"),"Two scrim maps must use the few form")
	var faceit_plural_cases: Array=[[1,"матч"],[2,"матча"],[5,"матчей"],[21,"матч"],[22,"матча"],[25,"матчей"]]
	for plural_case in faceit_plural_cases:
		var count:=int(plural_case[0])
		var expected_word:=str(plural_case[1])
		var faceit_detail:=LinkSections._calendar_detail(DummyUI.new(),100,{"faceit":count})
		assert(faceit_detail.contains("FACEIT: %d %s."%[count,expected_word]),"Incorrect FACEIT plural for %d"%count)
	print("PASS: professional activity calendar storage, exact participants, legacy scrim recovery, 90-day retention and Russian pluralization")
	quit()
