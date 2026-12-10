extends SceneTree
const RatingPanel = preload("res://scripts/rating_performance_ui.gd")
const Rating = preload("res://scripts/match_rating_v2.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var row: Dictionary={"name":"LongNicknameForLayoutVerification","role":"IGL","kills":24,"deaths":13,"assists":6,"damage":2281,"kas":19,"rating_model_version":2,"impact_points":26.56,"team_points":7.03636363636364,"objective_points":1.0}
	row["rating"]=Rating.calculate(row,22)
	var parts:=Rating.components(row,22)
	for width in [1040,520]:
		for ru in [true,false]:
			for mode in ["modern","legacy","missing","invalid","zero"]:
				var sample:=row.duplicate(true)
				var evidence: Array=parts.duplicate()
				var rounds:=22
				if mode=="legacy":
					sample["rating_model_version"]=1
					sample["rating"]=1.38
					evidence=[]
				elif mode=="missing": evidence=[]
				elif mode=="invalid": evidence[0]=99.0
				elif mode=="zero":
					sample["rating"]=0.0
					evidence=[]
					rounds=0
				var before:=sample.duplicate(true)
				var host:=VBoxContainer.new()
				root.add_child(host)
				host.size=Vector2(width,0)
				var widget:=RatingPanel.build(host,sample,evidence,rounds,ru,false)
				await process_frame
				await process_frame
				await process_frame
				assert(widget.size.x<=float(width)+1.0)
				assert(widget.find_child("RatingValue",true,false).text=="%.2f"%sample["rating"])
				for i in range(7): assert((widget.find_child("RatingComponent%d"%i,true,false)!=null)==(mode=="modern"))
				assert(sample==before)
				host.queue_free()
				await process_frame
	print("PASS: rating performance UI, 20 layout and evidence cases, two languages, old records and missing data")
	quit()
