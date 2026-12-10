extends SceneTree
const Odds=preload("res://scripts/ui_match_odds.gd")
func _initialize() -> void:
	assert(is_equal_approx(Odds.estimate(5000,5000),50.0))
	assert(is_equal_approx(Odds.estimate(5000,6000)+Odds.estimate(6000,5000),100.0))
	assert(Odds.estimate(6000,5000)>50.0)
	var host:=VBoxContainer.new()
	root.add_child(host)
	var body:=Odds.add(host,5500,5000,true)
	var a:=body.find_child("MatchroomOddsLeft",true,false) as Label
	var b:=body.find_child("MatchroomOddsRight",true,false) as Label
	assert(int(a.text.trim_suffix("%"))+int(b.text.trim_suffix("%"))==100)
	assert(body.find_child("MatchroomOddsBar",true,false).value>50.0)
	assert(body.find_child("MatchroomOddsBar",true,false).show_percentage==false)
	host.free()
	print("PASS: real pre-match Elo estimate, complementary labels and two-color bar")
	quit()
