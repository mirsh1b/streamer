extends SceneTree
const Game = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Pro = preload("res://scripts/pro_career.gd")
const R = preload("res://scripts/amateur_roster.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

func _initialize() -> void:
	var c := Game.fresh_career()
	World.ensure_world(c)
	var social := Rules.social(c)
	var ids: Array = social["friends"].slice(0,4)
	assert(ids.size()==4)
	assert(R.invite(c,str(ids[0]))=="LOCKED")
	c["matches"] = 10
	assert(not Pro.create_amateur(c,"No Consent"))
	for raw in ids:
		var id := str(raw)
		Dialogue.bond(social,id)["trust"] = 90
		var result := ""
		for attempt in range(10):
			c["day"] = 1+attempt*7
			result = R.invite(c,id)
			if result=="ACCEPTED": break
			assert(result=="DECLINED",result)
			assert(R.invite(c,id)=="COOLDOWN")
		assert(result=="ACCEPTED")
		assert(R.invite(c,id)=="MEMBER")
	assert(R.members(c).size()==4)
	var draft_copy: Dictionary = JSON.parse_string(JSON.stringify(c.get("pro_career",{})))
	assert(draft_copy["amateur_draft"]["members"].size()==4)
	assert(not Pro.create_amateur(c,"x"))
	assert(Pro.create_amateur(c,"Night Shift"))
	assert(R.active(c) and R.members(c).size()==4)
	assert(not Pro.create_amateur(c,"Duplicate"))
	assert(R.match_reason(c).is_empty())
	var departing := Accounts.owner(c,str(ids[0]))
	departing["career_life"]["club"]="TEST"
	assert(R.match_reason(c)=="ROSTER CHANGED")
	R.reconcile(c)
	assert(R.members(c).size()==3 and R.match_reason(c)=="INCOMPLETE")
	assert(not Pro.amateur_match(c,123))
	assert(Pro.state(c)["amateur"]["departures"].size()==1)
	assert(R.invite(c,str(ids[0]))=="PRO CLUB")
	Pro.state(c)["contract"]={"tag":"TEST","tier":"T3"}
	R.reconcile(c)
	assert(not R.active(c) and Pro.state(c)["amateur"]["archived"])
	print("PASS explicit consent, cooldown, saved draft, founding, roster vacancy, transfer conflict and archive")
	quit()
