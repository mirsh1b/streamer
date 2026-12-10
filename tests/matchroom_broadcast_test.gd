extends SceneTree
const B=preload("res://scripts/matchroom_broadcast.gd")
func _initialize() -> void:
	assert(B.round_tint({"winner":"YOU"},false)==B.MUTED)
	assert(B.round_tint({"winner":"YOU"},true)==B.HOME)
	assert(B.round_tint({"winner":"OPPONENT"},true)==B.AWAY)
	assert(B.round_tint({},true)==B.MUTED)
	var host:=VBoxContainer.new()
	root.add_child(host)
	for ru in [true,false]:
		var view:=B.economy(host,ru)
		var a: Dictionary={"cash":21750,"ready":4,"reset":false}
		var b: Dictionary={"cash":4000,"ready":0,"reset":true}
		var before:=a.duplicate(true)
		B.update_economy(view,a,b,["FULL","PISTOL"])
		assert(a==before)
		assert(view["tiles"][0]["cash"].text=="$21750")
		assert(view["tiles"][0]["cash"].get_minimum_size().x>0)
		assert(view["tiles"][0]["ready"].get_minimum_size().x>0)
		assert(view["tiles"][0]["ready"].text==("4/5 винт." if ru else "4/5 rifle"))
		assert(view["tiles"][0]["slots"][3].color==B.HOME)
		assert(view["tiles"][0]["slots"][4].color!=B.HOME)
		assert(view["tiles"][1]["ready"].text==("0/5 винт." if ru else "0/5 rifle"))
		B.update_economy(view,{},b,["",""])
		assert(not view["root"].visible)
	print("PASS: matchroom team colors, unresolved rounds, bilingual economy cards, readiness and missing data")
	quit()
