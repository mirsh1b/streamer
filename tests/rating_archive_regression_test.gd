extends SceneTree
const R=preload("res://scripts/match_rating_v2.gd")
const P=preload("res://scripts/rating_performance_ui.gd")
const S=preload("res://scripts/news_event_snapshot.gd")
const F=preload("res://scripts/match_score_rules.gd")
const A=preload("res://scripts/faceit_account_statistics.gd")

func _initialize() -> void:
	var checks:=0
	var target: Dictionary={}
	R.copy_evidence(target,{"rating_model_version":2,"impact_points":2.0})
	assert(target=={"rating_model_version":2,"impact_points":2.0})
	assert(P.evidence(target,22).is_empty())
	var bad_values: Array=[null,{},[],"2",-1,0,1.5,3,NAN,INF,-INF,true]
	for v in bad_values:
		var row: Dictionary={"rating_model_version":v,"rating":1.25}
		assert(R.recorded_version(row)==0 and R.version_of(row)==1 and P.version(row)==0)
		var record: Dictionary={"matches":2,"rating_sum":2.0,"best_rating":1.3}
		R.record_rating(record,row)
		assert(record["rating_records"]["1"]["matches"]==2 and not record["rating_records"].has("2"))
		assert(P.match_mvp_index({"mvp_index":v},10,25)==-1 if not R.valid_count(v,9.0) else true)
		checks+=1
	for v in [null,{},[],"3",NAN,INF,2.5]:
		assert(F.version_of({"overtime_rules_version":v})==F.MR12)
		checks+=1
	assert(F.version_of({"overtime_rules_version":3})==F.CURRENT)
	var corrupt: Dictionary={"rating_records":{"1":null,"2":{"matches":2,"rating_sum":2.6,"best_rating":1.4}},"matches":9,"rating_sum":8.0,"best_rating":1.4}
	var original:=corrupt.duplicate(true)
	assert(R.rating_records(corrupt)=={"2":original["rating_records"]["2"]} and corrupt==original)
	R.record_rating(corrupt,{"rating_model_version":1,"rating":0.9})
	assert(corrupt["rating_records"]["1"]["matches"]==1 and corrupt["rating_records"]["2"]["matches"]==2)
	assert(corrupt["matches"]==9 and corrupt["rating_sum"]==8.0)
	var a: Dictionary={"id":"a","rating":1.3}
	var b: Dictionary={"id":"b","rating":1.2}
	assert(P.best_recorded({"scoreboard":[a,b],"mvp_id":"missing"}).is_empty())
	assert(P.best_recorded({"scoreboard":[a,{"id":"b"}]}).is_empty())
	assert(P.best_recorded({"scoreboard":null}).is_empty())
	assert(P.best_recorded({"scoreboard":[a,b],"mvp_id":"b"})==b)
	assert(P.best_recorded({"scoreboard":[a,b]})==a)
	assert(P.match_mvp_index({"mvp_index":0,"mvp":""},10,25)==-1)
	assert(P.match_mvp_index({"mvp_index":0,"mvp":"YOU"},10,25)==0)
	assert(P.match_mvp_index({"mvp_index":10},10,25)==-1)
	var board: Array=[]
	for i in range(10): board.append({"id":"p%d"%i,"name":"player%d"%i,"team":int(i>=5),"kills":20,"deaths":17,"assists":4,"damage":2000,"kas":17,"rating":1.2,"role":"ENTRY","rounds":25,"elo_delta":-25})
	var result: Dictionary={"scoreboard":board,"map":"MIRAGE","our_score":16,"enemy_score":9,"rating_model_version":2,"overtime_rules_version":3,"mvp_index":3,"mvp":"player3"}
	var card:=S.match_card(result)
	assert(card["mvp_id"]=="p3" and card["scoreboard"][0]["rating_model_version"]==2 and card["scoreboard"][0]["elo_delta"]==-25)
	assert(P.best_recorded(card)["id"]=="p3")
	assert(not card["scoreboard"][0].has("impact_points"))
	var wire: Dictionary=JSON.parse_string(JSON.stringify(card))
	assert(P.best_recorded(wire)["id"]=="p3")
	for v in bad_values:
		var invalid:=result.duplicate(true)
		invalid["rating_model_version"]=v
		invalid["scoreboard"][0]["rating"]=NAN
		var snap:=S.match_card(invalid)
		assert(snap["rating_model_version"]==0 and not snap["scoreboard"][0].has("rating"))
		assert(snap["scoreboard"][0]["rating_model_version"]==0)
		checks+=1
	var invalid:=result.duplicate(true)
	invalid["scoreboard"][0]["team"]={}
	assert(S.match_card(invalid).is_empty())
	invalid=result.duplicate(true)
	invalid["our_score"]=null
	assert(S.match_card(invalid).is_empty() and S.round_order(invalid)=="")
	var row: Dictionary={"map":"MIRAGE","won":true,"rounds":25,"score":"16:9","kills":20,"deaths":17,"damage":2000,"rating":1.2,"rating_model_version":2,"overtime_rules_version":3}
	var account: Dictionary={"history":[row]}
	for key in ["rating","rounds","kills","deaths","damage","kas","headshots","assists"]:
		for v in [null,{},[],"999",-1,NAN,INF]:
			var damaged:=row.duplicate()
			damaged[key]=v
			account["history"].append(damaged)
			checks+=1
	var totals: Dictionary=A.snapshot(account)["stats_totals"]
	assert(totals["matches"]==1 and totals["kills"]==20 and totals["rating_sum"]==1.2 and totals["overtimes"]==0)
	A.record_match(account,row,25)
	assert(A.snapshot(account)["stats_totals"]["matches"]==2)
	assert(A.snapshot(account)["stats_totals"]["rating_records"]["2"]["matches"]==2)
	print("PASS: rating archive regression, ",checks," malformed-field cases plus MVP, JSON roundtrip, migration and valid settlements")
	quit()
