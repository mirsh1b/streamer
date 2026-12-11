extends SceneTree
const RatingPanel = preload("res://scripts/rating_performance_ui.gd")
const Rating = preload("res://scripts/match_rating_v2.gd")
const MVPBadge = preload("res://scripts/match_mvp_badge.gd")

func _initialize() -> void:
	call_deferred("_run")

func _frames() -> void:
	for i in range(4): await process_frame

func _run() -> void:
	var row: Dictionary={"id":"a","name":"LongNicknameForLayoutVerification","role":"IGL","kills":24,"deaths":13,"assists":6,"damage":2281,"kas":19,"rating_model_version":2,"impact_points":26.56,"team_points":7.03636363636364,"objective_points":1.0,"rounds":22}
	row["rating"]=Rating.calculate(row,22)
	assert(RatingPanel.round_count({"rounds":null})==0)
	assert(RatingPanel.round_count({"rounds":999},22)==22)
	assert(RatingPanel.round_count({"rounds":22.5})==0)
	assert(RatingPanel.version({"rating_model_version":{}})==0)
	var a: Dictionary={"id":"a","rating":1.4}
	var b: Dictionary={"id":"b","rating":1.4}
	assert(RatingPanel.best_recorded({"scoreboard":[a,b]}).is_empty())
	assert(RatingPanel.best_recorded({"scoreboard":[a,b],"mvp_id":"b"})==b)
	assert(RatingPanel.best_recorded({"scoreboard":[a,{"id":"b","rating":1.2}]})==a)
	var losing_team := [{"id":"b","rating":1.2},{"id":"c","rating":1.0},{"id":"d","rating":0.8},{"id":"e","rating":0.7},{"id":"f","rating":0.6}]
	var copy := losing_team.duplicate(true)
	assert(MVPBadge.team_mvp(losing_team,"a")=="b")
	assert(MVPBadge.team_mvp(losing_team,"b")=="")
	assert(MVPBadge.team_mvp(losing_team,"")=="")
	losing_team.reverse()
	assert(MVPBadge.team_mvp(losing_team,"a")=="b")
	losing_team[0]["rating"]=1.2
	assert(MVPBadge.team_mvp(losing_team,"a")=="")
	assert(MVPBadge.team_mvp(copy.slice(0,4),"a")=="")
	assert(MVPBadge.kind("a","a","b")=="MVP")
	assert(MVPBadge.kind("b","a","b")=="TEAM MVP")
	var cases:=0
	for width in [1040,520,360]:
		for ru in [true,false]:
			for mode in ["modern","legacy","missing","invalid","zero","bad_version","bad_kast","no_rating","high"]:
				var sample:=row.duplicate(true)
				var rounds:=22
				if mode=="legacy":
					sample["rating_model_version"]=1
					sample["rating"]=1.38
				elif mode=="missing": sample.erase("team_points")
				elif mode=="invalid": sample["team_points"]=-1.0
				elif mode=="zero":
					sample["rating"]=0.0
					rounds=0
				elif mode=="bad_version": sample["rating_model_version"]={}
				elif mode=="bad_kast": sample["kas"]=23
				elif mode=="no_rating": sample.erase("rating")
				elif mode=="high":
					sample["kills"]=58
					sample["damage"]=5800
					sample["impact_points"]=60.0
					sample["rating"]=Rating.calculate(sample,rounds)
				var before:=sample.duplicate(true)
				var evidence:=RatingPanel.evidence(sample,rounds)
				var host:=VBoxContainer.new()
				root.add_child(host)
				host.size=Vector2(width,0)
				var widget:=RatingPanel.build(host,sample,evidence,rounds,ru,false)
				await _frames()
				assert(widget.size.x<=float(width)+1.0,"Layout overflow %s %s %s: %s"%[width,ru,mode,widget.size])
				assert(widget.find_child("RatingValue",true,false).text==( "%.2f"%sample["rating"] if sample.has("rating") else "—"))
				for i in range(7): assert((widget.find_child("RatingComponent%d"%i,true,false)!=null)==(mode in ["modern","high"]))
				if mode=="modern" and width==1040:
					host.size.x=360
					await _frames()
					assert(widget.size.x<=361.0,"Responsive shrink failed")
					host.size.x=1040
					await _frames()
					assert(widget.size.x>=1039.0,"Responsive expand failed")
				assert(sample==before)
				host.queue_free()
				await process_frame
				cases+=1
	print("PASS: rating performance UI, ",cases," layout and evidence cases, live resize, immutable records and MVP ties")
	quit()
