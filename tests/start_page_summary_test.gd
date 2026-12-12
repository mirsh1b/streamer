extends SceneTree

const Summary = preload("res://scripts/start_page_summary.gd")
const Mail = preload("res://scripts/player_mail.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var sample := {"day":1,"career_planner":{},"aim_hub":{"history":[{"won":true},{"won":false}]}}
	var before := sample.duplicate(true)
	assert(Summary.snapshot(sample).heading == "С чего начнёшь?")
	assert(Summary.snapshot(sample).tiles.aim.ends_with("1 из 2"))
	assert(sample == before)
	sample.day = 12
	sample.career_planner = {"dates":{"12":{"matches":3,"dm_minutes":15}}}
	assert(Summary.snapshot(sample).detail.contains("FACEIT ×3"))
	assert(Summary.snapshot(sample).detail.contains("15 мин"))
	sample.pro_career = {"invitations":[{"tag":"ONE","expires":14}],"offers":[{"tag":"TWO","expires":13}]}
	Mail.send(sample,"one","TRIAL","ONE","TRIAL_INVITE","","ONE",14)
	Mail.send(sample,"two","OFFER","TWO","CONTRACT_OFFER","","TWO",13)
	assert(Summary.snapshot(sample).heading == "Предложение контракта")
	sample.day = 13
	assert(Summary.snapshot(sample).heading == "Приглашение на просмотр")
	sample.day = 14
	assert(Summary.snapshot(sample).letter == 0)
	print("PASS start page summary")
	quit()
