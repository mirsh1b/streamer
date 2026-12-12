extends Control
const Board = preload("res://mockups/faceit_season/season_board.gd")
func _ready() -> void:
	var rows: Array = []
	var names := ["donk","ZywOo","m0NESY","Spinx","flameZ","sh1ro","YEKINDAR","b1t","frozen","KSCERATO","s1mple","Twistzz","ropz","NiKo","jL","xertioN","w0nderful","broky","electroNic","Jimpphat"]
	var ratings := [4576,4479,4374,4351,4306,4305,4256,4175,4166,4119,4096,4064]
	var roles := ["ЭНТРИ","СНАЙПЕР","СНАЙПЕР","РИФЛЕР","ЭНТРИ","СНАЙПЕР","ЭНТРИ","РИФЛЕР"]
	var inks := {"ЭНТРИ":Color("#ffb07b"),"СНАЙПЕР":Color("#70c8ec"),"РИФЛЕР":Color("#b9a2ff")}
	for i in range(200):
		var elo: int = ratings[i] if i<ratings.size() else 4030-(i-ratings.size())*9
		var games:=22+(i*11)%80
		var wins:=roundi(games*(0.49+float((i*7)%23)/100.0))
		rows.append({"rank":i+1,"id":"demo_%d"%i,"name":names[i] if i<names.size() else ("xglyGod" if i==86 else "Player_%03d"%(i+1)),"role":roles[i%roles.size()],"role_color":inks[roles[i%roles.size()]],"elo":elo,"gain":-64 if i%5==2 else 35+(i*59)%350,"played":22+(i*11)%80,"own":i==86,"sample":22+(i*11)%80,"wins":wins,"losses":games-wins,"adr":104.0-float(i%19)*1.6,"avg_kills":22.4-float(i%10)*0.6,"kdr":1.48-float(i%11)*0.045})
	var board := Board.new()
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.configure(rows, {"number":1,"days_left":150,"days_total":180,"eligible":1268,"personal":rows[86]})
