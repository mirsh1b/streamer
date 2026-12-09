extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Live = preload("res://scripts/live_faceit.gd")
const Aim = preload("res://scripts/aim_hub.gd")
const Stats = preload("res://scripts/career_stats.gd")
const Attributes = preload("res://scripts/player_attributes.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	c["calendar"] = {"minute":null,"energy":"broken","aim":[],"history":null}
	var clock := Calendar.state(c)
	assert(clock["minute"]==Calendar.MORNING and clock["energy"]==100 and clock["aim"]==0)
	assert(not Calendar.begin(c,"INVALID"))
	var development := Attributes.ensure(c)
	development["practice_v2"] = {"day":999,"used":INF,"sources":{"FACEIT":"broken"},"counts":{"FOCUS":null},"last":{"source":"FACEIT"}}
	var ledger := Attributes.progress_state(development)
	assert(ledger["used"]==0.0 and ledger["last"].is_empty() and ledger["sources"].is_empty())
	c["condition"] = "broken"
	assert(Attributes.preview_training(c,"AIM").has("gain"))
	c["condition"] = {}
	ledger["used"] = Attributes.DAILY_PRACTICE_LIMIT
	assert(Calendar.reason(c,"TRAINING")=="Daily learning budget exhausted.")
	assert(not Calendar.begin(c,"TRAINING"))
	assert(clock["energy"]==100 and clock["training"]==0)
	ledger["used"] = 0.0
	var teams := [[],[]]
	for i in range(10):
		teams[0 if i<5 else 1].append({"id":"npc_%04d"%i,"name":"P%d"%i,"elo":1000,"skill":50.0})
	var good := {"id":"7","seed":123,"rounds":5,"lobby":{"ours":teams[0],"theirs":teams[1],"our_avg":1000.0,"enemy_avg":1000.0,"map":"MIRAGE"}}
	var overlap := good.duplicate(true)
	overlap["id"]="8"
	c["live_faceit"] = {"active":[null,{"id":"bad"},good,overlap],"recent":null,"serial":0,"carry":999}
	c = Schema.normalize(c)
	var live := Live.new()
	var state := live.state(c)
	assert(state["active"].size()==1 and state["active"][0]["id"]=="7" and int(state["serial"])>=7)
	assert(int(state["carry"])<Live.ROUND_MINUTES)
	c["aim_hub"]={"elo":null,"mode_stats":null,"cup":{"status":"ACTIVE","stage":2,"remaining":["you"]}}
	var aim := Aim.state(c)
	assert(aim["elo"]==1000 and aim["cup"].is_empty() and aim.has("legacy_cup"))
	assert(aim["mode_stats"] is Dictionary)
	c["stats_totals"]={"kills":99,"wins":null}
	c["map_stats"]={"MIRAGE":null}
	var personal := {"role":"ENTRY","rating":1.0}
	for key in ["kills","deaths","assists","damage","headshots","multi","kas"]:
		personal[key]=1
	Stats.record(c,{"scoreboard":[personal],"map":"MIRAGE","won":true,"rounds":[{"side":"CT","winner":"YOU"}],"our_score":1,"enemy_score":0,"opponent":"test","elo_delta":0})
	assert(int(c["stats_totals"]["kills"])==100 and int(c["map_stats"]["MIRAGE"]["matches"])==1)
	var old_stats := Stats.safe_stats({"kills":25,"deaths":null})
	assert(int(old_stats["kills"])==25 and int(old_stats["deaths"])==0)
	assert(Schema.detailed_archive([{"number":1,"score":"13:10"}]).is_empty())
	assert(not Schema.valid_scoreboard_row({"id":"you","name":"Probe","rating":1.0}))
	print("PASS: malformed nested saves, duplicate live reservations, aim bracket repair, legacy stats and incomplete replay protection.")
	quit(0)
